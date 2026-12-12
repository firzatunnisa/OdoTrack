const bcrypt = require('bcryptjs');
const db = require('../../db');
const { signToken } = require('../../utils/jwt.util');

async function register({ userId, name, email, phone, password }) {
  const id = userId && userId.trim() ? userId.trim() : 'u_' + Date.now();
  const normalizedEmail = email.trim().toLowerCase();
  const hashedPassword = password && password.trim() ? await bcrypt.hash(password.trim(), 10) : '';

  // Email yang sudah terdaftar tidak boleh didaftarkan ulang, agar password
  // pemilik akun tidak bisa ditimpa oleh orang lain lewat endpoint register.
  const existing = await db.query('SELECT 1 FROM users WHERE email = $1 LIMIT 1;', [normalizedEmail]);
  if (existing.rows.length > 0) {
    const err = new Error('Email sudah terdaftar. Silakan masuk menggunakan akun tersebut.');
    err.statusCode = 409;
    throw err;
  }

  const query = `
    INSERT INTO users (id, name, email, phone, role, password)
    VALUES ($1, $2, $3, $4, $5, $6)
    RETURNING id, name, email, phone, role, photo_path, created_at;
  `;
  const values = [id, name.trim(), normalizedEmail, phone?.trim() || '', 'Pemilik Kendaraan Pribadi', hashedPassword];
  const result = await db.query(query, values);
  const user = result.rows[0];

  await db.query(
    `INSERT INTO user_settings (user_id) VALUES ($1) ON CONFLICT (user_id) DO NOTHING;`,
    [user.id]
  );

  const token = signToken(user);
  return { user, token };
}

async function login({ identifier, password }) {
  const trimmed = identifier.trim().toLowerCase();
  const result = await db.query(
    `SELECT id, name, email, phone, role, photo_path, password, created_at
     FROM users
     WHERE email = $1 OR phone = $2
     LIMIT 1;`,
    [trimmed, trimmed]
  );

  if (result.rows.length === 0) {
    const err = new Error('Akun tidak ditemukan. Silakan daftar terlebih dahulu.');
    err.statusCode = 404;
    throw err;
  }

  const user = result.rows[0];
  if (user.password && user.password.length > 0) {
    const isBcrypt = user.password.startsWith('$2a$') || user.password.startsWith('$2b$');
    const isMatch = isBcrypt
      ? await bcrypt.compare(password || '', user.password)
      : password === user.password;
    if (!isMatch) {
      const err = new Error('Password salah!');
      err.statusCode = 401;
      throw err;
    }
    // Upgrade legacy plain-text password to bcrypt hash transparently
    if (!isBcrypt && password) {
      const upgraded = await bcrypt.hash(password, 10);
      await db.query('UPDATE users SET password = $1 WHERE id = $2;', [upgraded, user.id]);
    }
  }

  const { password: _, ...safeUser } = user;
  const token = signToken(safeUser);
  return { user: safeUser, token };
}

async function resetPassword({ email, newPassword }) {
  const hashed = await bcrypt.hash(newPassword.trim(), 10);
  const result = await db.query(
    `UPDATE users SET password = $1, updated_at = CURRENT_TIMESTAMP
     WHERE email = $2
     RETURNING id, email;`,
    [hashed, email.trim().toLowerCase()]
  );
  if (result.rows.length === 0) {
    const err = new Error('Email tidak ditemukan.');
    err.statusCode = 404;
    throw err;
  }
  return result.rows[0];
}

async function getMe(userId) {
  const result = await db.query(
    'SELECT id, name, email, phone, role, created_at FROM users WHERE id = $1;',
    [userId]
  );
  if (result.rows.length === 0) {
    const err = new Error('Pengguna tidak ditemukan');
    err.statusCode = 404;
    throw err;
  }
  return result.rows[0];
}

module.exports = { register, login, resetPassword, getMe };
