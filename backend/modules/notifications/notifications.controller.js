const db = require('../../db');
const scheduler = require('../../services/notificationScheduler');

async function registerDevice(req, res) {
  try {
    const userId = req.user?.id || req.body.userId;
    const { fcmToken } = req.body;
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
}

async function getDue(req, res) {
  try {
    const userId = req.user?.id || req.query.userId || null;
    const due = await scheduler.findDueNotifications(userId);
    res.json({ success: true, count: due.length, data: due });
  } catch (err) {
    console.error('Fetch due notifications error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
}

async function checkNow(req, res) {
  try {
    const userId = req.user?.id || req.body?.userId || null;
    const result = await scheduler.dispatchDueNotifications(userId);
    res.json({ success: true, data: result });
  } catch (err) {
    console.error('Check-now notifications error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
}

module.exports = { registerDevice, getDue, checkNow };
