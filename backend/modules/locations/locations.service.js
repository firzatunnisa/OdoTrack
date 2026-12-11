const db = require('../../db');

/**
 * Menghitung jarak Haversine (km) antara dua koordinat GPS di sisi PostgreSQL/JS.
 */
function haversineKm(lat1, lon1, lat2, lon2) {
  const toRad = (v) => (v * Math.PI) / 180;
  const R = 6371;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) * Math.sin(dLon / 2);
  return Number((R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))).toFixed(2));
}

async function listLocations({ lat, lng, category }) {
  const params = [];
  let query = 'SELECT id, name, category, address, open_hours, phone, rating, latitude, longitude FROM locations';
  if (category && category !== 'all') {
    params.push(category);
    query += ' WHERE category = $1';
  }
  const result = await db.query(query, params);
  const userLat = lat !== undefined ? parseFloat(lat) : -0.9244;
  const userLng = lng !== undefined ? parseFloat(lng) : 100.3605;

  const enriched = result.rows.map((row) => ({
    id: row.id,
    name: row.name,
    category: row.category,
    address: row.address,
    openHours: row.open_hours,
    phone: row.phone,
    rating: parseFloat(row.rating),
    latitude: parseFloat(row.latitude),
    longitude: parseFloat(row.longitude),
    distanceKm: haversineKm(userLat, userLng, parseFloat(row.latitude), parseFloat(row.longitude)),
  }));

  enriched.sort((a, b) => a.distanceKm - b.distanceKm);
  return enriched;
}

module.exports = { listLocations };
