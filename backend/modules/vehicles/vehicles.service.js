const db = require('../../db');
const { saveBase64Image } = require('../../utils/imageStorage');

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

async function listVehicles(userId) {
  const result = await db.query(
    `SELECT id, user_id, name, type, year, plate, odometer, is_active, status_message,
            TO_CHAR(last_service_date, 'YYYY-MM-DD') AS last_service_date,
            image_path, created_at, updated_at
     FROM vehicles
     WHERE user_id = $1
     ORDER BY created_at ASC;`,
    [userId]
  );
  return result.rows;
}

async function upsertVehicle(ownerId, data) {
  const { id, name, type, year, plate, odometer, isActive, statusMessage, imagePath } = data;
  const vehicleId = id || 'v_' + Date.now();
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
    WHERE vehicles.user_id = EXCLUDED.user_id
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
  return result.rows[0];
}

async function updateVehicle(id, ownerId, data) {
  const { name, type, year, plate, odometer, isActive, statusMessage, imagePath } = data;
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
    WHERE id = $9 AND user_id = $10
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
    ownerId,
  ];
  const result = await db.query(query, values);
  return result.rows[0] || null;
}

async function removeVehicle(id, ownerId) {
  await db.query('DELETE FROM vehicles WHERE id = $1 AND user_id = $2;', [id, ownerId]);
}

module.exports = {
  validateVehiclePayload,
  listVehicles,
  upsertVehicle,
  updateVehicle,
  removeVehicle,
};
