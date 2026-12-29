// Membuat admin pertama. Pakai: node alat/admin.mjs email "password"  -> menulis admin-{sso,akademi,niaga}.sql (hapus setelah dijalankan)
import { pbkdf2Sync, randomBytes } from "node:crypto";
import { writeFileSync } from "node:fs";
const [email, sandi] = process.argv.slice(2);
if (!email || !sandi || sandi.length < 8) { console.error('Pakai: node alat/admin.mjs email "sandi-min-8"'); process.exit(1); }
const t = (s) => `'${s.replace(/'/g, "''")}'`;
const garam = randomBytes(16);
const hash = `${garam.toString("base64url")}.${pbkdf2Sync(sandi, garam, 100000, 32, "sha256").toString("base64url")}`;
const e = t(email.trim().toLowerCase());
writeFileSync("admin-sso.sql", `INSERT INTO pengguna (email,nama,peran,password) VALUES (${e},'Admin','admin',${t(hash)});
INSERT OR IGNORE INTO aplikasi (kode,slug,nama) VALUES ('sso','sso','SSO'),('akademi','akademi','Akademi'),('niaga','niaga','Niaga');
INSERT INTO akses (pengguna_id,aplikasi_id,status) SELECT p.id, a.id, 'Aktif' FROM pengguna p, aplikasi a WHERE p.email = ${e};
`);
for (const db of ["akademi", "niaga"]) writeFileSync(`admin-${db}.sql`, `INSERT INTO pengguna (email,nama,peran) VALUES (${e},'Admin','admin');\n`);
console.log("admin-sso.sql, admin-akademi.sql, admin-niaga.sql dibuat");
