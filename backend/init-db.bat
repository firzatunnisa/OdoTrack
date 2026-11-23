@echo off
title Inisialisasi Database PostgreSQL OdoTrack
echo ========================================================
echo       INISIALISASI DATABASE POSTGRESQL (ODOTRACK)
echo ========================================================
echo.
cd /d "%~dp0"
echo Menjalankan setup database dan migrasi tabel...
node setup-db.js
echo.
echo Selesai! Tekan tombol apa saja untuk keluar.
pause
