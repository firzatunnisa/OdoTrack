const authService = require('./auth.service');

const EMAIL_REGEX = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/;
const TRUSTED_DOMAINS = new Set([
  'gmail.com',
  'googlemail.com',
  'yahoo.com',
  'yahoo.co.id',
  'ymail.com',
  'outlook.com',
  'hotmail.com',
  'live.com',
  'icloud.com',
  'me.com',
  'proton.me',
  'protonmail.com',
]);
const TRUSTED_SUFFIXES = ['.ac.id', '.co.id', '.or.id', '.go.id', '.sch.id', '.web.id', '.edu'];

function isValidRegistrationEmail(email) {
  if (typeof email !== 'string') return false;
  const trimmed = email.trim().toLowerCase();
  if (!EMAIL_REGEX.test(trimmed) || trimmed.includes('..')) return false;
  const [local, domain] = trimmed.split('@');
  if (!local || local.length < 2 || !domain) return false;
  return (
    TRUSTED_DOMAINS.has(domain) ||
    TRUSTED_SUFFIXES.some((suffix) => domain.endsWith(suffix))
  );
}

async function register(req, res) {
  try {
    const { userId, name, email, phone, password } = req.body;
    if (!name || !email) {
      return res.status(400).json({ success: false, message: 'Nama dan email wajib diisi!' });
    }
    if (!isValidRegistrationEmail(email)) {
      return res.status(400).json({
        success: false,
        message: 'Gunakan email valid (misal @gmail.com, @yahoo.com, @icloud.com, atau .ac.id)!',
      });
    }
    const { user, token } = await authService.register({ userId, name, email, phone, password });
    res.status(201).json({
      success: true,
      message: 'Registrasi berhasil!',
      data: user,
      token,
    });
  } catch (err) {
    console.error('Register error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function login(req, res) {
  try {
    const { identifier, password } = req.body;
    if (!identifier) {
      return res.status(400).json({ success: false, message: 'Email atau nomor telepon wajib diisi!' });
    }
    const { user, token } = await authService.login({ identifier, password });
    res.json({
      success: true,
      message: 'Login berhasil!',
      data: user,
      token,
    });
  } catch (err) {
    console.error('Login error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function resetPassword(req, res) {
  try {
    const { email, newPassword } = req.body;
    if (!email || !newPassword || newPassword.trim().length < 6) {
      return res.status(400).json({
        success: false,
        message: 'Email dan password baru minimal 6 karakter wajib diisi!',
      });
    }
    await authService.resetPassword({ email, newPassword });
    res.json({ success: true, message: 'Password berhasil diperbarui!' });
  } catch (err) {
    console.error('Reset password error:', err);
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

async function me(req, res) {
  try {
    const userId = req.user?.id || req.query.userId || 'u_default';
    const user = await authService.getMe(userId);
    res.json({ success: true, data: user });
  } catch (err) {
    res.status(err.statusCode || 500).json({ success: false, message: err.message });
  }
}

module.exports = { register, login, resetPassword, me };
