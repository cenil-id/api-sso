-- Dibangkitkan alat/gen.mjs. Database: akademi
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
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "kursus" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kode" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "slug" TEXT,
  "pengguna_id" INTEGER REFERENCES "pengguna"("id"),
  "deskripsi" TEXT,
  "lulus" REAL,
  "durasi" REAL,
  "status" TEXT NOT NULL DEFAULT 'Draf',
  "periode" TEXT,
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "materi" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kursus_id" INTEGER REFERENCES "kursus"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "urut" REAL,
  "isi" TEXT,
  "pdf" TEXT,
  "youtube" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "soal" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kursus_id" INTEGER REFERENCES "kursus"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "a" TEXT,
  "b" TEXT,
  "c" TEXT,
  "d" TEXT,
  "kunci" TEXT,
  "pdf" TEXT,
  "youtube" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "peserta" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pengguna_id" INTEGER REFERENCES "pengguna"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "kursus_id" INTEGER REFERENCES "kursus"("id"),
  "tgl" TEXT,
  "selesai" TEXT,
  "nilai" REAL,
  "status" TEXT NOT NULL DEFAULT 'Belajar',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "sertifikat" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nomor" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "pengguna_id" INTEGER REFERENCES "pengguna"("id"),
  "kursus_id" INTEGER REFERENCES "kursus"("id"),
  "tgl" TEXT,
  "nilai" REAL,
  "status" TEXT NOT NULL DEFAULT 'Berlaku',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "pesan" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pengirim_id" INTEGER REFERENCES "pengguna"("id"),
  "penerima_id" INTEGER REFERENCES "pengguna"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "isi" TEXT,
  "tgl" TEXT,
  "jam" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Belum dibaca',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "delegasi" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pengguna_id" INTEGER REFERENCES "pengguna"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "izin" TEXT,
  "sampai" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "unduhan" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nama" TEXT NOT NULL DEFAULT '',
  "jenis" TEXT,
  "berkas" TEXT,
  "keterangan" TEXT
);
