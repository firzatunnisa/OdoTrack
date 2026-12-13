# OdoTrack

Aplikasi mobile **OdoTrack** untuk manajemen servis berkala, pemantauan odometer, dan pengingat pajak kendaraan sepeda motor berbasis **Flutter**, **Node.js (Express)**, dan **PostgreSQL**.

---

## Tim Pengembang & Pembagian Modul

| Anggota | Username GitHub | Modul & Tanggung Jawab |
| :--- | :--- | :--- |
| **Loudysa Azisvi** | `loudysaazisvi` | **Modul Kendaraan (`vehicle`) & Integrasi Sistem:** Daftar, tambah, detail kendaraan, validasi plat & odometer, konfirmasi zoom foto profil, peta interaktif `flutter_map` + GPS, notifikasi lokal terjadwal, mode *Online-First + Offline Read-Only Cache*, serta arsitektur & keamanan REST API (`JWT`, `bcryptjs`, `helmet`, `rate-limit`). |
| **Firzatunnisa** | `firzatunnisa` | **Modul Servis (`service`) & Modul Profil (`profile`):** Pencatatan riwayat & detail servis, validasi urutan kilometer servis (frontend & backend), halaman profil, serta autentikasi backend (registrasi, login, validasi duplikasi email). |
| **Nadila Lailany Numai** | `NadilaLailany` | **Modul Dashboard & Pengingat (`dashboard`), Auth Google & FCM:** Halaman Beranda, jadwal & pengingat servis/pajak, **Google Sign-In** (Web & Android), integrasi **Firebase Cloud Messaging (FCM)** & navigasi notifikasi, unit test Flutter, serta konfigurasi deploy (`Neon`, `Render`, `Vercel`). |

> Tugas Besar Mata Kuliah Pemrograman Mobile — Departemen Sistem Informasi, Fakultas Teknologi Informasi, Universitas Andalas.

---

## Fitur Utama

- **Autentikasi & Akun**
  - Registrasi & Login dengan enkripsi password (`bcryptjs`) dan token `JWT`.
  - Validasi email pendaftaran, fitur Lupa Password, serta **Google Sign-In** (Android & Web).
  - Pengaturan profil lengkap dengan upload, *zoom/pan*, dan konfirmasi foto profil.
- **Manajemen Kendaraan**
  - Tambah, ubah, dan hapus data motor beserta foto motor dan validasi plat nomor Indonesia.
  - Update odometer (dengan validasi nilai lebih besar dari odometer sebelumnya) dan deteksi otomatis status kendaraan tidak aktif (`> 60 hari`).
- **Riwayat Servis & Estimasi Servis Berkala**
  - Pencatatan riwayat servis beserta foto nota dan validasi kilometer berurutan sesuai tanggal.
  - Perhitungan otomatis estimasi servis berikutnya (`+2.000 km` atau `+3 bulan`).
- **Pengingat & Notifikasi**
  - Pengingat servis berkala dan pajak/STNK dengan kategori **H-30**, **H-7**, dan **H-1**.
  - **Notifikasi Lokal Android** terjadwal di latar belakang (`flutter_local_notifications`, tetap aktif walau offline) dan **Push Notification (FCM)** lengkap dengan panel *Status Perangkat FCM*.
- **Peta Interaktif Bengkel & Samsat Terdekat**
  - Menampilkan peta interaktif (`flutter_map`) dengan posisi GPS *real-time* (`geolocator`), daftar bengkel & Samsat, serta navigasi rute.
- **Mode Online-First + Offline Read-Only Cache**
  - Data terbaru disimpan di `SharedPreferences` agar tetap bisa dibaca saat offline, sementara tambah/ubah/hapus data mewajibkan koneksi ke server PostgreSQL agar integritas data tetap terjaga.

---

## Tech Stack

| Lapisan | Teknologi |
| :--- | :--- |
| **Frontend Mobile & Web** | Flutter (Dart), `shared_preferences`, `image_picker`, `flutter_map`, `geolocator`, `flutter_local_notifications`, `firebase_messaging`, `google_sign_in` |
| **Backend REST API** | Node.js, Express.js, `bcryptjs`, `jsonwebtoken`, `helmet`, `morgan`, `express-rate-limit`, `node-cron`, `firebase-admin` |
| **Database** | PostgreSQL (`pg`) |
| **Notifikasi** | Firebase Cloud Messaging (FCM) & Android Local Scheduled Notifications |

---

## Struktur Proyek

```text
OdoTrack/
├── lib/
│   ├── modules/
│   │   ├── auth/            # Landing, Login, Register, Forgot Password, Google Sign-In
│   │   ├── dashboard/       # Beranda, Pengingat, Peta Lokasi Terdekat
│   │   ├── profile/         # Profil, Edit Foto (Zoom/Pan), Pengaturan Notifikasi
│   │   ├── service/         # Riwayat Servis, Tambah/Detail Servis & Nota
│   │   └── vehicle/         # Daftar, Tambah, & Detail Kendaraan
│   ├── routes/              # Named routes & navigasi dari notifikasi
│   ├── services/            # ApiService, AppDataStore, NotificationService, LocalNotificationService
│   ├── theme/               # Tema & palet warna aplikasi
│   ├── utils/               # Formatters, validasi, ImageHelper, MapLauncher
│   └── widgets/             # Komponen UI bersama & Status Perangkat FCM
├── test/                    # Unit & widget test Flutter
├── backend/                 # REST API Node.js + Express + PostgreSQL (lihat backend/README.md)
├── android/                 # Konfigurasi proyek Android & google-services.json
├── web/                     # Konfigurasi Flutter Web & Google Identity Services
├── render.yaml              # Konfigurasi deploy backend (Render)
└── vercel.json              # Konfigurasi deploy web (Vercel)
```

---

## Cara Menjalankan Proyek

### 1. Jalankan Backend (`backend/`)
Detail lengkap tersedia di [backend/README.md](backend/README.md). Secara singkat:

```bash
cd backend
cp .env.example .env
npm install
npm run db:init
npm start
```

Server berjalan di `http://localhost:3000` (cek status di `http://localhost:3000/api/health`).

### 2. Jalankan Aplikasi Flutter
Pastikan Flutter SDK sudah terpasang, lalu di folder root proyek:

```bash
flutter pub get
```

- **Menjalankan di Web (Chrome):**
  ```bash
  flutter run -d chrome
  ```
- **Menjalankan di HP Android (via USB / Wireless ADB):**
  ```bash
  adb reverse tcp:3000 tcp:3000
  flutter run
  ```

---

## Pengujian

- **Analisis & Unit/Widget Test Flutter:**
  ```bash
  flutter analyze
  flutter test
  ```
- **Unit Test Backend:**
  ```bash
  cd backend
  npm test
  ```
