const db = require('../../db');
const { saveBase64Image } = require('../../utils/imageStorage');

function isFutureDate(dateObj) {
  const today = new Date();
  today.setHours(23, 59, 59, 999);
  return dateObj.getTime() > today.getTime();
}

async function listServices({ userId, vehicleId, search, limit, offset }) {
  let query = `
    SELECT s.id, s.vehicle_id, s.jenis_servis,
           TO_CHAR(s.tanggal, 'YYYY-MM-DD') AS tanggal,
           s.kilometer, s.biaya, s.catatan, s.nota_image_path, s.created_at
    FROM services s
    JOIN vehicles v ON s.vehicle_id = v.id
    WHERE v.user_id = $1
  `;
  const params = [userId];
  if (vehicleId) {
    params.push(vehicleId);
    query += ` AND s.vehicle_id = $${params.length}`;
  }
  if (search && String(search).trim()) {
    params.push(`%${String(search).trim().toLowerCase()}%`);
    query += ` AND (LOWER(s.jenis_servis) LIKE $${params.length} OR LOWER(s.catatan) LIKE $${params.length})`;
  }
  query += ' ORDER BY s.tanggal DESC, s.kilometer DESC';
  if (limit !== undefined) {
    const parsedLimit = Math.min(Math.max(parseInt(limit, 10) || 20, 1), 100);
    const parsedOffset = Math.max(parseInt(offset, 10) || 0, 0);
    params.push(parsedLimit, parsedOffset);
    query += ` LIMIT $${params.length - 1} OFFSET $${params.length}`;
  }
  query += ';';
  const result = await db.query(query, params);
  return result.rows;
}

async function createService(userId, data) {
  const { id, vehicleId, jenisServis, tanggal, kilometer, biaya, catatan, notaImagePath } = data;
  if (!jenisServis || !jenisServis.trim() || kilometer === undefined || biaya === undefined) {
    const err = new Error('Jenis servis, kilometer, dan biaya wajib diisi!');
    err.statusCode = 400;
    throw err;
  }

  const serviceId = id || 's_' + Date.now();
  const vId = vehicleId || '1';
  const parsedKm = parseInt(kilometer, 10);
  const parsedBiaya = parseInt(biaya, 10);
  const parsedDate = tanggal ? new Date(tanggal) : new Date();

  if (Number.isNaN(parsedKm) || parsedKm < 0) {
    const err = new Error('Kilometer servis tidak valid!');
    err.statusCode = 400;
    throw err;
  }
  if (Number.isNaN(parsedBiaya) || parsedBiaya <= 0) {
    const err = new Error('Biaya servis harus lebih dari Rp 0!');
    err.statusCode = 400;
    throw err;
  }
  if (Number.isNaN(parsedDate.getTime()) || isFutureDate(parsedDate)) {
    const err = new Error('Tanggal riwayat servis tidak boleh di masa depan!');
    err.statusCode = 400;
    throw err;
  }

  const vRes = await db.query(
    'SELECT odometer FROM vehicles WHERE id = $1 AND user_id = $2 LIMIT 1;',
    [vId, userId]
  );
  if (vRes.rows.length === 0) {
    const err = new Error('Kendaraan tidak ditemukan atau bukan milik akun ini.');
    err.statusCode = 404;
    throw err;
  }
  if (parsedKm < vRes.rows[0].odometer) {
    const err = new Error(
      `Kilometer (${parsedKm} km) tidak boleh lebih kecil dari odometer kendaraan saat ini (${vRes.rows[0].odometer} km)!`
    );
    err.statusCode = 400;
    throw err;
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

  await db.query(
    `UPDATE vehicles SET
       odometer = GREATEST(odometer, $1),
       last_service_date = $2,
       updated_at = CURRENT_TIMESTAMP
     WHERE id = $3 AND user_id = $4;`,
    [parsedKm, parsedDate, vId, userId]
  );

  return result.rows[0];
}

async function updateService(id, userId, data) {
  const { jenisServis, tanggal, kilometer, biaya, catatan, notaImagePath } = data;
  if (kilometer !== undefined && (Number.isNaN(parseInt(kilometer, 10)) || parseInt(kilometer, 10) < 0)) {
    const err = new Error('Kilometer servis tidak valid!');
    err.statusCode = 400;
    throw err;
  }
  if (biaya !== undefined && (Number.isNaN(parseInt(biaya, 10)) || parseInt(biaya, 10) <= 0)) {
    const err = new Error('Biaya servis harus lebih dari Rp 0!');
    err.statusCode = 400;
    throw err;
  }
  const parsedDate = tanggal ? new Date(tanggal) : null;
  if (parsedDate && (Number.isNaN(parsedDate.getTime()) || isFutureDate(parsedDate))) {
    const err = new Error('Tanggal riwayat servis tidak boleh di masa depan!');
    err.statusCode = 400;
    throw err;
  }
  const storedNotaPath = notaImagePath !== undefined ? saveBase64Image(notaImagePath, 'nota') : null;

  const query = `
    UPDATE services s SET
      jenis_servis = COALESCE($1, s.jenis_servis),
      tanggal = COALESCE($2, s.tanggal),
      kilometer = COALESCE($3, s.kilometer),
      biaya = COALESCE($4, s.biaya),
      catatan = COALESCE($5, s.catatan),
      nota_image_path = COALESCE($6, s.nota_image_path)
    FROM vehicles v
    WHERE s.vehicle_id = v.id AND s.id = $7 AND v.user_id = $8
    RETURNING s.id, s.vehicle_id, s.jenis_servis, TO_CHAR(s.tanggal, 'YYYY-MM-DD') AS tanggal, s.kilometer, s.biaya, s.catatan, s.nota_image_path;
  `;
  const values = [
    jenisServis ? jenisServis.trim() : null,
    parsedDate,
    kilometer !== undefined ? parseInt(kilometer, 10) : null,
    biaya !== undefined ? parseInt(biaya, 10) : null,
    catatan !== undefined ? catatan.trim() : null,
    storedNotaPath,
    id,
    userId,
  ];
  const result = await db.query(query, values);
  return result.rows[0] || null;
}

async function removeService(id, userId) {
  await db.query(
    `DELETE FROM services s
     USING vehicles v
     WHERE s.vehicle_id = v.id AND s.id = $1 AND v.user_id = $2;`,
    [id, userId]
  );
}

module.exports = { listServices, createService, updateService, removeService };
