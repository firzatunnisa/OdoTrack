const vehiclesService = require('./vehicles.service');

async function getAll(req, res) {
  try {
    const userId = req.user.id;
    const rows = await vehiclesService.listVehicles(userId);
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error('Fetch vehicles error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
}

async function create(req, res) {
  try {
    const validationError = vehiclesService.validateVehiclePayload(req.body, false);
    if (validationError) {
      return res.status(400).json({ success: false, message: validationError });
    }
    const row = await vehiclesService.upsertVehicle(req.user.id, req.body);
    res.status(201).json({ success: true, message: 'Kendaraan berhasil disimpan!', data: row });
  } catch (err) {
    console.error('Add vehicle error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
}

async function update(req, res) {
  try {
    const validationError = vehiclesService.validateVehiclePayload(req.body, true);
    if (validationError) {
      return res.status(400).json({ success: false, message: validationError });
    }
    const row = await vehiclesService.updateVehicle(req.params.id, req.user.id, req.body);
    if (!row) {
      return res.status(404).json({ success: false, message: 'Kendaraan tidak ditemukan' });
    }
    res.json({ success: true, message: 'Kendaraan berhasil diupdate!', data: row });
  } catch (err) {
    console.error('Update vehicle error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
}

async function remove(req, res) {
  try {
    await vehiclesService.removeVehicle(req.params.id, req.user.id);
    res.json({ success: true, message: 'Kendaraan berhasil dihapus!' });
  } catch (err) {
    console.error('Delete vehicle error:', err);
    res.status(500).json({ success: false, message: err.message });
  }
}

module.exports = { getAll, create, update, remove };
