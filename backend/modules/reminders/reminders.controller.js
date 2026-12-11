const remindersService = require('./reminders.service');

async function getAll(req, res) {
  try {
    const rows = await remindersService.listReminders({
      userId: req.user.id,
      vehicleId: req.query.vehicleId,
    });
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error('Fetch reminders error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function create(req, res) {
  try {
    const row = await remindersService.upsertReminder(req.user.id, req.body);
    res.status(201).json({ success: true, message: 'Pengingat berhasil disimpan!', data: row });
  } catch (err) {
    console.error('Add reminder error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function toggle(req, res) {
  try {
    const row = await remindersService.toggleReminder(req.params.id, req.user.id, req.body.isEnabled);
    if (!row) {
      return res.status(404).json({ success: false, message: 'Pengingat tidak ditemukan' });
    }
    res.json({ success: true, data: row });
  } catch (err) {
    console.error('Toggle reminder error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function remove(req, res) {
  try {
    await remindersService.removeReminder(req.params.id, req.user.id);
    res.json({ success: true, message: 'Pengingat berhasil dihapus!' });
  } catch (err) {
    console.error('Delete reminder error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

module.exports = { getAll, create, toggle, remove };
