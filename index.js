/* DonatJS API — satu mesin, banyak database D1, login terpusat di database "sso".
   Rute: /<db>/<tb>/<act>/<param> ; masuk: POST /sso/auth/{login,saya,otorisasi,tukar,sandi}
   Kekhasan aplikasi ada di config.js dan skema.js. */
import config from "./config.js";
import skema from "./skema.js";

const METODE = { table: ["GET", "POST"], read: ["GET", "POST"], create: ["POST"], update: ["POST"], delete: ["POST"] };
const HAK = { table: "r", read: "r", create: "c", update: "u", delete: "d" };
const MAKS_BARIS = 5000, MAKS_HAPUS = 90, MAKS_BODY = 100000, ITERASI = 100000;
const KUNCI_DETIK = 900, MAKS_AKUN = 5, MAKS_IP = 100, KODE_DETIK = 60;
const enc = new TextEncoder();

class Galat extends Error { constructor(kode, msg) { super(msg); this.kode = kode; } }
const gagal = (kode, msg) => { throw new Galat(kode, msg); };
const punya = (o, k) => Object.prototype.hasOwnProperty.call(o, k);
const q = (n) => `"${n}"`;

/* ---------- token dan kata sandi ---------- */
const b64 = (buf) => btoa(String.fromCharCode(...new Uint8Array(buf))).replace(/\+/g, "-").replace(/\//g, "_").replace(/=/g, "");
const unb64 = (s) => Uint8Array.from(atob(s.replace(/-/g, "+").replace(/_/g, "/")), (c) => c.charCodeAt(0));
const kunci = (r) => crypto.subtle.importKey("raw", enc.encode(r), { name: "HMAC", hash: "SHA-256" }, false, ["sign", "verify"]);

async function buatToken(sub, rahasia, detik = 28800, lain) {
  const isi = `${b64(enc.encode('{"alg":"HS256","typ":"JWT"}'))}.${b64(enc.encode(JSON.stringify({ sub, exp: Math.floor(Date.now() / 1000) + detik, ...lain })))}`;
  return `${isi}.${b64(await crypto.subtle.sign("HMAC", await kunci(rahasia), enc.encode(isi)))}`;
}
async function uraiToken(teks, rahasia) {
  try {
    const [h, b, t] = String(teks || "").split(".");
    if (!(await crypto.subtle.verify("HMAC", await kunci(rahasia), unb64(t), enc.encode(`${h}.${b}`)))) return null;
    const isi = JSON.parse(new TextDecoder().decode(unb64(b)));
    return isi.exp > Date.now() / 1000 ? isi : null;
  } catch { return null; }
}
const bacaToken = (req, rahasia) => uraiToken((req.headers.get("Authorization") || "").replace(/^Bearer /, ""), rahasia);
async function buatSandi(v) {
  if (typeof v !== "string" || v.length < 8) gagal(400, "password minimal 8 karakter");
  const garam = crypto.getRandomValues(new Uint8Array(16));
  return `${b64(garam)}.${await hashSandi(v, garam)}`;
}
async function hashSandi(sandi, garam) {
  const dasar = await crypto.subtle.importKey("raw", enc.encode(sandi), "PBKDF2", false, ["deriveBits"]);
  return b64(await crypto.subtle.deriveBits({ name: "PBKDF2", hash: "SHA-256", salt: garam, iterations: ITERASI }, dasar, 256));
}
async function cocokSandi(sandi, simpanan) {
  const [garam, hash = ""] = String(simpanan || "AAAA.").split(".");
  const a = await hashSandi(sandi, unb64(garam));
  let beda = a.length ^ hash.length;
  for (let i = 0; i < a.length; i++) beda |= a.charCodeAt(i) ^ hash.charCodeAt(i);
  return beda === 0;
}

/* ---------- SSO ---------- */
async function hitung(sso, k, maks) {
  const kini = Math.floor(Date.now() / 1000);
  const r = await sso.prepare(
    `INSERT INTO percobaan (kunci, jumlah, sampai) VALUES (?1, 1, ?2)
     ON CONFLICT(kunci) DO UPDATE SET jumlah = CASE WHEN sampai < ?3 THEN 1 ELSE jumlah + 1 END,
       sampai = CASE WHEN sampai < ?3 THEN ?2 ELSE sampai END
     RETURNING jumlah`).bind(k, kini + KUNCI_DETIK, kini).first();
  if (r.jumlah > maks) gagal(429, "Terlalu banyak percobaan. Coba lagi nanti.");
}

const catat = (sso, uid, kode, ok) => sso.prepare(
  `INSERT INTO log (pengguna_id, aplikasi_id, tgl, jam, hasil) VALUES (?, (SELECT id FROM aplikasi WHERE kode = ?),
   date('now', '+7 hours'), strftime('%H:%M', 'now', '+7 hours'), ?)`).bind(uid, kode, ok ? "Berhasil" : "Ditolak").run();

async function login(req, env, sso) {
  const { data: o } = await bacaBody(req);
  if (typeof o?.email !== "string" || typeof o?.password !== "string") gagal(400, "email dan password wajib");
  const email = o.email.trim().toLowerCase(), ip = req.headers.get("CF-Connecting-IP") || "lokal";
  await hitung(sso, "ip:" + ip, MAKS_IP);
  await hitung(sso, `akun:${ip}:${email}`, MAKS_AKUN);
  const u = await sso.prepare("SELECT id, password FROM pengguna WHERE lower(email) = ? AND status = 'Aktif'").bind(email).first();
  const cocok = (await cocokSandi(o.password, u?.password)) && !!u;
  if (u) await catat(sso, u.id, "sso", cocok);
  if (!cocok) gagal(401, "Email atau password salah");
  await sso.prepare("DELETE FROM percobaan WHERE kunci = ?").bind(`akun:${ip}:${email}`).run();
  return { data: [{ token: await buatToken(u.id, env.JWT_SECRET) }] };
}

/* Diperiksa pada setiap permintaan, jadi pencabutan langsung berlaku.
   akses (sso) memberi izin masuk; peran = kolom peran pada pengguna database tujuan dengan email yang sama (seperti kit). */
async function siapa(sso, d1, penggunaId, dbNama) {
  const akun = await sso.prepare("SELECT id, email, peran FROM pengguna WHERE id = ? AND status = 'Aktif'").bind(penggunaId).first();
  if (!akun) gagal(401, "Akun tidak aktif");
  if (dbNama === "sso") return { id: akun.id, peran: akun.peran || "pengguna" };
  const izin = await sso.prepare(
    `SELECT 1 AS ada FROM akses a JOIN aplikasi ap ON ap.id = a.aplikasi_id
     WHERE a.pengguna_id = ? AND ap.kode = ? AND ap.status = 'Aktif' AND a.status = 'Aktif'
       AND (a.tgl IS NULL OR a.tgl <= date('now', '+7 hours'))
       AND (a.sampai IS NULL OR a.sampai >= date('now', '+7 hours'))`).bind(akun.id, dbNama).first();
  if (!izin) gagal(403, "Tidak punya akses ke database ini");
  const profil = await d1.prepare('SELECT id, peran FROM "pengguna" WHERE lower(email) = ? AND status = \'Aktif\'').bind(akun.email.toLowerCase()).first();
  if (!profil?.peran) gagal(403, "Belum ada profil dan peran di database ini");
  return { id: profil.id, peran: profil.peran };
}

const diDelegasikan = async (sso, penggunaId, izin) => !!(await sso.prepare(
  "SELECT 1 AS ada FROM delegasi WHERE pengguna_id = ? AND izin = ? AND status = 'Aktif' AND (sampai IS NULL OR sampai >= date('now', '+7 hours'))").bind(penggunaId, izin).first());

// operator tidak boleh menyentuh akun admin atau operator, mengangkat peran, atau mengganti kode aplikasi
async function jagaOperator(sso, tb, act, id, isi) {
  if (tb === "aplikasi") { if (act === "update" && "kode" in isi) gagal(403, "Kode aplikasi hanya diubah admin"); return; }
  if (isi.peran && isi.peran !== "pengguna") gagal(403, "Operator tidak boleh mengatur peran ini");
  const biasa = async (uid) => {
    const r = await sso.prepare("SELECT peran FROM pengguna WHERE id = ?").bind(uid).first();
    if (r && r.peran && r.peran !== "pengguna") gagal(403, "Operator tidak boleh mengubah data akun ini");
  };
  if (tb === "pengguna" && act === "update") await biasa(id);
  if (tb === "akses") {
    if (act === "update") await biasa((await sso.prepare("SELECT pengguna_id FROM akses WHERE id = ?").bind(id).first())?.pengguna_id);
    if (isi.pengguna_id) await biasa(isi.pengguna_id);
  }
}

/* ---------- masuk ke aplikasi klien: kode sekali pakai, hanya untuk asal yang terdaftar di config.js ---------- */
const izinDi = (env, sso, uid, nama) => siapa(sso, env[config[nama].binding], uid, nama);
const klienSah = (nama) => (typeof nama === "string" && nama !== "sso" && punya(config, nama) && config[nama].asal[0] ? nama : gagal(400, "Aplikasi tidak terdaftar"));

async function wajib(req, env) {
  return (await bacaToken(req, env.JWT_SECRET)) || gagal(401, "Unauthorized");
}

const rute = {
  login,
  // profil akun yang login; klien = aplikasi yang sedang dibuka (izinnya ikut diperiksa)
  async saya(req, env, sso) {
    const { sub } = await wajib(req, env), { data: o } = await bacaBody(req);
    const nama = o?.klien && o.klien !== "sso" ? klienSah(o.klien) : "sso";
    const { peran } = await izinDi(env, sso, sub, nama);
    const u = await sso.prepare("SELECT id, email, nama FROM pengguna WHERE id = ?").bind(sub).first();
    return { data: [{ ...u, peran }] };
  },
  async otorisasi(req, env, sso) {
    const { sub } = await wajib(req, env), { data: o } = await bacaBody(req);
    const klien = klienSah(o?.klien);
    if (!/^[a-f0-9]{32}$/.test(o.state)) gagal(400, "state tidak sah");
    try { await izinDi(env, sso, sub, klien); } catch (e) { if (e.kode === 403) await catat(sso, sub, klien, false); throw e; }
    await catat(sso, sub, klien, true);
    const kode = await buatToken(sub, env.JWT_SECRET + ":kode", KODE_DETIK, { k: klien, j: b64(crypto.getRandomValues(new Uint8Array(16))) });
    return { data: [{ redirect: `${config[klien].asal[0]}/?auth/sso/1#sso=${kode}&state=${o.state}` }] };
  },
  async tukar(req, env, sso) {
    const { data: o } = await bacaBody(req);
    const klien = klienSah(o?.klien), asal = req.headers.get("Origin");
    if (asal && !config[klien].asal.includes(asal)) gagal(403, "Asal tidak diizinkan");
    const isi = await uraiToken(o.kode, env.JWT_SECRET + ":kode");
    if (!isi || isi.k !== klien) gagal(401, "Kode tidak sah atau kedaluwarsa");
    await sso.prepare("DELETE FROM percobaan WHERE sampai < ?").bind(Math.floor(Date.now() / 1000)).run();
    const baru = await sso.prepare("INSERT OR IGNORE INTO percobaan (kunci, jumlah, sampai) VALUES (?, 1, ?)").bind("kode:" + isi.j, isi.exp).run();
    if (!baru.meta.changes) gagal(401, "Kode sudah dipakai");
    await izinDi(env, sso, isi.sub, klien);
    return { data: [{ token: await buatToken(isi.sub, env.JWT_SECRET) }] };
  },
  // ganti sandi sendiri
  async sandi(req, env, sso) {
    const { sub } = await wajib(req, env), { data: o } = await bacaBody(req);
    await hitung(sso, "sandi:" + sub, MAKS_AKUN);
    const u = await sso.prepare("SELECT password FROM pengguna WHERE id = ? AND status = 'Aktif'").bind(sub).first();
    if (!u || typeof o?.lama !== "string" || !(await cocokSandi(o.lama, u.password))) gagal(400, "Sandi lama salah");
    await sso.prepare("UPDATE pengguna SET password = ? WHERE id = ?").bind(await buatSandi(o.baru), sub).run();
    return { data: [] };
  },
};

/* ---------- validasi ---------- */
async function bacaBody(req) {
  if (req.method !== "POST") return {};
  const teks = await req.text();
  if (teks.length > MAKS_BODY) gagal(413, "Body terlalu besar");
  try { return JSON.parse(teks || "{}") || {}; } catch { gagal(400, "JSON tidak sah"); }
}

async function periksa(masuk, tipe, baru, pakaiPassword) {
  if (!masuk || typeof masuk !== "object" || Array.isArray(masuk)) gagal(400, "data wajib berupa objek");
  const hasil = {};
  for (const [k, v] of Object.entries(masuk)) {
    if (k === "id") continue;
    if (k === "password" && pakaiPassword) {
      hasil.password = await buatSandi(v); continue;
    }
    const t = tipe.find((x) => x.id === k);
    if (!t) gagal(400, `Kolom tidak dikenal: ${k}`);
    if (v === "" || v === null) {
      if (t.perlu === "1" && !t.auto) gagal(400, `${k} wajib diisi`);
      if (k === "status") continue;
      hasil[k] = k === "nama" || t.nama === "text" || t.nama === "textarea" ? "" : null; continue;
    }
    if (["number", "rp", "ref"].includes(t.nama)) {
      const n = Number(v);
      if (!["number", "string"].includes(typeof v) || !Number.isFinite(n) || (t.nama !== "number" && !Number.isSafeInteger(n))) gagal(400, `${k} harus angka`);
      hasil[k] = n; continue;
    }
    if (typeof v !== "string") gagal(400, `${k} harus teks`);
    if (t.nama === "date" && !(/^\d{4}-\d{2}-\d{2}$/.test(v) && !isNaN(Date.parse(v)) && new Date(v).toISOString().startsWith(v))) gagal(400, `${k} harus YYYY-MM-DD`);
    if (t.nama === "option" && !t.arr.split(",").includes(v)) gagal(400, `${k} di luar pilihan`);
    hasil[k] = k === "email" ? v.trim().toLowerCase() : v;
  }
  if (baru) {
    for (const t of tipe) if (t.perlu === "1" && !t.auto && !punya(hasil, t.id)) gagal(400, `${t.id} wajib diisi`);
    if (pakaiPassword && !hasil.password) gagal(400, "password wajib diisi");
  }
  if (!Object.keys(hasil).length) gagal(400, "Tidak ada data");
  return hasil;
}

/* ---------- data domain. Nama tabel dan kolom hanya dari skema; nilai lewat bind(). ---------- */
async function jalankan(req, env, dbNama, bagian) {
  const [tb, act, param, lebih] = bagian;
  const app = config[dbNama], sso = env[config.sso.binding], d1 = env[app.binding];
  if (!tb || !act || lebih !== undefined) gagal(404, "Rute: /<db>/<tb>/<act>/<param>");
  if (!env.JWT_SECRET || env.JWT_SECRET.length < 32 || !sso || !d1) gagal(500, "Server belum dikonfigurasi");

  if (tb === "auth") {
    if (dbNama !== "sso" || !punya(rute, act) || param !== undefined) gagal(404, "Login hanya di /sso/auth/login");
    if (req.method !== "POST") gagal(405, "Metode tidak diizinkan");
    return rute[act](req, env, sso);
  }
  if (!punya(METODE, act)) gagal(404, "Aksi tidak dikenal");
  if (!METODE[act].includes(req.method)) gagal(405, "Metode tidak diizinkan");

  const user = await bacaToken(req, env.JWT_SECRET);
  if (!user) {
  const p = punya(app.tabel, tb) && app.tabel[tb].publik;
  if (!p || act !== "table") gagal(401, "Unauthorized");
  const kolom = ["id", ...p.kolom];
  const { results } = await d1.prepare(`SELECT ${kolom.map(q)} FROM ${q(tb)} WHERE ${p.saring || "1"} ORDER BY id LIMIT ${MAKS_BARIS}`).all();
  return { tipe: skema[dbNama][tb].filter((t) => kolom.includes(t.id)), data: results };
}
   
  const saya = await siapa(sso, d1, user.sub, dbNama), peran = saya.peran;
  if (!punya(app.tabel, tb)) gagal(404, "Tabel tidak ada");
  const def = app.tabel[tb];
  const delegasi = dbNama === "sso" && peran === "operator" && !!def.delegasi && (await diDelegasikan(sso, saya.id, def.delegasi));
  const hak = delegasi ? "cru" : punya(def.akses, peran) ? def.akses[peran] : "";
  if (!hak.includes(HAK[act])) gagal(403, "Tidak diizinkan");

  const pemilik = delegasi ? null : def.milik?.[peran];
  if (pemilik && HAK[act] !== "r") gagal(403, "Tidak diizinkan");
  const tipe = skema[dbNama][tb].filter((t) => !def.sembunyi?.[peran]?.includes(t.id));
  const kol = tipe.map((t) => q(t.id)).join(",");

  const perluId = ["read", "update", "delete"].includes(act);
  if (perluId ? !param : param !== undefined) gagal(400, perluId ? "param id wajib" : "Aksi ini tanpa param");
  const ids = perluId ? param.split(",") : [];
  if (ids.length > MAKS_HAPUS || (act !== "delete" && ids.length > 1) || ids.some((i) => !/^[1-9]\d{0,14}$/.test(i))) gagal(400, "id tidak sah");
  const id = Number(ids[0]);

  // saringan baris milik sendiri
  let saring = "1", nilai = [];
  if (pemilik) {
    saring = "(" + pemilik.map((k) => `${q(k)} = ?`).join(" OR ") + ")";
    nilai = pemilik.map(() => saya.id);
  }

  if (act === "table") {
    const { results } = await d1.prepare(`SELECT ${kol} FROM ${q(tb)} WHERE ${saring} ORDER BY id LIMIT ${MAKS_BARIS + 1}`).bind(...nilai).all();
    if (results.length > MAKS_BARIS) gagal(409, "Data melebihi batas baca");
    return { tipe, data: results };
  }
  if (act === "read") {
    const r = await d1.prepare(`SELECT ${kol} FROM ${q(tb)} WHERE id = ? AND ${saring}`).bind(id, ...nilai).first();
    if (!r) gagal(404, "Data tidak ada");
    return { tipe, data: [r] };
  }
  if (act === "delete") {
    const r = await d1.prepare(`DELETE FROM ${q(tb)} WHERE id IN (${ids.map(() => "?")})`).bind(...ids.map(Number)).run();
    if (!r.meta.changes) gagal(404, "Data tidak ada");
    return { data: [] };
  }
  const isi = await periksa((await bacaBody(req)).data, tipe, act === "create", def.password);
  if (delegasi) await jagaOperator(sso, tb, act, id, isi);
  const k = Object.keys(isi), v = Object.values(isi);
  if (act === "create") {
    const r = await d1.prepare(`INSERT INTO ${q(tb)} (${k.map(q)}) VALUES (${k.map(() => "?")})`).bind(...v).run();
    return { kode: 201, data: [{ id: r.meta.last_row_id }] };
  }
  const r = await d1.prepare(`UPDATE ${q(tb)} SET ${k.map((x) => q(x) + " = ?")} WHERE id = ?`).bind(...v, id).run();
  if (!r.meta.changes) gagal(404, "Data tidak ada");
  return { data: [{ id }] };
}

export default {
  async fetch(req, env) {
    const [dbNama = "", ...bagian] = new URL(req.url).pathname.split("/").filter(Boolean);
    const ada = punya(config, dbNama), asal = req.headers.get("Origin"), tb = bagian[0] || "";
    const head = { "Content-Type": "application/json", "Cache-Control": "no-store", Vary: "Origin" };
    // login di sso boleh dipanggil dari semua asal aplikasi
    const boleh = ada && (dbNama === "sso" && tb === "auth" ? Object.values(config).flatMap((c) => c.asal) : config[dbNama].asal);
    if (boleh && boleh.includes(asal)) Object.assign(head, {
      "Access-Control-Allow-Origin": asal,
      "Access-Control-Allow-Methods": "GET,POST,OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type, Authorization",
    });
    if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: head });
    const balas = (kode, isi) => new Response(JSON.stringify(isi), { status: kode, headers: head });
    try {
      if (!ada) gagal(404, "Database tidak ada");
      const { kode = 200, tipe, data } = await jalankan(req, env, dbNama, bagian);
      return balas(kode, { status: true, tb, tipe, data });
    } catch (e) {
      let kode = e.kode, msg = e.message;
      if (!(e instanceof Galat)) {
        const bentrok = /constraint/i.test(e.message);
        if (!bentrok) console.error(e);
        kode = bentrok ? 409 : 500;
        msg = bentrok ? "Data bentrok atau relasi tidak sah" : "Internal server error";
      }
      return balas(kode, { status: false, tb, msg, data: [] });
    }
  },
};
