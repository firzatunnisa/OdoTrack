const { Pool } = require('pg');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });

const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  port: parseInt(process.env.DB_PORT || '5432', 10),
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD || 'postgres',
  database: process.env.DB_NAME || 'odotrack',
  max: 10,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 5000,
});

pool.on('error', (err) => {
  console.error('[PostgreSQL] Unexpected error on idle client:', err.message);
});

/**
 * Inisialisasi otomatis tabel jika belum ada.
 */
async function initTables() {
  const client = await pool.connect();
  try {
    console.log('[PostgreSQL] Memeriksa struktur tabel database OdoTrack...');

    await client.query(`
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

      CREATE TABLE IF NOT EXISTS reminders (
          id VARCHAR(50) PRIMARY KEY,
          vehicle_id VARCHAR(50) REFERENCES vehicles(id) ON DELETE CASCADE,
          title VARCHAR(150) NOT NULL,
          category VARCHAR(20) NOT NULL,
          target_km INT,
          current_km INT,
          due_date DATE,
          status VARCHAR(20) DEFAULT 'safe',
          description TEXT DEFAULT '',
          is_enabled BOOLEAN DEFAULT TRUE,
          created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
      );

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

      ALTER TABLE users ADD COLUMN IF NOT EXISTS fcm_token TEXT;

      CREATE TABLE IF NOT EXISTS locations (
          id VARCHAR(50) PRIMARY KEY,
          name VARCHAR(150) NOT NULL,
          category VARCHAR(20) NOT NULL,
          address TEXT NOT NULL,
          open_hours VARCHAR(100) DEFAULT '',
          phone VARCHAR(50) DEFAULT '',
          rating NUMERIC(2,1) DEFAULT 4.5,
          latitude DOUBLE PRECISION NOT NULL,
          longitude DOUBLE PRECISION NOT NULL
      );
    `);

    // Seed lokasi bengkel & Samsat di area Padang
    await client.query(`
      INSERT INTO locations (id, name, category, address, open_hours, phone, rating, latitude, longitude) VALUES
        ('l1', 'AHASS Astra Motor - Padang', 'bengkel', 'Jl. Khatib Sulaiman No. 12, Padang', 'Buka • Tutup 17.00', '(0751) 7051234', 4.8, -0.9228, 100.3607),
        ('l2', 'Kantor Samsat Padang (Induk)', 'samsat', 'Jl. Asahan No. 2, Rimbo Kaluang, Padang', 'Buka • Tutup 15.00', '(0751) 7059988', 4.5, -0.9278, 100.3547),
        ('l3', 'Yamaha Tjahaja Baru Motor', 'bengkel', 'Jl. Damar No. 45, Padang Barat', 'Buka • Tutup 17.00', '(0751) 32188', 4.7, -0.9465, 100.3585),
        ('l4', 'Samsat Keliling (Plaza Andalas)', 'samsat', 'Pelataran Parkir Plaza Andalas, Padang', 'Buka • Tutup 14.00 (Khusus PKB Tahunan)', '0812-3456-7890', 4.6, -0.9533, 100.3596),
        ('l5', 'Bengkel Motor Berkah Jaya (Umum)', 'bengkel', 'Jl. Prof. Dr. Hamka No. 88, Padang', 'Buka • Tutup 20.00', '0852-1122-3344', 4.6, -0.8967, 100.3502)
      ON CONFLICT (id) DO NOTHING;
    `);

    // Pastikan user demo 'u_default' ada
    await client.query(`
      INSERT INTO users (id, name, email, phone, role)
      VALUES ('u_default', 'Nadila', 'nadila@gmail.com', '081234567890', 'Pemilik Kendaraan Pribadi')
      ON CONFLICT (id) DO UPDATE SET name = 'Nadila', email = 'nadila@gmail.com';

      INSERT INTO user_settings (user_id)
      VALUES ('u_default')
      ON CONFLICT (user_id) DO NOTHING;

      INSERT INTO vehicles (id, user_id, name, type, year, plate, odometer, is_active, status_message, last_service_date)
      VALUES ('1', 'u_default', 'Honda Scoopy', 'Scoopy', 2021, 'BA 4321 KZ', 12450, TRUE, 'Aktif', '2026-08-12')
      ON CONFLICT (id) DO NOTHING;
    `);

    console.log('[PostgreSQL] ✅ Tabel dan seed data siap digunakan!');
  } catch (err) {
    console.error('[PostgreSQL] ⚠️ Gagal menginisialisasi tabel:', err.message);
  } finally {
    client.release();
  }
}

module.exports = {
  pool,
  query: (text, params) => pool.query(text, params),
  initTables,
};
