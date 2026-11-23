const { Client } = require('pg');
const fs = require('fs');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });

async function setup() {
  const host = process.env.DB_HOST || 'localhost';
  const port = parseInt(process.env.DB_PORT || '5432', 10);
  const user = process.env.DB_USER || 'postgres';
  const password = process.env.DB_PASSWORD || 'postgres';
  const dbName = process.env.DB_NAME || 'odotrack';

  console.log(`[Setup] Menghubungkan ke PostgreSQL (${host}:${port}) sebagai superuser '${user}'...`);

  // 1. Hubungkan ke database default 'postgres' untuk membuat database 'odotrack' jika belum ada
  const rootClient = new Client({
    host,
    port,
    user,
    password,
    database: 'postgres',
  });

  try {
    await rootClient.connect();
    console.log('[Setup] Terhubung ke server PostgreSQL.');

    const checkDb = await rootClient.query(`SELECT 1 FROM pg_database WHERE datname = $1;`, [dbName]);
    if (checkDb.rows.length === 0) {
      console.log(`[Setup] Membuat database '${dbName}'...`);
      await rootClient.query(`CREATE DATABASE "${dbName}";`);
      console.log(`[Setup] ✅ Database '${dbName}' berhasil dibuat!`);
    } else {
      console.log(`[Setup] Database '${dbName}' sudah ada.`);
    }
  } catch (err) {
    console.error('[Setup] ⚠️ Gagal menghubungkan ke PostgreSQL server:', err.message);
    console.error('Pastikan service PostgreSQL sedang berjalan!');
    process.exit(1);
  } finally {
    await rootClient.end();
  }

  // 2. Hubungkan ke database 'odotrack' dan jalankan schema.sql
  const targetClient = new Client({
    host,
    port,
    user,
    password,
    database: dbName,
  });

  try {
    await targetClient.connect();
    console.log(`[Setup] Menjalankan schema.sql di database '${dbName}'...`);

    const sqlPath = path.join(__dirname, 'schema.sql');
    const sql = fs.readFileSync(sqlPath, 'utf8');

    await targetClient.query(sql);
    console.log('[Setup] ✅ Schema & data awal OdoTrack berhasil diinisialisasi!');
  } catch (err) {
    console.error('[Setup] ⚠️ Gagal mengeksekusi schema.sql:', err.message);
  } finally {
    await targetClient.end();
  }
}

setup();
