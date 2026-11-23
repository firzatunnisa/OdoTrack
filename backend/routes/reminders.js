const express = require('express');
const router = express.Router();
const db = require('../db');

// GET /api/reminders - Ambil pengingat
router.get('/', async (req, res) => {
  try {
    const { vehicleId } = req.query;
    let query = `
      SELECT id, vehicle_id, title, category, target_km, current_km,
             TO_CHAR(due_date, 'YYYY-MM-DD') AS due_date,
             status, description, is_enabled, created_at
      FROM reminders
    `;
    const params = [];
    if (vehicleId) {
      query += ' WHERE vehicle_id = $1 ';
      params.push(vehicleId);
    }
    query += ' ORDER BY created_at ASC;';

    const result = await db.query(query, params);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('Fetch reminders error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/reminders - Tambah pengingat baru
router.post('/', async (req, res) => {
  try {
    const { id, vehicleId, title, category, targetKm, currentKm, dueDate, status, description, isEnabled } = req.body;
    if (!title || !category) {
      return res.status(400).json({ success: false, message: 'Judul dan kategori wajib diisi!' });
    }

    const reminderId = id || 'r_' + Date.now();
    const query = `
      INSERT INTO reminders (id, vehicle_id, title, category, target_km, current_km, due_date, status, description, is_enabled)
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
      RETURNING id, vehicle_id, title, category, target_km, current_km, TO_CHAR(due_date, 'YYYY-MM-DD') AS due_date, status, description, is_enabled;
    `;
    const values = [
      reminderId,
      vehicleId || '1',
      title.trim(),
      category.trim(),
      targetKm ? parseInt(targetKm, 10) : null,
      currentKm ? parseInt(currentKm, 10) : null,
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
