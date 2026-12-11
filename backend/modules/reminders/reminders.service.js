const db = require('../../db');

async function listReminders({ userId, vehicleId }) {
  let query = `
    SELECT r.id, r.vehicle_id, r.title, r.category, r.target_km, r.current_km,
           TO_CHAR(r.due_date, 'YYYY-MM-DD') AS due_date,
           r.status, r.description, r.is_enabled, r.created_at
    FROM reminders r
    JOIN vehicles v ON r.vehicle_id = v.id
    WHERE v.user_id = $1
  `;
  const params = [userId];
  if (vehicleId) {
    params.push(vehicleId);
    query += ` AND r.vehicle_id = $${params.length}`;
  }
  query += ' ORDER BY r.created_at ASC;';
  const result = await db.query(query, params);
  return result.rows;
}

async function upsertReminder(userId, data) {
  const { id, vehicleId, title, category, targetKm, currentKm, dueDate, status, description, isEnabled } = data;
  if (!title || !title.trim() || !category) {
    const err = new Error('Judul dan kategori wajib diisi!');
    err.statusCode = 400;
    throw err;
  }
  const cleanCategory = category.trim();
  if (cleanCategory !== 'service' && cleanCategory !== 'tax') {
    const err = new Error('Kategori harus "service" atau "tax"!');
    err.statusCode = 400;
    throw err;
  }

  const vId = vehicleId || '1';
  const vRes = await db.query(
    'SELECT odometer FROM vehicles WHERE id = $1 AND user_id = $2 LIMIT 1;',
    [vId, userId]
  );
  if (vRes.rows.length === 0) {
    const err = new Error('Kendaraan tidak ditemukan atau bukan milik akun ini.');
    err.statusCode = 404;
    throw err;
  }

  const parsedTargetKm = targetKm !== undefined && targetKm !== null ? parseInt(targetKm, 10) : null;
  if (cleanCategory === 'service') {
    if (parsedTargetKm === null || Number.isNaN(parsedTargetKm) || parsedTargetKm <= 0) {
      const err = new Error('Target kilometer harus berupa angka positif!');
      err.statusCode = 400;
      throw err;
    }
    if (parsedTargetKm <= vRes.rows[0].odometer) {
      const err = new Error(
        `Target kilometer (${parsedTargetKm} km) harus lebih besar dari odometer saat ini (${vRes.rows[0].odometer} km)!`
      );
      err.statusCode = 400;
      throw err;
    }
  }

  if (cleanCategory === 'tax' && !dueDate) {
    const err = new Error('Tanggal jatuh tempo wajib diisi untuk pengingat pajak!');
    err.statusCode = 400;
    throw err;
  }

  const reminderId = id || 'r_' + Date.now();
  const query = `
    INSERT INTO reminders (id, vehicle_id, title, category, target_km, current_km, due_date, status, description, is_enabled)
    VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
    ON CONFLICT (id) DO UPDATE SET
      vehicle_id = EXCLUDED.vehicle_id,
      title = EXCLUDED.title,
      category = EXCLUDED.category,
      target_km = EXCLUDED.target_km,
      current_km = EXCLUDED.current_km,
      due_date = EXCLUDED.due_date,
      status = EXCLUDED.status,
      description = EXCLUDED.description,
      is_enabled = EXCLUDED.is_enabled
    RETURNING id, vehicle_id, title, category, target_km, current_km, TO_CHAR(due_date, 'YYYY-MM-DD') AS due_date, status, description, is_enabled;
  `;
  const values = [
    reminderId,
    vId,
    title.trim(),
    cleanCategory,
    parsedTargetKm,
    currentKm !== undefined && currentKm !== null ? parseInt(currentKm, 10) : null,
    dueDate ? new Date(dueDate) : null,
    status || 'safe',
    description?.trim() || '',
    isEnabled !== false,
  ];
  const result = await db.query(query, values);
  return result.rows[0];
}

async function toggleReminder(id, userId, isEnabled) {
  const result = await db.query(
    `UPDATE reminders r
     SET is_enabled = $1
     FROM vehicles v
     WHERE r.vehicle_id = v.id AND r.id = $2 AND v.user_id = $3
     RETURNING r.*;`,
    [isEnabled, id, userId]
  );
  return result.rows[0] || null;
}

async function removeReminder(id, userId) {
  await db.query(
    `DELETE FROM reminders r
     USING vehicles v
     WHERE r.vehicle_id = v.id AND r.id = $1 AND v.user_id = $2;`,
    [id, userId]
  );
}

module.exports = { listReminders, upsertReminder, toggleReminder, removeReminder };
