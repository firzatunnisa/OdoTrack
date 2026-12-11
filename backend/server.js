const express = require('express');
const cors = require('cors');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });

const db = require('./db');
const authRoutes = require('./routes/auth');
const vehicleRoutes = require('./routes/vehicles');
const serviceRoutes = require('./routes/services');
const reminderRoutes = require('./routes/reminders');
const profileRoutes = require('./routes/profile');
const notificationRoutes = require('./routes/notifications');
const { UPLOADS_DIR, ensureUploadsDir } = require('./utils/imageStorage');
const notificationScheduler = require('./services/notificationScheduler');

const app = express();
const PORT = process.env.PORT || 3000;

// Middlewares
app.use(cors());
app.use(express.json({ limit: '50mb' }));
app.use(express.urlencoded({ limit: '50mb', extended: true }));

// Root Route - Normal REST API Response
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

// Health Check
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

// Mount API Routes
ensureUploadsDir();
app.use('/uploads', express.static(UPLOADS_DIR));
app.use('/api/auth', authRoutes);
app.use('/api/vehicles', vehicleRoutes);
app.use('/api/services', serviceRoutes);
app.use('/api/reminders', reminderRoutes);
app.use('/api/profile', profileRoutes);
app.use('/api/notifications', notificationRoutes);

// Optional visual docs route if needed
app.use('/docs', express.static(path.join(__dirname, 'public')));

// 404 Handler
app.use((req, res) => {
  res.status(404).json({
    status: 'error',
    message: 'Endpoint tidak ditemukan',
    path: req.originalUrl,
  });
});

// Global Error Handler
app.use((err, req, res, next) => {
  console.error('[API Error]', err.stack);
  res.status(500).json({
    status: 'error',
    message: 'Internal Server Error: ' + err.message,
  });
});

// Start Server
app.listen(PORT, async () => {
  console.log(`=======================================================`);
  console.log(`🚀 OdoTrack REST API berjalan di http://localhost:${PORT}`);
  console.log(`📦 Database: PostgreSQL (Port ${process.env.DB_PORT || 5433}, DB: ${process.env.DB_NAME || 'odotrack'})`);
  console.log(`=======================================================`);

  try {
    await db.initTables();
    notificationScheduler.start();
  } catch (err) {
    console.warn('[PostgreSQL] Peringatan koneksi database:', err.message);
  }
});
