-- ============================================================
-- OdoTrack PostgreSQL Database Schema
-- Aplikasi Manajemen Servis dan Pengingat Pajak Sepeda Motor
-- ============================================================

-- 1. Tabel Pengguna (Users)
CREATE TABLE IF NOT EXISTS users (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(30) DEFAULT '',
    role VARCHAR(50) DEFAULT 'Pemilik Kendaraan Pribadi',
    password VARCHAR(255) DEFAULT '',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 2. Tabel Kendaraan (Vehicles)
CREATE TABLE IF NOT EXISTS vehicles (
    id VARCHAR(50) PRIMARY KEY,
    user_id VARCHAR(50) REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(50) NOT NULL,
    year INT DEFAULT 2021,
    plate VARCHAR(30) NOT NULL,
    odometer INT NOT NULL DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    status_message VARCHAR(150) DEFAULT 'Aktif',
    last_service_date DATE,
    image_path TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 3. Tabel Riwayat Servis (Services)
CREATE TABLE IF NOT EXISTS services (
    id VARCHAR(50) PRIMARY KEY,
    vehicle_id VARCHAR(50) REFERENCES vehicles(id) ON DELETE CASCADE,
    jenis_servis VARCHAR(100) NOT NULL,
    tanggal DATE NOT NULL,
    kilometer INT NOT NULL,
    biaya INT NOT NULL,
    catatan TEXT DEFAULT '',
    nota_image_path TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 4. Tabel Pengingat (Reminders)
CREATE TABLE IF NOT EXISTS reminders (
    id VARCHAR(50) PRIMARY KEY,
    vehicle_id VARCHAR(50) REFERENCES vehicles(id) ON DELETE CASCADE,
    title VARCHAR(150) NOT NULL,
    category VARCHAR(20) NOT NULL CHECK (category IN ('service', 'tax')),
    target_km INT,
    current_km INT,
    due_date DATE,
    status VARCHAR(20) DEFAULT 'safe',
    description TEXT DEFAULT '',
    is_enabled BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 5. Tabel Pengaturan Notifikasi (Notification Settings)
CREATE TABLE IF NOT EXISTS user_settings (
    user_id VARCHAR(50) PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    notif_service BOOLEAN DEFAULT TRUE,
    notif_tax BOOLEAN DEFAULT TRUE,
    notif_h7 BOOLEAN DEFAULT TRUE,
    notif_h30 BOOLEAN DEFAULT TRUE,
    notif_h1 BOOLEAN DEFAULT TRUE,
    sound_enabled BOOLEAN DEFAULT TRUE,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- SEED DATA AWAL (DEFAULT DEMO DATA)
-- ============================================================

-- Akun Default: Nadila
INSERT INTO users (id, name, email, phone, role)
VALUES ('u_default', 'Nadila', 'nadila@gmail.com', '081234567890', 'Pemilik Kendaraan Pribadi')
ON CONFLICT (id) DO NOTHING;

INSERT INTO user_settings (user_id)
VALUES ('u_default')
ON CONFLICT (user_id) DO NOTHING;

-- Kendaraan Default: Honda Scoopy
INSERT INTO vehicles (id, user_id, name, type, year, plate, odometer, is_active, status_message, last_service_date)
VALUES ('1', 'u_default', 'Honda Scoopy', 'Scoopy', 2021, 'BA 4321 KZ', 12450, TRUE, 'Aktif', '2026-08-12')
ON CONFLICT (id) DO NOTHING;

-- Riwayat Servis Default
INSERT INTO services (id, vehicle_id, jenis_servis, tanggal, kilometer, biaya, catatan)
VALUES 
('1', '1', 'Servis Ringan & Ganti Oli Mesin', '2026-08-12', 12450, 150000, 'Ganti oli MPX 2 dan pembersihan CVT berkala.'),
('2', '1', 'Ganti Oli & Filter Oli', '2026-05-15', 9500, 85000, 'Ganti oli mesin synthetic dan filter oli baru.'),
('3', '1', 'Ganti Kampas Rem', '2026-02-10', 6500, 120000, 'Ganti kampas rem depan original.')
ON CONFLICT (id) DO NOTHING;

-- Pengingat Default
INSERT INTO reminders (id, vehicle_id, title, category, target_km, current_km, due_date, status, description, is_enabled)
VALUES 
('1', '1', 'Ganti Oli Mesin', 'service', 14450, 12450, NULL, 'warning', 'Gunakan oli AHM Oil SPX 2 10W-30 (0.8L) untuk performa optimal.', TRUE),
('2', '1', 'Pajak STNK Tahunan', 'tax', NULL, NULL, CURRENT_DATE + INTERVAL '6 days', 'critical', 'Jatuh tempo pembayaran PKB & SWDKLLJ di Samsat terdekat atau aplikasi Signal.', TRUE),
('3', '1', 'Pemeriksaan CVT & Filter Udara', 'service', 15000, 12450, NULL, 'safe', 'Bersihkan saringan udara dan periksa roller CVT.', TRUE),
('4', '1', 'Pajak STNK 5 Tahunan & Ganti Plat', 'tax', NULL, NULL, CURRENT_DATE + INTERVAL '350 days', 'safe', 'Cek fisik kendaraan di Samsat Induk untuk perpanjangan masa berlaku STNK 5 tahun.', TRUE)
ON CONFLICT (id) DO NOTHING;
