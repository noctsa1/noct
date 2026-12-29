@echo off
setlocal
cd /d "%~dp0"
where python >nul 2>nul
if %errorlevel%==0 (
  echo NOCT Web Preview: http://localhost:8080
  echo Tekan Ctrl+C untuk menghentikan server.
  python -m http.server 8080
  exit /b
)
where py >nul 2>nul
if %errorlevel%==0 (
  echo NOCT Web Preview: http://localhost:8080
  py -m http.server 8080
  exit /b
)
echo Python tidak ditemukan. Instal Python 3 atau jalankan server statis lain dari folder ini.
pause
