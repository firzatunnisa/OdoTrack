const fs = require('fs');
const path = require('path');

const UPLOADS_DIR = path.join(__dirname, '..', 'uploads');

function ensureUploadsDir() {
  if (!fs.existsSync(UPLOADS_DIR)) {
    fs.mkdirSync(UPLOADS_DIR, { recursive: true });
  }
}

function saveBase64Image(rawData, prefix = 'img') {
  if (!rawData || typeof rawData !== 'string') return null;
  const trimmed = rawData.trim();
  if (!trimmed) return null;

  if (
    trimmed.startsWith('/uploads/') ||
    trimmed.startsWith('http://') ||
    trimmed.startsWith('https://')
  ) {
    return trimmed;
  }

  let ext = 'jpg';
  let base64Body = trimmed;
  const dataUriMatch = trimmed.match(/^data:image\/([a-zA-Z0-9+.-]+);base64,(.+)$/);
  if (dataUriMatch) {
    const mimeExt = dataUriMatch[1].toLowerCase();
    ext = mimeExt === 'jpeg' ? 'jpg' : mimeExt;
    base64Body = dataUriMatch[2];
  } else if (trimmed.startsWith('iVBOR')) {
    ext = 'png';
  }

  try {
    // Di lingkungan serverless (Vercel), filesystem bersifat read-only:
    // simpan langsung sebagai Data URI Base64 agar persisten di PostgreSQL.
    if (process.env.VERCEL) {
      const mime = ext === 'jpg' ? 'jpeg' : ext;
      return `data:image/${mime};base64,${base64Body}`;
    }

    ensureUploadsDir();
    const buffer = Buffer.from(base64Body, 'base64');
    if (buffer.length === 0) return null;

    const safePrefix = prefix.replace(/[^a-zA-Z0-9_-]/g, '');
    const filename = `${safePrefix}_${Date.now()}_${Math.floor(Math.random() * 10000)}.${ext}`;
    const filePath = path.join(UPLOADS_DIR, filename);
    fs.writeFileSync(filePath, buffer);
    return `/uploads/${filename}`;
  } catch (err) {
    console.warn('[ImageStorage] Gagal menyimpan gambar Base64:', err.message);
    return null;
  }
}

module.exports = {
  UPLOADS_DIR,
  ensureUploadsDir,
  saveBase64Image,
};
