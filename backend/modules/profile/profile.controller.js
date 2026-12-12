const profileService = require('./profile.service');

async function get(req, res) {
  try {
    const data = await profileService.getProfile(req.user.id);
    res.json({ success: true, data });
  } catch (err) {
    console.error('Fetch profile error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function update(req, res) {
  try {
    const data = await profileService.updateProfile(req.user.id, req.body);
    res.json({ success: true, message: 'Profil berhasil diperbarui!', data });
  } catch (err) {
    console.error('Update profile error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function updateSettings(req, res) {
  try {
    const data = await profileService.updateSettings(req.user.id, req.body);
    res.json({ success: true, message: 'Pengaturan berhasil disimpan!', data });
  } catch (err) {
    console.error('Update settings error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function updatePhoto(req, res) {
  try {
    const data = await profileService.updateProfilePhoto(req.user.id, req.body?.photo || null);
    res.json({ success: true, message: 'Foto profil berhasil diperbarui!', data });
  } catch (err) {
    console.error('Update profile photo error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

module.exports = { get, update, updatePhoto, updateSettings };
