-- Dibangkitkan alat/gen.mjs. Database: sso
CREATE TABLE IF NOT EXISTS "pengguna" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nama" TEXT NOT NULL DEFAULT '',
  "email" TEXT UNIQUE,
  "peran" TEXT,
  "slug" TEXT,
  "bio" TEXT,
  "profil" TEXT,
  "email_publik" TEXT,
  "telepon" TEXT,
  "website" TEXT,
  "instagram" TEXT,
  "facebook" TEXT,
  "x" TEXT,
  "linkedin" TEXT,
  "youtube" TEXT,
  "tiktok" TEXT,
  "github" TEXT,
  "terima_pesan" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT,
  "password" TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS "aplikasi" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kode" TEXT UNIQUE,
  "slug" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "kategori" TEXT,
  "url" TEXT,
  "uraian" TEXT,
  "pengguna_id" INTEGER REFERENCES "pengguna"("id") ON DELETE SET NULL,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "akses" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pengguna_id" INTEGER REFERENCES "pengguna"("id") ON DELETE CASCADE,
  "nama" TEXT NOT NULL DEFAULT '',
  "aplikasi_id" INTEGER REFERENCES "aplikasi"("id") ON DELETE CASCADE,
  "tgl" TEXT,
  "sampai" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Diajukan',
  "keterangan" TEXT,
  UNIQUE ("pengguna_id","aplikasi_id")
);
CREATE TABLE IF NOT EXISTS "log" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pengguna_id" INTEGER REFERENCES "pengguna"("id") ON DELETE CASCADE,
  "nama" TEXT NOT NULL DEFAULT '',
  "aplikasi_id" INTEGER REFERENCES "aplikasi"("id") ON DELETE CASCADE,
  "tgl" TEXT,
  "jam" TEXT,
  "hasil" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "pesan" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pengirim_id" INTEGER REFERENCES "pengguna"("id") ON DELETE CASCADE,
  "penerima_id" INTEGER REFERENCES "pengguna"("id") ON DELETE CASCADE,
  "nama" TEXT NOT NULL DEFAULT '',
  "isi" TEXT,
  "tgl" TEXT,
  "jam" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Belum dibaca',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "delegasi" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pengguna_id" INTEGER REFERENCES "pengguna"("id") ON DELETE CASCADE,
  "nama" TEXT NOT NULL DEFAULT '',
  "izin" TEXT,
  "sampai" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "percobaan" ("kunci" TEXT PRIMARY KEY, "jumlah" INTEGER NOT NULL, "sampai" INTEGER NOT NULL);
