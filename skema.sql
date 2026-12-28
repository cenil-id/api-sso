-- skema.sql : database D1 "sso" (cc70e8d7-e75b-4165-bc6f-5894dfd30582)
-- Jalankan: npx wrangler d1 execute sso --remote --file=skema.sql -c auth/wrangler.toml
-- Aman dijalankan ulang (IF NOT EXISTS / INSERT OR IGNORE).

CREATE TABLE IF NOT EXISTS pengguna (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  nama         TEXT NOT NULL,
  email        TEXT NOT NULL UNIQUE COLLATE NOCASE,
  sandi        TEXT NOT NULL,                 -- pbkdf2$iterasi$salt$hash
  peran        TEXT NOT NULL DEFAULT 'pengguna' CHECK (peran IN ('pengguna','operator','admin')),
  status       TEXT NOT NULL DEFAULT 'Aktif'    CHECK (status IN ('Aktif','Nonaktif')),
  slug         TEXT UNIQUE,
  bio          TEXT NOT NULL DEFAULT '',
  profil       TEXT NOT NULL DEFAULT 'Privat'   CHECK (profil IN ('Privat','Publik')),
  email_publik TEXT NOT NULL DEFAULT '',
  telepon      TEXT NOT NULL DEFAULT '',
  website      TEXT NOT NULL DEFAULT '',
  instagram    TEXT NOT NULL DEFAULT '',
  facebook     TEXT NOT NULL DEFAULT '',
  x            TEXT NOT NULL DEFAULT '',
  linkedin     TEXT NOT NULL DEFAULT '',
  youtube      TEXT NOT NULL DEFAULT '',
  tiktok       TEXT NOT NULL DEFAULT '',
  github       TEXT NOT NULL DEFAULT '',
  terima_pesan TEXT NOT NULL DEFAULT 'Ya'       CHECK (terima_pesan IN ('Ya','Tidak')),
  dibuat       TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS aplikasi (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  kode        TEXT NOT NULL UNIQUE,
  slug        TEXT UNIQUE,                    -- id klien SSO; NULL = belum memakai SSO
  nama        TEXT NOT NULL,
  kategori    TEXT NOT NULL DEFAULT 'Layanan' CHECK (kategori IN ('Akademik','Kantor','Layanan')),
  url         TEXT NOT NULL,                  -- tujuan redirect SSO, hanya dari tabel ini
  uraian      TEXT NOT NULL DEFAULT '',
  pengguna_id INTEGER REFERENCES pengguna(id) ON DELETE SET NULL,  -- operator pemilik
  status      TEXT NOT NULL DEFAULT 'Aktif' CHECK (status IN ('Aktif','Nonaktif'))
);

CREATE TABLE IF NOT EXISTS akses (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  pengguna_id INTEGER NOT NULL REFERENCES pengguna(id) ON DELETE CASCADE,
  aplikasi_id INTEGER NOT NULL REFERENCES aplikasi(id) ON DELETE CASCADE,
  tgl         TEXT NOT NULL DEFAULT (date('now','+7 hours')),
  sampai      TEXT NOT NULL DEFAULT '',       -- '' = tanpa batas
  status      TEXT NOT NULL DEFAULT 'Diajukan' CHECK (status IN ('Diajukan','Aktif','Dicabut')),
  UNIQUE (pengguna_id, aplikasi_id)
);

CREATE TABLE IF NOT EXISTS delegasi (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  pengguna_id INTEGER NOT NULL REFERENCES pengguna(id) ON DELETE CASCADE,
  izin        TEXT NOT NULL CHECK (izin IN ('Pengguna','Aplikasi','Akses')),
  sampai      TEXT NOT NULL,
  UNIQUE (pengguna_id, izin)
);

CREATE TABLE IF NOT EXISTS log (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  pengguna_id INTEGER REFERENCES pengguna(id) ON DELETE SET NULL,
  aplikasi_id INTEGER REFERENCES aplikasi(id) ON DELETE SET NULL,
  tgl         TEXT NOT NULL DEFAULT (date('now','+7 hours')),
  jam         TEXT NOT NULL DEFAULT (strftime('%H:%M','now','+7 hours')),
  hasil       TEXT NOT NULL CHECK (hasil IN ('Berhasil','Ditolak'))
);

CREATE TABLE IF NOT EXISTS pesan (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  pengirim_id INTEGER NOT NULL REFERENCES pengguna(id) ON DELETE CASCADE,
  penerima_id INTEGER NOT NULL REFERENCES pengguna(id) ON DELETE CASCADE,
  nama        TEXT NOT NULL,                  -- judul pesan
  isi         TEXT NOT NULL,
  tgl         TEXT NOT NULL DEFAULT (date('now','+7 hours')),
  jam         TEXT NOT NULL DEFAULT (strftime('%H:%M','now','+7 hours')),
  status      TEXT NOT NULL DEFAULT 'Belum dibaca' CHECK (status IN ('Belum dibaca','Dibaca'))
);

-- Sesi: token acak, yang disimpan hanya hash SHA-256.
-- aplikasi_id NULL = sesi portal; terisi = token milik aplikasi klien (anak sesi portal).
CREATE TABLE IF NOT EXISTS sesi (
  token_hash  TEXT PRIMARY KEY,
  pengguna_id INTEGER NOT NULL REFERENCES pengguna(id) ON DELETE CASCADE,
  aplikasi_id INTEGER REFERENCES aplikasi(id) ON DELETE CASCADE,
  induk       TEXT REFERENCES sesi(token_hash) ON DELETE CASCADE,
  kedaluwarsa INTEGER NOT NULL                -- epoch detik
);

-- Kode SSO sekali pakai (umur 60 detik)
CREATE TABLE IF NOT EXISTS kode_sso (
  kode_hash   TEXT PRIMARY KEY,
  sesi_hash   TEXT NOT NULL REFERENCES sesi(token_hash) ON DELETE CASCADE,
  aplikasi_id INTEGER NOT NULL REFERENCES aplikasi(id) ON DELETE CASCADE,
  challenge   TEXT,                           -- PKCE S256 (opsional)
  kedaluwarsa INTEGER NOT NULL
);

-- Pembatas percobaan login
CREATE TABLE IF NOT EXISTS percobaan_login (
  kunci TEXT NOT NULL,                        -- email|ip
  waktu INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS ix_akses_app      ON akses(aplikasi_id);
CREATE INDEX IF NOT EXISTS ix_log_pengguna   ON log(pengguna_id);
CREATE INDEX IF NOT EXISTS ix_log_app        ON log(aplikasi_id);
CREATE INDEX IF NOT EXISTS ix_pesan_penerima ON pesan(penerima_id);
CREATE INDEX IF NOT EXISTS ix_sesi_pengguna  ON sesi(pengguna_id);
CREATE INDEX IF NOT EXISTS ix_sesi_induk     ON sesi(induk);
CREATE INDEX IF NOT EXISTS ix_percobaan      ON percobaan_login(kunci, waktu);

-- Data awal: dua klien SSO yang ada di config.js. Akun admin dibuat lewat alat/buat-admin.mjs.
INSERT OR IGNORE INTO aplikasi (kode, slug, nama, kategori, url, uraian) VALUES
  ('LMS',   'akademi', 'DonatJS Learn', 'Akademik', 'https://akademi.donat.id/', 'Kursus, ujian, dan sertifikat.'),
  ('NIAGA', 'niaga',   'Niaga',         'Kantor',   'https://niaga.donat.id/',   'Penjualan, distribusi, dan akuntansi.');
