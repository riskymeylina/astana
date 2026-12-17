@echo off
chcp 65001 > nul
title Astanakarya - Backend Server

echo.
echo ============================================================
echo     ASTANAKARYA - Menjalankan Backend Server
echo ============================================================
echo.

:: Setup ADB reverse otomatis untuk Emulator & HP fisik via USB
where adb >nul 2>nul
if %errorlevel%==0 (
    echo [*] Mengatur adb reverse port 3000 untuk perangkat Android terhubung...
    for /f "skip=1 tokens=1,2" %%d in ('adb devices') do (
        if "%%e"=="device" (
            adb -s %%d reverse tcp:3000 tcp:3000 >nul 2>nul
            echo     - %%d : http://localhost:3000 aktif via ADB reverse
        )
    )
    echo.
)

echo [*] Menjalankan backend Express di port 3000...
echo     - Emulator Android      : otomatis (10.0.2.2:3000 / localhost:3000)
echo     - HP fisik via USB       : otomatis (localhost:3000 via ADB reverse)
echo     - HP/Laptop 1 WiFi      : otomatis (scan subnet LAN oleh aplikasi)
echo     - Beda jaringan/Internet: jalankan tunnel (mis. cloudflared/ngrok)
echo       lalu tempel URL tunnel di tombol "Server" pada layar Login.
echo.

cd /d "%~dp0backend"
npm run dev
