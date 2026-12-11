const express = require('express');
const router = express.Router();
const db = require('../db');
const scheduler = require('../services/notificationScheduler');

// POST /api/notifications/register-device - Simpan FCM token / FID perangkat user
router.post('/register-device', async (req, res) => {
  try {
    const { userId, fcmToken } = req.body;
    if (!userId || !fcmToken) {
      return res.status(400).json({ success: false, message: 'userId dan fcmToken wajib diisi!' });
    }
    await db.query(
      'UPDATE users SET fcm_token = $1, updated_at = CURRENT_TIMESTAMP WHERE id = $2;',
      [fcmToken.trim(), userId.trim()]
    );
    res.json({ success: true, message: 'Device token berhasil didaftarkan untuk notifikasi otomatis.' });
  } catch (err) {
    console.error('Register device error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// GET /api/notifications/due - Lihat daftar pengingat H-30, H-7, H-1 yang jatuh tempo
router.get('/due', async (req, res) => {
  try {
    const { userId } = req.query;
    const due = await scheduler.findDueNotifications(userId || null);
    res.json({ success: true, count: due.length, data: due });
  } catch (err) {
    console.error('Fetch due notifications error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/notifications/check-now - Picu pengecekan & pengiriman FCM otomatis sekarang
router.post('/check-now', async (req, res) => {
  try {
    const { userId } = req.body || {};
    const result = await scheduler.dispatchDueNotifications(userId || null);
    res.json({ success: true, data: result });
  } catch (err) {
    console.error('Check-now notifications error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
