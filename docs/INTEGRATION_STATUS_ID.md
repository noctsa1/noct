# Catatan integrasi modul (internal proyek)

## Fondasi aktif saat ini

Proyek Flutter root berisi fondasi aplikasi CBT NOCT, autentikasi dan role CBT, layar siswa/admin, pemeriksaan versi, layanan backend CBT, aturan Firestore, serta pengamanan layar ujian dari sumber Versatile CBT.

## Sumber VoltStride yang dipertahankan

`legacy_sources/voltstride_original/` memuat sumber VoltStride yang diunggah, termasuk fitur lari/GPS, rute, detak jantung, langkah, histori, Strava export, personal records, reminder, serta model dan service rencana latihan. Sumber ini belum dicampur ke `lib/` root karena memiliki entrypoint, autentikasi, plugin native, dan service yang perlu diintegrasikan secara terencana.

## Pekerjaan integrasi yang belum selesai

1. Satu AuthGate: satukan sesi Firebase CBT dan VoltStride menjadi satu UID NOCT, pertahankan role CBT dan profil latihan.
2. Shell mode: switch Belajar/Olahraga pada area Saya; arahkan role siswa/guru/admin sesuai akses.
3. Olahraga: port fitur VoltStride ke `lib/features/sport/` dan tambahkan tujuan, latihan beban, alat/tanpa alat, preset custom, planner mingguan, timer/checklist, dan nutrisi.
4. Android native: gabungkan channel sensor, alarm, share/export VoltStride dengan channel keamanan CBT dalam satu MainActivity, tanpa selalu menyembunyikan system bars.
5. Web: pastikan setiap plugin kompatibel Web atau beri implementasi web/fallback; uji fitur browser.
6. Firestore: rancang koleksi olahraga dengan ownership per UID dan rules teruji; jangan memperlebar rules CBT secara umum.
7. Regresi: jalankan seluruh tes lama VoltStride dan CBT setelah modul dipindahkan.

Jangan menghapus `legacy_sources/` sampai semua fitur telah dipindahkan, diuji pada Android dan Web, dan pengguna menyetujui hasilnya.
