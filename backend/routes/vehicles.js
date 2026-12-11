const express = require('express');
const router = express.Router();
const db = require('../db');
const { saveBase64Image } = require('../utils/imageStorage');

const PLATE_REGEX = /^[A-Z]{1,2}\s\d{1,4}(\s[A-Z]{1,3})?$/;

function validateVehiclePayload({ name, year, plate, odometer }, isUpdate = false) {
  const maxYear = new Date().getFullYear() + 1;
  if (!isUpdate && (!name || !plate)) {
    return 'Nama dan plat nomor wajib diisi!';
  }
  if (plate !== undefined && plate !== null) {
    const normalizedPlate = String(plate).trim().toUpperCase();
    if (!PLATE_REGEX.test(normalizedPlate)) {
      return 'Format plat nomor tidak valid (contoh: B 1234 ABC atau BA 1234)!';
    }
  }
  if (year !== undefined && year !== null) {
    const parsedYear = parseInt(year, 10);
    if (Number.isNaN(parsedYear) || parsedYear < 1980 || parsedYear > maxYear) {
      return `Tahun pembuatan harus antara 1980 - ${maxYear}!`;
    }
  }
  if (odometer !== undefined && odometer !== null) {
    const parsedOdo = parseInt(odometer, 10);
    if (Number.isNaN(parsedOdo) || parsedOdo < 0) {
      return 'Odometer tidak boleh negatif!';
    }
  }
  return null;
}

// GET /api/vehicles - Dapatkan semua kendaraan
router.get('/', async (req, res) => {
  try {
    const userId = req.query.userId || 'u_default';
    const query = `
      SELECT id, user_id, name, type, year, plate, odometer, is_active, status_message,
             TO_CHAR(last_service_date, 'YYYY-MM-DD') AS last_service_date,
             image_path, created_at, updated_at
      FROM vehicles
      WHERE user_id = $1
      ORDER BY created_at ASC;
    `;
    const result = await db.query(query, [userId]);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('Fetch vehicles error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/vehicles - Tambah kendaraan baru
router.post('/', async (req, res) => {
  try {
    const { id, userId, name, type, year, plate, odometer, isActive, statusMessage, imagePath } = req.body;
    const validationError = validateVehiclePayload({ name, year, plate, odometer }, false);
    if (validationError) {
      return res.status(400).json({ success: false, message: validationError });
    }

    const vehicleId = id || 'v_' + Date.now();
    const ownerId = userId || 'u_default';
    const storedImagePath = saveBase64Image(imagePath, 'vehicle');
    const query = `
      INSERT INTO vehicles (id, user_id, name, type, year, plate, odometer, is_active, status_message, image_path)
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
      ON CONFLICT (id) DO UPDATE SET
        name = EXCLUDED.name,
        type = EXCLUDED.type,
        year = EXCLUDED.year,
        plate = EXCLUDED.plate,
        odometer = EXCLUDED.odometer,
        is_active = EXCLUDED.is_active,
        status_message = EXCLUDED.status_message,
        image_path = COALESCE(EXCLUDED.image_path, vehicles.image_path),
        updated_at = CURRENT_TIMESTAMP
      RETURNING *;
    `;
    const values = [
      vehicleId,
      ownerId,
      name.trim(),
      type?.trim() || 'Matic',
      parseInt(year || '2021', 10),
      plate.trim().toUpperCase(),
      parseInt(odometer || '0', 10),
      isActive !== false,
      statusMessage || 'Aktif',
      storedImagePath,
    ];
    const result = await db.query(query, values);
    res.status(201).json({ success: true, message: 'Kendaraan berhasil disimpan!', data: result.rows[0] });
  } catch (err) {
    console.error('Add vehicle error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// PUT /api/vehicles/:id - Update data kendaraan
router.put('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { name, type, year, plate, odometer, isActive, statusMessage, imagePath } = req.body;
    const validationError = validateVehiclePayload({ name, year, plate, odometer }, true);
    if (validationError) {
      return res.status(400).json({ success: false, message: validationError });
    }

    const storedImagePath = imagePath !== undefined ? saveBase64Image(imagePath, 'vehicle') : null;

    const query = `
      UPDATE vehicles SET
        name = COALESCE($1, name),
        type = COALESCE($2, type),
        year = COALESCE($3, year),
        plate = COALESCE($4, plate),
        odometer = COALESCE($5, odometer),
        is_active = COALESCE($6, is_active),
        status_message = COALESCE($7, status_message),
        image_path = COALESCE($8, image_path),
        updated_at = CURRENT_TIMESTAMP
      WHERE id = $9
      RETURNING *;
    `;
    const values = [
      name ? name.trim() : null,
      type ? type.trim() : null,
      year ? parseInt(year, 10) : null,
      plate ? plate.trim().toUpperCase() : null,
      odometer !== undefined ? parseInt(odometer, 10) : null,
      isActive,
      statusMessage,
      storedImagePath,
      id,
    ];
    const result = await db.query(query, values);
    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Kendaraan tidak ditemukan' });
    }
    res.json({ success: true, message: 'Kendaraan berhasil diupdate!', data: result.rows[0] });
  } catch (err) {
    console.error('Update vehicle error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

// DELETE /api/vehicles/:id - Hapus kendaraan
router.delete('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    await db.query('DELETE FROM vehicles WHERE id = $1', [id]);
    res.json({ success: true, message: 'Kendaraan berhasil dihapus!' });
  } catch (err) {
    console.error('Delete vehicle error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
