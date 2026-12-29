# Panduan Firebase dan Firestore NOCT

## A. Project Firebase

Fondasi ini diarahkan ke project `versatile-cbt` yang telah digunakan Versatile CBT. Jangan membuat project baru atau mengubah `.firebaserc` sebelum memastikan project tersebut masih menjadi backend yang benar. Jika tetap memakai project tersebut, data lama CBT tetap berada pada project yang sama.

## B. Periksa layanan yang aktif

Di Firebase Console project `versatile-cbt`:

1. Authentication → Sign-in method → aktifkan Email/Password.
2. Firestore Database → pastikan database yang berisi koleksi CBT lama masih ada. Jangan menghapus database atau menjalankan migrasi destruktif.
3. Project Settings → Your apps → pastikan aplikasi Android dengan package `com.versatile.cbt` tersedia. Gunakan App ID aplikasi itu bila memang aplikasi lama yang sama akan diperbarui.
4. Tambahkan aplikasi Web dan catat Web App ID serta Auth domain-nya.

## C. GitHub Actions Secrets

Buka repository → Settings → Secrets and variables → Actions → New repository secret. Isi:

| Secret | Isi |
|---|---|
| `NOCT_FIREBASE_API_KEY` | Web API key dari Firebase project |
| `NOCT_FIREBASE_ANDROID_APP_ID` | Firebase App ID Android untuk `com.versatile.cbt` |
| `NOCT_FIREBASE_WEB_APP_ID` | Firebase Web App ID |
| `NOCT_FIREBASE_MESSAGING_SENDER_ID` | Sender ID |
| `NOCT_FIREBASE_PROJECT_ID` | `versatile-cbt` |
| `NOCT_FIREBASE_AUTH_DOMAIN` | Biasanya `versatile-cbt.firebaseapp.com` |
| `NOCT_FIREBASE_TOKEN` | Opsional, hanya jika ingin workflow deploy Hosting otomatis |

Nilai konfigurasi client Firebase dipakai untuk menghubungkan aplikasi, bukan sebagai pengganti Firestore Security Rules. Jangan pernah memasukkan Service Account JSON ke aplikasi Android/Web.

## D. Deploy Rules dan Indexes

Sebelum deploy:

1. Ekspor/backup Firestore yang ada.
2. Tinjau `firestore.rules` pada paket ini. Aturan tersebut berasal dari sistem CBT; jangan menganggapnya sudah mencakup semua koleksi olahraga yang akan ditambahkan.
3. Pastikan struktur `users/{uid}` dan role yang ada di Firestore sesuai dengan kode aplikasi.

Dari root repository dengan Firebase CLI sudah login:

```powershell
firebase login
firebase use versatile-cbt
firebase deploy --only firestore:rules,firestore:indexes
```

Deploy hanya setelah memeriksa diff aturan. Firestore Rules tidak mengubah data dokumen, tetapi aturan yang terlalu ketat dapat memblokir aplikasi; aturan yang terlalu longgar dapat membuka data pengguna.

## E. Build dan deploy Web

```powershell
flutter pub get
flutter build web --release `
  --dart-define=NOCT_FIREBASE_API_KEY="ISI_API_KEY" `
  --dart-define=NOCT_FIREBASE_WEB_APP_ID="ISI_WEB_APP_ID" `
  --dart-define=NOCT_FIREBASE_MESSAGING_SENDER_ID="ISI_SENDER_ID" `
  --dart-define=NOCT_FIREBASE_PROJECT_ID="versatile-cbt" `
  --dart-define=NOCT_FIREBASE_AUTH_DOMAIN="versatile-cbt.firebaseapp.com"
firebase deploy --only hosting
```

Hosting mengambil file dari `build/web` sesuai `firebase.json`.

## F. Panel admin Streamlit

Folder `admin_panel/` adalah utilitas admin CBT terpisah. Jika digunakan, Service Account hanya boleh disimpan pada lingkungan server/admin yang privat, contohnya `admin_panel/.streamlit/secrets.toml` (file ini sudah di-ignore Git). Jangan commit atau menaruhnya di APK/Web. Untuk key yang pernah terekspos, cabut di Google Cloud IAM lalu buat pengganti.

## G. Data olahraga

Sumber VoltStride asli disimpan di `legacy_sources/voltstride_original/`. Koleksi olahraga belum otomatis aktif dari Rules CBT. Saat model Firestore olahraga ditetapkan, tambahkan aturan terpisah yang membatasi dokumen berdasarkan `request.auth.uid` dan lakukan pengujian Rules sebelum data dipakai.
