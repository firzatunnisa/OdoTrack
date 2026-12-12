const db = require('../../db');
const { saveBase64Image } = require('../../utils/imageStorage');

async function getProfile(userId) {
  const userRes = await db.query(
    'SELECT id, name, email, phone, role, photo_path FROM users WHERE id = $1;',
    [userId]
  );
  if (userRes.rows.length === 0) {
    const err = new Error('User tidak ditemukan');
    err.statusCode = 404;
    throw err;
  }
  const settingsRes = await db.query(
    'SELECT * FROM user_settings WHERE user_id = $1;',
    [userId]
  );
  return {
    profile: userRes.rows[0],
    settings: settingsRes.rows[0] || {},
  };
}

async function updateProfile(userId, { name, role }) {
  const result = await db.query(
    `UPDATE users SET
       name = COALESCE($1, name),
       role = COALESCE($2, role),
       updated_at = CURRENT_TIMESTAMP
     WHERE id = $3
     RETURNING id, name, email, phone, role;`,
    [name ? name.trim() : null, role ? role.trim() : null, userId]
  );
  if (result.rows.length === 0) {
    const err = new Error('User tidak ditemukan');
    err.statusCode = 404;
    throw err;
  }
  return result.rows[0];
}

async function updateSettings(userId, { notifService, notifTax, notifH7, notifH30, notifH1, soundEnabled }) {
  const result = await db.query(
    `INSERT INTO user_settings (user_id, notif_service, notif_tax, notif_h7, notif_h30, notif_h1, sound_enabled)
     VALUES ($1, $2, $3, $4, $5, $6, $7)
     ON CONFLICT (user_id) DO UPDATE SET
       notif_service = COALESCE(EXCLUDED.notif_service, user_settings.notif_service),
       notif_tax = COALESCE(EXCLUDED.notif_tax, user_settings.notif_tax),
       notif_h7 = COALESCE(EXCLUDED.notif_h7, user_settings.notif_h7),
       notif_h30 = COALESCE(EXCLUDED.notif_h30, user_settings.notif_h30),
       notif_h1 = COALESCE(EXCLUDED.notif_h1, user_settings.notif_h1),
       sound_enabled = COALESCE(EXCLUDED.sound_enabled, user_settings.sound_enabled),
       updated_at = CURRENT_TIMESTAMP
     RETURNING *;`,
    [
      userId,
      notifService !== undefined ? notifService : true,
      notifTax !== undefined ? notifTax : true,
      notifH7 !== undefined ? notifH7 : true,
      notifH30 !== undefined ? notifH30 : true,
      notifH1 !== undefined ? notifH1 : true,
      soundEnabled !== undefined ? soundEnabled : true,
    ]
  );
  return result.rows[0];
}

async function updateProfilePhoto(userId, photoData) {
  const storedPath = photoData ? saveBase64Image(photoData, 'avatar') : null;
  const result = await db.query(
    `UPDATE users SET photo_path = $1, updated_at = CURRENT_TIMESTAMP
     WHERE id = $2
     RETURNING id, name, email, phone, role, photo_path;`,
    [storedPath, userId]
  );
  if (result.rows.length === 0) {
    const err = new Error('User tidak ditemukan');
    err.statusCode = 404;
    throw err;
  }
  return result.rows[0];
}

module.exports = { getProfile, updateProfile, updateProfilePhoto, updateSettings };
