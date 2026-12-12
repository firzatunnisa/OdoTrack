const servicesService = require('./services.service');

async function getAll(req, res) {
  try {
    const rows = await servicesService.listServices({
      userId: req.user.id,
      vehicleId: req.query.vehicleId,
      search: req.query.search,
      limit: req.query.limit,
      offset: req.query.offset,
    });
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error('Fetch services error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function create(req, res) {
  try {
    const row = await servicesService.createService(req.user.id, req.body);
    res.status(201).json({ success: true, message: 'Riwayat servis berhasil dicatat!', data: row });
  } catch (err) {
    console.error('Add service error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function update(req, res) {
  try {
    const row = await servicesService.updateService(req.params.id, req.user.id, req.body);
    if (!row) {
      return res.status(404).json({ success: false, message: 'Riwayat servis tidak ditemukan' });
    }
    res.json({ success: true, message: 'Riwayat servis berhasil diperbarui!', data: row });
  } catch (err) {
    console.error('Update service error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function remove(req, res) {
  try {
    await servicesService.removeService(req.params.id, req.user.id);
    res.json({ success: true, message: 'Riwayat servis berhasil dihapus!' });
  } catch (err) {
    console.error('Delete service error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

module.exports = { getAll, create, update, remove };
