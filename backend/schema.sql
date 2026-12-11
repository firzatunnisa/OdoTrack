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

-- Tidak ada akun atau data contoh: pengguna mendaftar sendiri lewat aplikasi.
