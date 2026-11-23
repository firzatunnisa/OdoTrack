const express = require('express');
const router = express.Router();
const db = require('../db');

// GET /api/services - Ambil semua riwayat servis
router.get('/', async (req, res) => {
  try {
    const { vehicleId } = req.query;
    let query = `
      SELECT id, vehicle_id, jenis_servis,
             TO_CHAR(tanggal, 'YYYY-MM-DD') AS tanggal,
             kilometer, biaya, catatan, nota_image_path, created_at
      FROM services
    `;
    const params = [];
    if (vehicleId) {
      query += ' WHERE vehicle_id = $1 ';
      params.push(vehicleId);
    }
    query += ' ORDER BY tanggal DESC, kilometer DESC;';

    const result = await db.query(query, params);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('Fetch services error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/services - Tambah riwayat servis baru
router.post('/', async (req, res) => {
  try {
    const { id, vehicleId, jenisServis, tanggal, kilometer, biaya, catatan, notaImagePath } = req.body;
    if (!jenisServis || kilometer === undefined || biaya === undefined) {
      return res.status(400).json({ success: false, message: 'Jenis servis, kilometer, dan biaya wajib diisi!' });
    }

    const serviceId = id || 's_' + Date.now();
    const vId = vehicleId || '1';
    const parsedKm = parseInt(kilometer, 10);
    const parsedBiaya = parseInt(biaya, 10);
    const parsedDate = tanggal ? new Date(tanggal) : new Date();

    const insertQuery = `
      INSERT INTO services (id, vehicle_id, jenis_servis, tanggal, kilometer, biaya, catatan, nota_image_path)
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
      RETURNING id, vehicle_id, jenis_servis, TO_CHAR(tanggal, 'YYYY-MM-DD') AS tanggal, kilometer, biaya, catatan, nota_image_path;
    `;
    const result = await db.query(insertQuery, [
      serviceId,
      vId,
      jenisServis.trim(),
      parsedDate,
      parsedKm,
      parsedBiaya,
      catatan?.trim() || '',
      notaImagePath || null,
    ]);

    // Sinkronisasi otomatis ke kendaraan: update odometer jika KM lebih tinggi, dan catat last_service_date
    await db.query(`
      UPDATE vehicles SET
        odometer = GREATEST(odometer, $1),
        last_service_date = $2,
        updated_at = CURRENT_TIMESTAMP
      WHERE id = $3;
    `, [parsedKm, parsedDate, vId]);

    res.status(201).json({
      success: true,
      message: 'Riwayat servis berhasil dicatat!',
      data: result.rows[0],
    });
  } catch (err) {
    console.error('Add service error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// PUT /api/services/:id - Update riwayat servis
router.put('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { jenisServis, tanggal, kilometer, biaya, catatan, notaImagePath } = req.body;

    const query = `
      UPDATE services SET
        jenis_servis = COALESCE($1, jenis_servis),
        tanggal = COALESCE($2, tanggal),
        kilometer = COALESCE($3, kilometer),
        biaya = COALESCE($4, biaya),
        catatan = COALESCE($5, catatan),
        nota_image_path = COALESCE($6, nota_image_path)
      WHERE id = $7
      RETURNING id, vehicle_id, jenis_servis, TO_CHAR(tanggal, 'YYYY-MM-DD') AS tanggal, kilometer, biaya, catatan, nota_image_path;
    `;
    const values = [
      jenisServis ? jenisServis.trim() : null,
      tanggal ? new Date(tanggal) : null,
      kilometer !== undefined ? parseInt(kilometer, 10) : null,
      biaya !== undefined ? parseInt(biaya, 10) : null,
      catatan !== undefined ? catatan.trim() : null,
      notaImagePath,
      id,
    ];
    const result = await db.query(query, values);
    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Riwayat servis tidak ditemukan' });
    }
    res.json({ success: true, message: 'Riwayat servis berhasil diperbarui!', data: result.rows[0] });
  } catch (err) {
    console.error('Update service error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// DELETE /api/services/:id - Hapus riwayat servis
router.delete('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    await db.query('DELETE FROM services WHERE id = $1', [id]);
    res.json({ success: true, message: 'Riwayat servis berhasil dihapus!' });
  } catch (err) {
    console.error('Delete service error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
