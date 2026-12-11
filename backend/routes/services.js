const express = require('express');
const router = express.Router();
const db = require('../db');
const { saveBase64Image } = require('../utils/imageStorage');

function isFutureDate(dateObj) {
  const today = new Date();
  today.setHours(23, 59, 59, 999);
  return dateObj.getTime() > today.getTime();
}

// GET /api/services - Ambil semua riwayat servis
router.get('/', async (req, res) => {
  try {
    const { vehicleId, userId } = req.query;
    let query = `
      SELECT s.id, s.vehicle_id, s.jenis_servis,
             TO_CHAR(s.tanggal, 'YYYY-MM-DD') AS tanggal,
             s.kilometer, s.biaya, s.catatan, s.nota_image_path, s.created_at
      FROM services s
      LEFT JOIN vehicles v ON s.vehicle_id = v.id
    `;
    const conditions = [];
    const params = [];
    if (vehicleId) {
      params.push(vehicleId);
      conditions.push(`s.vehicle_id = $${params.length}`);
    }
    if (userId) {
      params.push(userId);
      conditions.push(`v.user_id = $${params.length}`);
    }
    if (conditions.length > 0) {
      query += ' WHERE ' + conditions.join(' AND ');
    }
    query += ' ORDER BY s.tanggal DESC, s.kilometer DESC;';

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
    if (!jenisServis || !jenisServis.trim() || kilometer === undefined || biaya === undefined) {
      return res.status(400).json({ success: false, message: 'Jenis servis, kilometer, dan biaya wajib diisi!' });
    }

    const serviceId = id || 's_' + Date.now();
    const vId = vehicleId || '1';
    const parsedKm = parseInt(kilometer, 10);
    const parsedBiaya = parseInt(biaya, 10);
    const parsedDate = tanggal ? new Date(tanggal) : new Date();

    if (Number.isNaN(parsedKm) || parsedKm < 0) {
      return res.status(400).json({ success: false, message: 'Kilometer servis tidak valid!' });
    }
    if (Number.isNaN(parsedBiaya) || parsedBiaya <= 0) {
      return res.status(400).json({ success: false, message: 'Biaya servis harus lebih dari Rp 0!' });
    }
    if (Number.isNaN(parsedDate.getTime()) || isFutureDate(parsedDate)) {
      return res.status(400).json({ success: false, message: 'Tanggal riwayat servis tidak boleh di masa depan!' });
    }

    // Validasi odometer kendaraan saat ini
    const vRes = await db.query('SELECT odometer FROM vehicles WHERE id = $1 LIMIT 1;', [vId]);
    if (vRes.rows.length > 0 && parsedKm < vRes.rows[0].odometer) {
      return res.status(400).json({
        success: false,
        message: `Kilometer (${parsedKm} km) tidak boleh lebih kecil dari odometer kendaraan saat ini (${vRes.rows[0].odometer} km)!`,
      });
    }

    const storedNotaPath = saveBase64Image(notaImagePath, 'nota');

    const insertQuery = `
      INSERT INTO services (id, vehicle_id, jenis_servis, tanggal, kilometer, biaya, catatan, nota_image_path)
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
      ON CONFLICT (id) DO UPDATE SET
        jenis_servis = EXCLUDED.jenis_servis,
        tanggal = EXCLUDED.tanggal,
        kilometer = EXCLUDED.kilometer,
        biaya = EXCLUDED.biaya,
        catatan = EXCLUDED.catatan,
        nota_image_path = COALESCE(EXCLUDED.nota_image_path, services.nota_image_path)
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
      storedNotaPath,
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

    if (kilometer !== undefined && (Number.isNaN(parseInt(kilometer, 10)) || parseInt(kilometer, 10) < 0)) {
      return res.status(400).json({ success: false, message: 'Kilometer servis tidak valid!' });
    }
    if (biaya !== undefined && (Number.isNaN(parseInt(biaya, 10)) || parseInt(biaya, 10) <= 0)) {
      return res.status(400).json({ success: false, message: 'Biaya servis harus lebih dari Rp 0!' });
    }
    const parsedDate = tanggal ? new Date(tanggal) : null;
    if (parsedDate && (Number.isNaN(parsedDate.getTime()) || isFutureDate(parsedDate))) {
      return res.status(400).json({ success: false, message: 'Tanggal riwayat servis tidak boleh di masa depan!' });
    }
    const storedNotaPath = notaImagePath !== undefined ? saveBase64Image(notaImagePath, 'nota') : null;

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
      parsedDate,
      kilometer !== undefined ? parseInt(kilometer, 10) : null,
      biaya !== undefined ? parseInt(biaya, 10) : null,
      catatan !== undefined ? catatan.trim() : null,
      storedNotaPath,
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
