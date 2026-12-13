# OdoTrack Backend API

Backend RESTful API untuk aplikasi **OdoTrack** menggunakan **Node.js**, **Express.js**, dan **PostgreSQL** dengan arsitektur modular (`routes`, `controller`, `service`).

---

## Fitur Backend

- **Arsitektur Modular:** Pemisahan *routes*, *controller*, dan *service* per domain (`auth`, `vehicles`, `services`, `reminders`, `profile`, `notifications`, `locations`).
- **Keamanan & Middleware:** Hash password dengan `bcryptjs`, autentikasi token `JWT` (`jsonwebtoken`), proteksi header HTTP dengan `helmet`, *rate limiting* (`express-rate-limit`), dan logging request dengan `morgan`.
- **Upload Gambar:** Penyimpanan foto motor, foto nota servis, dan foto profil di direktori `uploads/` dengan akses statis `/uploads`.
- **Validasi Bisnis Sisi Server:** Validasi format plat nomor Indonesia, tahun kendaraan, odometer, dan urutan kilometer servis berdasarkan tanggal.
- **Notifikasi & Scheduler:** Endpoint registrasi token perangkat FCM dan pengecekan pengingat jatuh tempo `H-30`, `H-7`, `H-1` terjadwal via `node-cron` + `firebase-admin`.
- **Dokumentasi API:** Tersedia JSON OpenAPI di `/api/docs.json` dan halaman dokumentasi di `/docs`.

---

## Prasyarat

1. **Node.js** v18+ dan **npm**
2. **PostgreSQL** v14+ (lokal atau cloud seperti Neon)

---

## Konfigurasi & Instalasi

### 1. Salin dan Atur Environment (`.env`)
```bash
cd backend
cp .env.example .env
```

Sesuaikan isi `.env` (untuk lokal maupun cloud via `DATABASE_URL`):
```env
PORT=3000
JWT_SECRET=odotrack_jwt_secret_key_ganti_di_produksi
JWT_EXPIRES_IN=7d

# Koneksi PostgreSQL Lokal
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=postgres
DB_NAME=odotrack

# Opsional: gunakan DATABASE_URL jika memakai PostgreSQL cloud (misal Neon)
# DATABASE_URL=postgresql://user:password@host/dbname?sslmode=require
```

### 2. Install Dependensi
```bash
npm install
```

### 3. Inisialisasi Database
Pastikan database `odotrack` sudah dibuat di PostgreSQL (atau jalankan script setup):
```bash
npm run db:init
```
*(Tabel juga otomatis diperiksa dan dibuat saat `server.js` dijalankan pertama kali.)*

### 4. Menjalankan Server
```bash
# Mode normal
npm start

# Mode development (auto-reload)
npm run dev
```

Server berjalan di `http://localhost:3000`. Verifikasi dengan membuka:
- `http://localhost:3000/api/health`
- `http://localhost:3000/docs`

### 5. Menjalankan Unit Test
```bash
npm test
```

---

## Struktur Folder Backend

```text
backend/
├── modules/
│   ├── auth/            # Register, Login, Reset Password, Me
│   ├── vehicles/        # CRUD Kendaraan & Update Odometer
│   ├── services/        # CRUD Riwayat Servis & Validasi KM
│   ├── reminders/       # CRUD Pengingat Pajak & Servis
│   ├── profile/         # Profil User, Foto Profil, & Pengaturan Notifikasi
│   ├── notifications/   # Registrasi Token FCM & Pengingat Jatuh Tempo
│   └── locations/       # Data Lokasi Bengkel & Samsat
├── middleware/          # Auth JWT & Rate Limiter
├── services/            # Notification Scheduler (node-cron + firebase-admin)
├── utils/               # JWT helper, validasi bisnis, & penyimpanan gambar
├── test/                # Unit test backend (node --test)
├── public/              # Halaman dokumentasi /docs
├── db.js                # Koneksi Pool PostgreSQL & inisialisasi tabel
├── setup-db.js          # Script inisialisasi database
├── schema.sql           # Skema SQL tabel database
└── server.js            # Entry point Express server
```

---

## Daftar Endpoint API

| Kategori | Method & Endpoint | Keterangan |
| :--- | :--- | :--- |
| **Health & Docs** | `GET /api/health` | Cek status server & koneksi PostgreSQL |
| | `GET /api/docs.json` | Spesifikasi OpenAPI JSON |
| **Autentikasi** | `POST /api/auth/register` | Registrasi pengguna baru |
| | `POST /api/auth/login` | Login pengguna (mengembalikan token JWT) |
| | `POST /api/auth/reset-password` | Reset password pengguna |
| | `GET /api/auth/me` | Ambil data pengguna aktif |
| **Kendaraan** | `GET /api/vehicles` | Ambil daftar kendaraan milik pengguna |
| | `POST /api/vehicles` | Tambah / perbarui data kendaraan & foto |
| | `PUT /api/vehicles/:id` | Ubah data / odometer kendaraan |
| | `DELETE /api/vehicles/:id` | Hapus kendaraan |
| **Servis** | `GET /api/services` | Riwayat servis (`?vehicleId`, `?search`, `?limit`, `?offset`) |
| | `POST /api/services` | Catat riwayat servis baru (+ foto nota) |
| | `PUT /api/services/:id` | Ubah data servis |
| | `DELETE /api/services/:id` | Hapus riwayat servis |
| **Pengingat** | `GET /api/reminders` | Ambil daftar pengingat (`?vehicleId`) |
| | `POST /api/reminders` | Tambah / perbarui pengingat |
| | `PATCH /api/reminders/:id/toggle` | Aktif / nonaktifkan pengingat |
| | `DELETE /api/reminders/:id` | Hapus pengingat |
| **Profil** | `GET /api/profile` | Ambil profil & pengaturan notifikasi |
| | `PUT /api/profile` | Ubah nama & peran pengguna |
| | `PUT /api/profile/photo` | Upload / hapus foto profil |
| | `PUT /api/profile/settings` | Ubah preferensi notifikasi (H-30, H-7, H-1, suara) |
| **Lokasi** | `GET /api/locations` | Daftar bengkel & Samsat terdekat (`?lat`, `?lng`, `?category`) |
| **Notifikasi** | `POST /api/notifications/register-device` | Simpan token/FID perangkat FCM |
| | `GET /api/notifications/due` | Cek pengingat yang jatuh tempo |
