# NOCT Foundation (tahap fondasi)

Paket ini adalah fondasi dari proyek Versatile CBT yang diberi identitas NOCT.
Paket ini **belum merupakan rilis NOCT lengkap** dan belum menggabungkan kode VoltStride.

## Perubahan fondasi
- Nama aplikasi Flutter dan label Android menjadi NOCT.
- Tema Belajar memakai biru-kehijauan yang lebih lembut.
- Palet maroon disiapkan untuk mode Olahraga.
- Status bar dan navigasi Android tetap terlihat di layar biasa.
- Layar penuh immersive hanya aktif di `ExamPage` pada Android dan dipulihkan saat ujian ditinggalkan.
- Folder Flutter Web disiapkan.
- `firebase.json` memiliki konfigurasi Firebase Hosting.
- Firebase Android dan Web menggunakan App ID masing-masing.
- Workflow GitHub Actions untuk build Web ditambahkan.
- Fitur CBT yang sudah ada pada sumber dipertahankan.

## Konfigurasi Firebase Web
Daftarkan aplikasi Web di Firebase Project `versatile-cbt`, lalu atur GitHub Actions Secrets:
- `VERSATILE_FIREBASE_API_KEY`
- `VERSATILE_FIREBASE_WEB_APP_ID`
- `VERSATILE_FIREBASE_MESSAGING_SENDER_ID`
- `VERSATILE_FIREBASE_PROJECT_ID`
- `VERSATILE_FIREBASE_AUTH_DOMAIN`

Untuk deploy Hosting setelah build:
`firebase deploy --project versatile-cbt --only hosting`

## Rahasia yang sengaja tidak disertakan
Keystore Android, `key.properties`, Service Account JSON, dan Streamlit secrets tidak disertakan.
Untuk APK release yang dapat memperbarui instalasi Versatile CBT yang sudah ada, pemilik proyek harus memasang ulang keystore yang sama secara privat dan mengisi GitHub Actions Secrets signing seperti workflow Android yang sudah ada.
Jangan pernah memasukkan Service Account ke APK atau Web. Gunakan hanya di lingkungan server yang dipercaya, dan rotasi key yang sudah terpapar dalam arsip.

## Hal yang masih menunggu
- Kode sumber VoltStride untuk menjaga seluruh fitur lamanya saat integrasi.
- Integrasi dua mode, shell akun tunggal, preset olahraga, AI Coach, data nutrisi, dan jadwal.
- Migrasi kemampuan panel Streamlit ke antarmuka Flutter Web.
- Pendaftaran Firebase Web App dan penyediaan App ID Web.
- Build dan pengujian Flutter yang sesungguhnya pada lingkungan dengan Flutter SDK dan Android SDK.

## Verifikasi
Build, `flutter analyze`, dan `flutter test` belum dijalankan dalam lingkungan pembuat paket ini karena Flutter/Dart dan Android SDK tidak tersedia di lingkungan tersebut.
