// Membangkitkan postman.json
import { writeFileSync } from "node:fs";
import skema from "../skema.js";
const req = (name, method, path, data, skrip, auth = true) => ({
  name,
  request: {
    method, url: "{{base}}" + path,
    auth: auth ? { type: "bearer", bearer: [{ key: "token", value: "{{token}}" }] } : { type: "noauth" },
    header: data ? [{ key: "Content-Type", value: "application/json" }] : [],
    ...(data && { body: { mode: "raw", raw: JSON.stringify({ data }, null, 2), options: { raw: { language: "json" } } } }),
  },
  ...(skrip && { event: [{ listen: "test", script: { exec: [skrip] } }] }),
});
const simpan = (v, k) => `const j = pm.response.json(); if (j.status) pm.collectionVariables.set("${v}", j.data[0].${k});`;
const crud = (db, tb, baru, ubah) => [
  req(`${tb}: create`, "POST", `/${db}/${tb}/create`, baru, simpan("id_" + db, "id")),
  req(`${tb}: read`, "GET", `/${db}/${tb}/read/{{id_${db}}}`),
  req(`${tb}: update`, "POST", `/${db}/${tb}/update/{{id_${db}}}`, ubah),
  req(`${tb}: delete`, "POST", `/${db}/${tb}/delete/{{id_${db}}}`, {}),
];
const contoh = {
  sso: crud("sso", "pengguna", { email: "uji@contoh.id", nama: "Uji", password: "password-uji-123" }, { nama: "Uji Ubah" }),
  akademi: crud("akademi", "kursus", { kode: "K1", nama: "Kursus Uji" }, { nama: "Kursus Ubah" }),
  niaga: crud("niaga", "kategori", { kode: "K1", nama: "Kategori Uji" }, { nama: "Kategori Ubah" }),
};
writeFileSync("postman.json", JSON.stringify({
  info: { name: "DonatJS API", schema: "https://schema.getpostman.com/json/collection/v2.1.0/collection.json" },
  variable: [["base", "http://localhost:8787"], ["email", "admin@contoh.id"], ["password", ""], ["token", ""], ["id_sso", ""], ["id_akademi", ""], ["id_niaga", ""]].map(([key, value]) => ({ key, value })),
  item: [
    req("Login", "POST", "/sso/auth/login", { email: "{{email}}", password: "{{password}}" }, simpan("token", "token"), false),
    ...Object.entries(skema).map(([db, tabel]) => ({
      name: db,
      item: [...contoh[db], ...Object.keys(tabel).map((tb) => req(`${tb}: table`, "GET", `/${db}/${tb}/table`))],
    })),
  ],
}, null, 1));
