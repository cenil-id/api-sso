# Instruksi Pengembang DonatJS API

Jawab dalam bahasa Indonesia, ringkas, dan patuhi aturan ini. Pasangan `INSTRUKSI.md` DonatJS Kit.

## 1. Konteks
Satu mesin (`index.js`), banyak database D1. Tahap awal: `sso`, `akademi`, `niaga`. Login hanya di `sso`.

| Berkas | Isi | Aturan |
| --- | --- | --- |
| `index.js` | mesin | Universal, tidak diubah per aplikasi |
| `config.js`, `wrangler.toml` | binding, asal, hak akses | Data saja |
| `data/<db>.data.js` | skema domain (sama dengan kit) | Sumber kebenaran |
| `skema.js`, `sql/*.sql` | hasil `node alat/gen.mjs` | Jangan diubah tangan |

Skema `sso` dari `data/sso.data.js`.

## 2. Prinsip
Reuse, DRY, Konsisten, Efisien, Modular, Scalable, tanpa dependensi runtime. Menambah tabel atau hak akses = menambah data.

## 3. Kontrak
Rute `/<db>/<tb>/<act>/<param>`, semua JSON.

| act | Metode | param | Body |
| --- | --- | --- | --- |
| `login` (`/sso/auth/login`) | POST | | `{"data":{"email","password"}}` |
| `table` | GET, POST | | |
| `read` | GET, POST | id | |
| `create` | POST | | `{"data":{}}` |
| `update` | POST | id | `{"data":{}}` |
| `delete` | POST | id atau id,id | |

Rute masuk lain (hanya `sso`, semua POST, body `{"data":{}}`):

| Rute | Token | data | Hasil |
| --- | --- | --- | --- |
| `/sso/auth/saya` | ya | `{klien?}` | `{id,email,nama,peran}`; izin ke `klien` ikut diperiksa |
| `/sso/auth/otorisasi` | ya | `{klien,state}` | `{redirect}` berisi kode 60 detik |
| `/sso/auth/tukar` | tidak | `{klien,kode}` | `{token}`; kode sekali pakai, asal harus milik klien |
| `/sso/auth/sandi` | ya | `{lama,baru}` | ganti sandi sendiri |

`klien` = nama database. Alamat kembali = `asal` pertama klien di `config.js`.

Respons: `{status, tb, tipe, data, msg}` dengan kode HTTP yang sesuai. Token: `Authorization: Bearer <token>`.

## 4. SSO dan hak akses
- `sso.akses` memberi izin masuk (status `Aktif`, dalam masa berlaku). `aplikasi.kode` = nama database.
- Peran di `akademi` dan `niaga` = kolom `peran` pada `pengguna` database itu dengan **email yang sama** (seperti kit). Tanpa profil, ditolak.
- Peran di `sso` = `sso.pengguna.peran`. Operator mengelola `pengguna`, `aplikasi`, atau `akses` sesuai `delegasi` yang berlaku, tanpa hapus, dan tidak boleh menyentuh akun admin atau operator.
- Login tercatat di `sso.log`.
- `milik` dan `sembunyi` di `config.js`. Yang tidak tertulis ditolak.

## 5. Keamanan
- Nama tabel dan kolom hanya dari skema; nilai lewat `bind()`.
- `JWT_SECRET` minimal 32 karakter, lewat `wrangler secret`.
- `password` di-hash (PBKDF2) dan tidak pernah dikirim.
- Login: 5 percobaan per akun per IP, 100 per IP, jeda 15 menit.
- CORS hanya asal di `config.js`. Data pribadi nyata: tinjau hak akses dahulu.

## 6. Cara kerja
Ubah `data/` atau `config.js`, jalankan `node alat/gen.mjs`, `node alat/postman.mjs`, `node uji.mjs`. Perubahan skema di database yang sudah ada memakai migrasi D1 (`CREATE TABLE IF NOT EXISTS` tidak mengubah kolom).

## 7. Catatan terbuka
- Mahasiswa dan pelanggan baru bisa membaca. Daftar kursus, ujian, penilaian otomatis, dan pemesanan belum ada.
- Mahasiswa melihat kursus dan materi berstatus Draf.
- Dosen bisa mengubah semua kursus, bukan hanya miliknya.
- Belum ada daftar mandiri atau reset password.
- Selain admin (dan operator berdelegasi di `sso`): profil sendiri tidak bisa diubah, pesan tidak bisa dikirim atau ditandai dibaca.
- Belum ada profil publik dan halaman publik (katalog, verifikasi sertifikat) tanpa login.
- Pelanggan belum bisa membaca penjualan miliknya.
- Delegasi hanya berlaku di `sso`, belum di `akademi`.
- Token klien berlaku juga untuk database lain yang boleh diakses akun itu.
- Token berlaku 8 jam; ganti password tidak mencabutnya (menonaktifkan akun atau akses mencabut).
- `jenis_diskon` menulis `keterangan` yang juga ditambah `_T`; generator membuang gandanya. Perbaiki di `niaga.data.js`.
- Data contoh `akademi` belum dimasukkan ke database.
- Pengajuan akses oleh pengguna (status `Diajukan`) belum ada.
- Frontend: `app-sso`, `app-niaga`, `app-akademi` tersambung lewat `api.js` yang sama persis; alamat API di `appApi` pada `config.js`.

## 8. Pasang
```bash
npx wrangler d1 create sso        # juga akademi, niaga; salin id ke wrangler.toml
npx wrangler d1 execute sso --remote --file=sql/sso.sql
npx wrangler d1 execute akademi --remote --file=sql/akademi.sql
npx wrangler d1 execute niaga --remote --file=sql/niaga.sql
npx wrangler secret put JWT_SECRET
node alat/admin.mjs admin@contoh.id "password-kuat"
npx wrangler d1 execute sso --remote --file=admin-sso.sql
npx wrangler d1 execute akademi --remote --file=admin-akademi.sql
npx wrangler d1 execute niaga --remote --file=admin-niaga.sql
rm admin-*.sql
npx wrangler deploy
```
Postman: impor `postman.json`, isi variabel `base`, `email`, `password`, lalu jalankan **Login**.
