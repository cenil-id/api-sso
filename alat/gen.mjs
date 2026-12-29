// Membangkitkan skema.js dan sql/*.sql dari data/*.data.js. Jalankan: node alat/gen.mjs
import { readFileSync, writeFileSync } from "node:fs";
import vm from "node:vm";
const kol = (id, nama = "text", arr = "", perlu = "0") => ({ id, nama, arr, info: "", perlu });
const semua = {};
for (const db of ["sso", "akademi", "niaga"]) {
  const ctx = vm.createContext({});
  vm.runInContext(readFileSync("alat/dataset.js", "utf8") + readFileSync(`data/${db}.data.js`, "utf8"), ctx);
  semua[db] = {};
  for (const [tb, { tipe }] of Object.entries(JSON.parse(JSON.stringify(ctx.dataset)))) {
    // _T selalu menambah "keterangan": buang kolom ganda
    semua[db][tb] = tipe.filter((t, i) => tipe.findIndex((x) => x.id === t.id) === i);
  }
  if (db === "sso") semua.sso.pengguna = semua.sso.pengguna.filter((t) => t.id !== "password"); // tidak pernah dikirim
}
const q = (s) => `"${s}"`, teks = (s) => `'${s.replace(/'/g, "''")}'`;
for (const [db, tabel] of Object.entries(semua)) {
  let sql = `-- Dibangkitkan alat/gen.mjs. Database: ${db}\n`;
  for (const [tb, tipe] of Object.entries(tabel)) {
    const baris = tipe.map((t) => {
      if (t.id === "id") return `"id" INTEGER PRIMARY KEY AUTOINCREMENT`;
      let d = `${q(t.id)} ${["rp", "ref"].includes(t.nama) ? "INTEGER" : t.nama === "number" ? "REAL" : "TEXT"}`;
      if (t.nama === "ref") d += ` REFERENCES ${q(t.arr)}("id")` + (db === "sso" ? (tb === "aplikasi" ? " ON DELETE SET NULL" : " ON DELETE CASCADE") : "");
      else if (t.id === "status") d += ` NOT NULL DEFAULT ${teks(t.arr.split(",")[0])}`;
      else if (t.id === "nama") d += " NOT NULL DEFAULT ''";
      if ((tb === "pengguna" && t.id === "email") || (tb === "aplikasi" && t.id === "kode")) d += " UNIQUE";
      return d;
    });
    if (db === "sso" && tb === "pengguna") baris.push(`"password" TEXT NOT NULL`);
    if (db === "sso" && tb === "akses") baris.push(`UNIQUE ("pengguna_id","aplikasi_id")`);
    sql += `CREATE TABLE IF NOT EXISTS ${q(tb)} (\n  ${baris.join(",\n  ")}\n);\n`;
  }
  if (db === "sso") sql += `CREATE TABLE IF NOT EXISTS "percobaan" ("kunci" TEXT PRIMARY KEY, "jumlah" INTEGER NOT NULL, "sampai" INTEGER NOT NULL);\n`;
  writeFileSync(`sql/${db}.sql`, sql);
}
writeFileSync("skema.js", "// Dibangkitkan alat/gen.mjs. Jangan diubah tangan.\nexport default " + JSON.stringify(semua) + ";\n");
