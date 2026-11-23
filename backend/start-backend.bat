@echo off
title OdoTrack PostgreSQL Backend Server
echo ========================================================
echo       MEMULAI ODOTRACK BACKEND (POSTGRESQL + EXPRESS)
echo ========================================================
echo.
cd /d "%~dp0"

echo [1/2] Memeriksa status dependensi npm...
if not exist "node_modules\" (
    echo Menginstall packages npm...
    call npm install
)

echo [2/2] Menjalankan server...
echo Server API akan berjalan di http://localhost:3000
echo.
node server.js
pause
