const locationsService = require('./locations.service');

async function getAll(req, res) {
  try {
    const { lat, lng, category } = req.query;
    const rows = await locationsService.listLocations({ lat, lng, category });
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error('Fetch locations error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
}

module.exports = { getAll };
