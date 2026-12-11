const express = require('express');
const router = express.Router();
const db = require('../db');

// GET /api/reminders - Ambil pengingat
router.get('/', async (req, res) => {
  try {
    const { vehicleId, userId } = req.query;
    let query = `
      SELECT r.id, r.vehicle_id, r.title, r.category, r.target_km, r.current_km,
             TO_CHAR(r.due_date, 'YYYY-MM-DD') AS due_date,
             r.status, r.description, r.is_enabled, r.created_at
      FROM reminders r
      LEFT JOIN vehicles v ON r.vehicle_id = v.id
    `;
    const conditions = [];
    const params = [];
    if (vehicleId) {
      params.push(vehicleId);
      conditions.push(`r.vehicle_id = $${params.length}`);
    }
    if (userId) {
      params.push(userId);
      conditions.push(`v.user_id = $${params.length}`);
    }
    if (conditions.length > 0) {
      query += ' WHERE ' + conditions.join(' AND ');
    }
    query += ' ORDER BY r.created_at ASC;';

    const result = await db.query(query, params);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('Fetch reminders error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/reminders - Tambah atau perbarui pengingat
router.post('/', async (req, res) => {
  try {
    const { id, vehicleId, title, category, targetKm, currentKm, dueDate, status, description, isEnabled } = req.body;
    if (!title || !title.trim() || !category) {
      return res.status(400).json({ success: false, message: 'Judul dan kategori wajib diisi!' });
    }
    const cleanCategory = category.trim();
    if (cleanCategory !== 'service' && cleanCategory !== 'tax') {
      return res.status(400).json({ success: false, message: 'Kategori harus "service" atau "tax"!' });
    }

    const vId = vehicleId || '1';
    const parsedTargetKm = targetKm !== undefined && targetKm !== null ? parseInt(targetKm, 10) : null;
    if (cleanCategory === 'service') {
      if (parsedTargetKm === null || Number.isNaN(parsedTargetKm) || parsedTargetKm <= 0) {
        return res.status(400).json({ success: false, message: 'Target kilometer harus berupa angka positif!' });
      }
      const vRes = await db.query('SELECT odometer FROM vehicles WHERE id = $1 LIMIT 1;', [vId]);
      if (vRes.rows.length > 0 && parsedTargetKm <= vRes.rows[0].odometer) {
        return res.status(400).json({
          success: false,
          message: `Target kilometer (${parsedTargetKm} km) harus lebih besar dari odometer saat ini (${vRes.rows[0].odometer} km)!`,
        });
      }
    }

    if (cleanCategory === 'tax' && !dueDate) {
      return res.status(400).json({ success: false, message: 'Tanggal jatuh tempo wajib diisi untuk pengingat pajak!' });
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
    res.status(201).json({ success: true, message: 'Pengingat berhasil disimpan!', data: result.rows[0] });
  } catch (err) {
    console.error('Add reminder error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// PATCH /api/reminders/:id/toggle - Toggle status aktif
router.patch('/:id/toggle', async (req, res) => {
  try {
    const { id } = req.params;
    const { isEnabled } = req.body;
    const result = await db.query(`
      UPDATE reminders
      SET is_enabled = $1
      WHERE id = $2
      RETURNING *;
    `, [isEnabled, id]);

    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Pengingat tidak ditemukan' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('Toggle reminder error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// DELETE /api/reminders/:id - Hapus pengingat
router.delete('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    await db.query('DELETE FROM reminders WHERE id = $1', [id]);
    res.json({ success: true, message: 'Pengingat berhasil dihapus!' });
  } catch (err) {
    console.error('Delete reminder error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
