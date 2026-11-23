# 🚀 OdoTrack Backend API (Node.js + Express + PostgreSQL)

Backend RESTful API untuk aplikasi **OdoTrack: Manajemen Servis dan Pengingat Pajak Sepeda Motor**.

---

## 🛠️ Prasyarat
1. **Node.js** (v18+) & **npm**
2. **PostgreSQL** (v14/v15/v16/v17) sudah terpasang di komputer

---

## ⚙️ 1. Konfigurasi Database (`.env`)
Buka file `.env` di folder `backend/`, sesuaikan password akun PostgreSQL Anda:
```env
PORT=3000
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=postgres
DB_NAME=odotrack
```

---

## 📦 2. Install Dependency
Buka terminal di folder `backend/`:
```bash
npm install
```

---

## 🗄️ 3. Inisialisasi Database PostgreSQL
Jalankan script setup otomatis untuk membuat database `odotrack` dan tabel-tabelnya:
```bash
npm run db:init
```
Atau Anda juga dapat menjalankan file `schema.sql` langsung melalui **pgAdmin 4** atau **psql**.

---

## 🚀 4. Menjalankan Server Backend
```bash
npm start
```
Server akan berjalan di: `http://localhost:3000`

Uji koneksi dengan membuka browser:
`http://localhost:3000/api/health`

---

## 📡 Daftar Endpoint API

### 🔑 Autentikasi
- `POST /api/auth/register` : Mendaftarkan pengguna baru
- `POST /api/auth/login` : Masuk via email / no. HP
- `GET  /api/auth/me` : Informasi akun pengguna aktif

### 🛵 Kendaraan (Vehicles)
- `GET    /api/vehicles` : Ambil daftar kendaraan
- `POST   /api/vehicles` : Tambah kendaraan baru (+ foto)
- `PUT    /api/vehicles/:id` : Update data / odometer / foto kendaraan
- `DELETE /api/vehicles/:id` : Hapus kendaraan

### 🔧 Riwayat Servis (Services)
- `GET    /api/services?vehicleId=:id` : Ambil riwayat servis
- `POST   /api/services` : Catat servis baru (+ foto nota)
- `PUT    /api/services/:id` : Ubah data servis
- `DELETE /api/services/:id` : Hapus riwayat servis

### ⏰ Pengingat (Reminders)
- `GET    /api/reminders?vehicleId=:id` : Ambil jadwal pengingat
- `POST   /api/reminders` : Tambah jadwal pengingat manual
- `PATCH  /api/reminders/:id/toggle` : Aktif / nonaktifkan pengingat
- `DELETE /api/reminders/:id` : Hapus pengingat

### 👤 Profil & Pengaturan
- `GET /api/profile` : Dapatkan profil & preferensi notifikasi
- `PUT /api/profile` : Ubah nama & peran pengguna
- `PUT /api/profile/settings` : Ubah preferensi alert H-30, H-7, H-1
