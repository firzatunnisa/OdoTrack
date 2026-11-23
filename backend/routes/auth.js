const express = require('express');
const router = express.Router();
const db = require('../db');

// POST /api/auth/register
router.post('/register', async (req, res) => {
  try {
    const { name, email, phone, password } = req.body;
    if (!name || !email) {
      return res.status(400).json({ success: false, message: 'Nama dan email wajib diisi!' });
    }

    const userId = 'u_' + Date.now();
    const query = `
      INSERT INTO users (id, name, email, phone, role, password)
      VALUES ($1, $2, $3, $4, $5, $6)
      ON CONFLICT (email) DO UPDATE SET
        name = EXCLUDED.name,
        phone = EXCLUDED.phone,
        updated_at = CURRENT_TIMESTAMP
      RETURNING id, name, email, phone, role, created_at;
    `;
    const values = [userId, name.trim(), email.trim().toLowerCase(), phone?.trim() || '', 'Pemilik Kendaraan Pribadi', password || ''];
    const result = await db.query(query, values);
    const user = result.rows[0];

    // Inisialisasi default settings
    await db.query(`
      INSERT INTO user_settings (user_id)
      VALUES ($1)
      ON CONFLICT (user_id) DO NOTHING;
    `, [user.id]);

    res.status(201).json({
      success: true,
      message: 'Registrasi berhasil!',
      data: user,
    });
  } catch (err) {
    console.error('Register error:', err);
    res.status(500).json({ success: false, message: 'Terjadi kesalahan server: ' + err.message });
  }
});

// POST /api/auth/login
router.post('/login', async (req, res) => {
  try {
    const { identifier, password } = req.body;
    if (!identifier) {
      return res.status(400).json({ success: false, message: 'Email atau nomor telepon wajib diisi!' });
    }

    const trimmed = identifier.trim().toLowerCase();
    const query = `
      SELECT id, name, email, phone, role, created_at
      FROM users
      WHERE email = $1 OR phone = $2
      LIMIT 1;
    `;
    const result = await db.query(query, [trimmed, trimmed]);

    if (result.rows.length === 0) {
      // Jika belum terdaftar, buat akun dinamis untuk mempermudah login
      const userId = 'u_' + Date.now();
      let derivedName = 'Pengguna';
      if (trimmed.includes('@')) {
        const prefix = trimmed.split('@')[0];
        derivedName = prefix.charAt(0).toUpperCase() + prefix.slice(1);
      }

      const insertQuery = `
        INSERT INTO users (id, name, email, phone, role)
        VALUES ($1, $2, $3, $4, $5)
        RETURNING id, name, email, phone, role, created_at;
      `;
      const insertResult = await db.query(insertQuery, [
        userId,
        derivedName,
        trimmed.includes('@') ? trimmed : `${trimmed}@odotrack.id`,
        trimmed.includes('@') ? '' : trimmed,
        'Pemilik Kendaraan Pribadi',
      ]);

      const newUser = insertResult.rows[0];
      await db.query('INSERT INTO user_settings (user_id) VALUES ($1) ON CONFLICT DO NOTHING;', [newUser.id]);

      return res.json({
        success: true,
        message: 'Login berhasil (akun baru dibuat otomatis)!',
        data: newUser,
      });
    }

    res.json({
      success: true,
      message: 'Login berhasil!',
      data: result.rows[0],
    });
  } catch (err) {
    console.error('Login error:', err);
    res.status(500).json({ success: false, message: 'Terjadi kesalahan server: ' + err.message });
  }
});

// GET /api/auth/me
router.get('/me', async (req, res) => {
  try {
    const userId = req.query.userId || 'u_default';
    const result = await db.query('SELECT id, name, email, phone, role, created_at FROM users WHERE id = $1', [userId]);
    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Pengguna tidak ditemukan' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
