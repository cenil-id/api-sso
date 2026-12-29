-- Dibangkitkan alat/gen.mjs. Database: niaga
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
CREATE TABLE IF NOT EXISTS "jenis_diskon" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kode" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "kelompok" TEXT,
  "tipe" TEXT,
  "nilai" REAL,
  "keterangan" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif'
);
CREATE TABLE IF NOT EXISTS "kontak" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kode" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "kategori" TEXT,
  "telepon" TEXT,
  "email" TEXT,
  "kota" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "pengguna_id" INTEGER REFERENCES "pengguna"("id"),
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "kategori" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kode" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "produk" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kode" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "kategori_id" INTEGER REFERENCES "kategori"("id"),
  "satuan" TEXT,
  "harga" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "produk_detail" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "produk_id" INTEGER REFERENCES "produk"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "kontak_id" INTEGER REFERENCES "kontak"("id"),
  "gudang_id" INTEGER REFERENCES "gudang"("id"),
  "toko_id" INTEGER REFERENCES "toko"("id"),
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "gudang" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kode" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "kota" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "toko" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kode" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "kota" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "armada" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kode" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "sopir" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "akun" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kode" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "jenis" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "stok_gudang" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "gudang_id" INTEGER REFERENCES "gudang"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "produk_id" INTEGER REFERENCES "produk"("id"),
  "stok" REAL,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "stok_toko" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "toko_id" INTEGER REFERENCES "toko"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "produk_id" INTEGER REFERENCES "produk"("id"),
  "stok" REAL,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "penjualan" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nomor" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "tgl" TEXT,
  "pelanggan_id" INTEGER REFERENCES "kontak"("id"),
  "gudang_id" INTEGER REFERENCES "gudang"("id"),
  "distribusi" TEXT,
  "alamat" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Draft',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "penjualan_item" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "penjualan_id" INTEGER REFERENCES "penjualan"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "produk_id" INTEGER REFERENCES "produk"("id"),
  "jumlah" REAL,
  "harga" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "pembayaran" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "penjualan_id" INTEGER REFERENCES "penjualan"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "tgl" TEXT,
  "metode" TEXT,
  "jumlah" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "diskon_jual" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "penjualan_id" INTEGER REFERENCES "penjualan"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "jenis_diskon_id" INTEGER REFERENCES "jenis_diskon"("id"),
  "jumlah" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "kasir" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nomor" TEXT,
  "tgl" TEXT,
  "kegiatan" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "metode" TEXT,
  "bayar" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'Draft',
  "ringkasan" TEXT,
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "kasir_item" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "kasir_id" INTEGER REFERENCES "kasir"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "produk_id" INTEGER REFERENCES "produk"("id"),
  "jumlah" REAL,
  "harga" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "pembelian" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nomor" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "tgl" TEXT,
  "pemasok_id" INTEGER REFERENCES "kontak"("id"),
  "gudang_id" INTEGER REFERENCES "gudang"("id"),
  "status" TEXT NOT NULL DEFAULT 'Draft',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "pembelian_item" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pembelian_id" INTEGER REFERENCES "pembelian"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "produk_id" INTEGER REFERENCES "produk"("id"),
  "jumlah" REAL,
  "harga" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "pelunasan" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pembelian_id" INTEGER REFERENCES "pembelian"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "tgl" TEXT,
  "metode" TEXT,
  "jumlah" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "diskon_beli" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pembelian_id" INTEGER REFERENCES "pembelian"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "jenis_diskon_id" INTEGER REFERENCES "jenis_diskon"("id"),
  "jumlah" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "pengiriman" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nomor" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "tgl" TEXT,
  "penjualan_id" INTEGER REFERENCES "penjualan"("id"),
  "armada_id" INTEGER REFERENCES "armada"("id"),
  "tujuan" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Disiapkan',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "pengiriman_item" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "pengiriman_id" INTEGER REFERENCES "pengiriman"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "produk_id" INTEGER REFERENCES "produk"("id"),
  "jumlah" REAL,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "penerimaan" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nomor" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "tgl" TEXT,
  "pembelian_id" INTEGER REFERENCES "pembelian"("id"),
  "gudang_id" INTEGER REFERENCES "gudang"("id"),
  "status" TEXT NOT NULL DEFAULT 'Dalam Perjalanan',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "penerimaan_item" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "penerimaan_id" INTEGER REFERENCES "penerimaan"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "produk_id" INTEGER REFERENCES "produk"("id"),
  "jumlah" REAL,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "retur" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nomor" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "tgl" TEXT,
  "jenis" TEXT,
  "rujukan" TEXT,
  "gudang_id" INTEGER REFERENCES "gudang"("id"),
  "alasan" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Draft',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "retur_item" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "retur_id" INTEGER REFERENCES "retur"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "produk_id" INTEGER REFERENCES "produk"("id"),
  "jumlah" REAL,
  "harga" INTEGER,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "mutasi" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nomor" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "tgl" TEXT,
  "dari_id" INTEGER REFERENCES "gudang"("id"),
  "ke_gudang_id" INTEGER REFERENCES "gudang"("id"),
  "ke_toko_id" INTEGER REFERENCES "toko"("id"),
  "status" TEXT NOT NULL DEFAULT 'Draft',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "mutasi_item" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "mutasi_id" INTEGER REFERENCES "mutasi"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "produk_id" INTEGER REFERENCES "produk"("id"),
  "jumlah" REAL,
  "status" TEXT NOT NULL DEFAULT 'Aktif',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "jurnal" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "nomor" TEXT,
  "tgl" TEXT,
  "nama" TEXT NOT NULL DEFAULT '',
  "status" TEXT NOT NULL DEFAULT 'Draft',
  "keterangan" TEXT
);
CREATE TABLE IF NOT EXISTS "jurnal_item" (
  "id" INTEGER PRIMARY KEY AUTOINCREMENT,
  "jurnal_id" INTEGER REFERENCES "jurnal"("id"),
  "nama" TEXT NOT NULL DEFAULT '',
  "akun_id" INTEGER REFERENCES "akun"("id"),
  "debit" INTEGER,
  "kredit" INTEGER,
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
