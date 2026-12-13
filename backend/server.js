const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });

const db = require('./db');
const authRoutes = require('./modules/auth/auth.routes');
const vehicleRoutes = require('./modules/vehicles/vehicles.routes');
const serviceRoutes = require('./modules/services/services.routes');
const reminderRoutes = require('./modules/reminders/reminders.routes');
const profileRoutes = require('./modules/profile/profile.routes');
const notificationRoutes = require('./modules/notifications/notifications.routes');
const locationRoutes = require('./modules/locations/locations.routes');
const { UPLOADS_DIR, ensureUploadsDir } = require('./utils/imageStorage');
const notificationScheduler = require('./services/notificationScheduler');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));
app.use(morgan('dev'));
app.use(cors());
app.use(express.json({ limit: '50mb' }));
app.use(express.urlencoded({ limit: '50mb', extended: true }));

app.get('/', (req, res) => {
  res.json({
    status: 'success',
    message: 'OdoTrack Backend REST API is running',
    version: '1.0.0',
    database: `PostgreSQL (${process.env.DB_NAME || 'odotrack'})`,
    endpoints: {
      health: '/api/health',
      auth: {
        register: 'POST /api/auth/register',
        login: 'POST /api/auth/login',
        me: 'GET /api/auth/me',
      },
      vehicles: 'GET, POST, PUT, DELETE /api/vehicles',
      services: 'GET, POST, PUT, DELETE /api/services',
      reminders: 'GET, POST, PATCH, DELETE /api/reminders',
      profile: 'GET, PUT /api/profile',
    },
  });
});

app.get(['/api/health', '/api/healt'], async (req, res) => {
  try {
    const dbTest = await db.query('SELECT NOW() AS server_time, current_database() AS database;');
    res.json({
      status: 'ok',
      service: 'OdoTrack Backend API',
      database: dbTest.rows[0].database,
      server_time: dbTest.rows[0].server_time,
    });
  } catch (err) {
    res.status(503).json({
      status: 'error',
      message: 'Database connection failed: ' + err.message,
    });
  }
});

// Ensure DB schema is initialized before handling API requests (important for serverless)
let dbInitPromise = null;
function ensureDbInitialized() {
  if (!dbInitPromise) {
    dbInitPromise = db.initTables().catch((err) => {
      dbInitPromise = null;
      console.warn('[PostgreSQL] Peringatan koneksi database:', err.message);
    });
  }
  return dbInitPromise;
}

app.use(async (req, res, next) => {
  await ensureDbInitialized();
  next();
});

if (!process.env.VERCEL) {
  ensureUploadsDir();
  app.use('/uploads', express.static(UPLOADS_DIR));
}
app.use('/api/auth', authRoutes);
app.use('/api/vehicles', vehicleRoutes);
app.use('/api/services', serviceRoutes);
app.use('/api/reminders', reminderRoutes);
app.use('/api/profile', profileRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/locations', locationRoutes);

app.get('/api/docs.json', (req, res) => {
  res.json({
    openapi: '3.0.0',
    info: { title: 'OdoTrack REST API', version: '1.1.0' },
    paths: {
      '/api/health': { get: { summary: 'Health Check & PostgreSQL status' } },
      '/api/auth/register': { post: { summary: 'Register user baru (bcrypt + JWT)' } },
      '/api/auth/login': { post: { summary: 'Login user (bcrypt + JWT)' } },
      '/api/auth/reset-password': { post: { summary: 'Reset password user' } },
      '/api/vehicles': { get: { summary: 'Daftar motor user' }, post: { summary: 'Tambah/upsert motor' } },
      '/api/services': { get: { summary: 'Riwayat servis (?vehicleId, ?search, ?limit, ?offset)' }, post: { summary: 'Catat servis baru' } },
      '/api/reminders': { get: { summary: 'Daftar pengingat' }, post: { summary: 'Buat/update pengingat' } },
      '/api/profile': { get: { summary: 'Profil & pengaturan' }, put: { summary: 'Update nama & peran' } },
      '/api/profile/photo': { put: { summary: 'Upload/hapus foto profil' } },
      '/api/locations': { get: { summary: 'Lokasi bengkel & Samsat terdekat (?lat, ?lng, ?category)' } },
      '/api/notifications/register-device': { post: { summary: 'Daftarkan token FCM perangkat' } },
      '/api/notifications/due': { get: { summary: 'Cek pengingat H-30/H-7/H-1 jatuh tempo' } },
    },
  });
});

app.use('/docs', express.static(path.join(__dirname, 'public')));

app.use((req, res) => {
  res.status(404).json({
    status: 'error',
    message: 'Endpoint tidak ditemukan',
    path: req.originalUrl,
  });
});

app.use((err, req, res, next) => {
  console.error('[API Error]', err.stack);
  res.status(500).json({
    status: 'error',
    message: 'Internal Server Error: ' + err.message,
  });
});

// Start Server (hanya saat dijalankan langsung dengan node server.js, bukan serverless Vercel)
if (require.main === module) {
  app.listen(PORT, async () => {
    console.log(`=======================================================`);
    console.log(`🚀 OdoTrack REST API berjalan di http://localhost:${PORT}`);
    console.log(`📦 Database: PostgreSQL (Port ${process.env.DB_PORT || 5432}, DB: ${process.env.DB_NAME || 'odotrack'})`);
    console.log(`=======================================================`);

    await ensureDbInitialized();
    notificationScheduler.start();
  });
}

module.exports = app;
