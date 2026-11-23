const express = require('express');
const router = express.Router();
const db = require('../db');

// GET /api/profile - Ambil profil pengguna dan setting
router.get('/', async (req, res) => {
  try {
    const userId = req.query.userId || 'u_default';
    const userRes = await db.query('SELECT id, name, email, phone, role FROM users WHERE id = $1', [userId]);
    const settingsRes = await db.query('SELECT * FROM user_settings WHERE user_id = $1', [userId]);

    if (userRes.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'User tidak ditemukan' });
    }

    res.json({
      success: true,
      data: {
        profile: userRes.rows[0],
        settings: settingsRes.rows[0] || {},
      },
    });
  } catch (err) {
    console.error('Fetch profile error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// PUT /api/profile - Update nama dan status/role pengguna
router.put('/', async (req, res) => {
  try {
    const { userId, name, role } = req.body;
    const targetId = userId || 'u_default';

    const result = await db.query(`
      UPDATE users SET
        name = COALESCE($1, name),
        role = COALESCE($2, role),
        updated_at = CURRENT_TIMESTAMP
      WHERE id = $3
      RETURNING id, name, email, phone, role;
    `, [name ? name.trim() : null, role ? role.trim() : null, targetId]);

    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'User tidak ditemukan' });
    }

    res.json({ success: true, message: 'Profil berhasil diperbarui!', data: result.rows[0] });
  } catch (err) {
    console.error('Update profile error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// PUT /api/profile/settings - Update preferensi notifikasi
router.put('/settings', async (req, res) => {
  try {
    const { userId, notifService, notifTax, notifH7, notifH30, notifH1, soundEnabled } = req.body;
    const targetId = userId || 'u_default';

    const result = await db.query(`
      INSERT INTO user_settings (user_id, notif_service, notif_tax, notif_h7, notif_h30, notif_h1, sound_enabled)
      VALUES ($1, $2, $3, $4, $5, $6, $7)
      ON CONFLICT (user_id) DO UPDATE SET
        notif_service = COALESCE(EXCLUDED.notif_service, user_settings.notif_service),
        notif_tax = COALESCE(EXCLUDED.notif_tax, user_settings.notif_tax),
        notif_h7 = COALESCE(EXCLUDED.notif_h7, user_settings.notif_h7),
        notif_h30 = COALESCE(EXCLUDED.notif_h30, user_settings.notif_h30),
        notif_h1 = COALESCE(EXCLUDED.notif_h1, user_settings.notif_h1),
        sound_enabled = COALESCE(EXCLUDED.sound_enabled, user_settings.sound_enabled),
        updated_at = CURRENT_TIMESTAMP
      RETURNING *;
    `, [
      targetId,
      notifService !== undefined ? notifService : true,
      notifTax !== undefined ? notifTax : true,
      notifH7 !== undefined ? notifH7 : true,
      notifH30 !== undefined ? notifH30 : true,
      notifH1 !== undefined ? notifH1 : true,
      soundEnabled !== undefined ? soundEnabled : true,
    ]);

    res.json({ success: true, message: 'Pengaturan berhasil disimpan!', data: result.rows[0] });
  } catch (err) {
    console.error('Update settings error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
