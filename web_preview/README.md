# NOCT Web Preview (PWA)

Aplikasi web pratinjau NOCT yang dapat dibuka di browser desktop maupun ponsel. Dibuat tanpa CDN/library eksternal.

## Jalankan lokal

1. Ekstrak folder ini.
2. Jalankan server statis dari folder ini, misalnya:

   ```bash
   python -m http.server 8080
   ```

3. Buka `http://localhost:8080`.

Untuk pemasangan PWA, gunakan HTTPS atau `localhost`, lalu pilih Install App / Add to Home Screen dari browser.

## Fitur yang benar-benar berfungsi di pratinjau

- Switch mode Olahraga / Belajar dengan tema maroon dan teal.
- Program latihan bawaan dan custom builder.
- Tambah/hapus gerakan, set, repetisi, waktu istirahat, dan jadwal mingguan.
- Timer sesi, checklist gerakan, progress bar, dan riwayat sesi.
- Contoh panduan bekal sebelum/selama/sesudah aktivitas.
- Catatan belajar dan tampilan area siswa/administrator.
- Penyimpanan data pratinjau melalui localStorage browser.
- Cache offline dasar melalui service worker.

## Batasan penting

Ini adalah **pratinjau frontend lokal**, bukan deployment produksi. Login Firebase, data akun sekolah, bank soal aktif, pengerjaan ujian resmi, monitoring real-time, Strava, GPS, sensor, dan integrasi Firestore belum dihubungkan di aplikasi web ini. Jangan memasukkan kredensial sekolah atau menggunakannya untuk ujian resmi.

Sumber Flutter CBT asli dan pipeline build yang disertakan sebelumnya belum menjadi aplikasi Flutter NOCT terintegrasi. Untuk membuat APK/Web Flutter rilis, perlu integrasi seluruh modul dan build dengan Flutter 3.47.6, Android SDK, konfigurasi Firebase Android/Web, serta signing key NOCT. Tidak ada binary APK dalam paket ini.
