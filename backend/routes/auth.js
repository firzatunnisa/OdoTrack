const express = require('express');
const router = express.Router();
const db = require('../db');

// POST /api/auth/register
router.post('/register', async (req, res) => {
  try {
    const { userId: reqUserId, name, email, phone, password } = req.body;
    if (!name || !email) {
      return res.status(400).json({ success: false, message: 'Nama dan email wajib diisi!' });
    }

    const userId = (reqUserId && reqUserId.trim()) ? reqUserId.trim() : ('u_' + Date.now());
    const query = `
      INSERT INTO users (id, name, email, phone, role, password)
      VALUES ($1, $2, $3, $4, $5, $6)
      ON CONFLICT (email) DO UPDATE SET
        name = EXCLUDED.name,
        phone = EXCLUDED.phone,
        password = COALESCE(NULLIF(EXCLUDED.password, ''), users.password),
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
      SELECT id, name, email, phone, role, password, created_at
      FROM users
      WHERE email = $1 OR phone = $2
      LIMIT 1;
    `;
    const result = await db.query(query, [trimmed, trimmed]);

    if (result.rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Akun tidak ditemukan. Silakan daftar terlebih dahulu.',
      });
    }

    const user = result.rows[0];
    if (user.password && user.password.length > 0 && password !== user.password) {
      return res.status(401).json({
        success: false,
        message: 'Password salah!',
      });
    }

    const { password: _, ...safeUser } = user;
    res.json({
      success: true,
      message: 'Login berhasil!',
      data: safeUser,
    });
  } catch (err) {
    console.error('Login error:', err);
    res.status(500).json({ success: false, message: 'Terjadi kesalahan server: ' + err.message });
  }
});

// POST /api/auth/reset-password
router.post('/reset-password', async (req, res) => {
  try {
    const { email, newPassword } = req.body;
    if (!email || !newPassword || newPassword.trim().length < 6) {
      return res.status(400).json({ success: false, message: 'Email dan password baru minimal 6 karakter wajib diisi!' });
    }
    const result = await db.query(
      'UPDATE users SET password = $1, updated_at = CURRENT_TIMESTAMP WHERE email = $2 RETURNING id, email;',
      [newPassword.trim(), email.trim().toLowerCase()]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Email tidak ditemukan.' });
    }
    res.json({ success: true, message: 'Password berhasil diperbarui!' });
  } catch (err) {
    console.error('Reset password error:', err);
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
