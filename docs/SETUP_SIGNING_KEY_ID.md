# Panduan signing key NOCT (Android)

## Penting sebelum membuat key baru

Android menerima pembaruan aplikasi hanya jika package/application ID dan sertifikat signing cocok dengan instalasi sebelumnya. Fondasi ini masih memakai `applicationId = com.versatile.cbt` untuk menjaga kemungkinan memperbarui CBT lama.

- Jika NOCT harus memperbarui aplikasi CBT yang sudah terpasang, gunakan **keystore CBT lama yang persis sama**. Membuat key baru akan membuat APK tidak bisa dipasang sebagai pembaruan untuk aplikasi lama.
- VoltStride memiliki application ID berbeda (`com.example.voltstride`); satu APK NOCT tidak dapat menjadi pembaruan langsung untuk dua aplikasi Android berbeda.
- Jika Anda memutuskan NOCT harus menjadi aplikasi baru, kita dapat mengganti applicationId sebelum rilis pertama. Putuskan sebelum mengirim APK kepada pengguna.

## Buat key baru (hanya jika NOCT memang instalasi baru)

Simpan di drive D:, bukan di repository. Contoh PowerShell:

```powershell
New-Item -ItemType Directory -Force "D:\NOCT\keys" | Out-Null
keytool -genkeypair -v `
  -keystore "D:\NOCT\keys\noct-release.jks" `
  -alias noct `
  -keyalg RSA `
  -keysize 2048 `
  -validity 10000
```

Simpan password, alias, dan file `.jks` di tempat privat yang aman. Jangan kirim password melalui chat dan jangan memasukkan file key ke ZIP/repository.

## GitHub Actions Secrets

Ubah bytes ke Base64 pada PowerShell:

```powershell
$bytes = [System.IO.File]::ReadAllBytes("D:\NOCT\keys\noct-release.jks")
[Convert]::ToBase64String($bytes) | Set-Clipboard
```

Tambahkan secrets berikut pada repository → Settings → Secrets and variables → Actions:

- `NOCT_KEYSTORE_BASE64`: nilai Base64 hasil perintah di atas.
- `NOCT_KEYSTORE_PASSWORD`: password keystore.
- `NOCT_KEY_ALIAS`: `noct` atau alias yang Anda pilih.
- `NOCT_KEY_PASSWORD`: password private key.

Workflow `Build NOCT Android` akan membuat `android/key.properties` sementara pada runner, membangun release APK, lalu mengunggah artifact `noct-release-apk`. File key dan `key.properties` tidak disimpan ke Git.

## Hasil build

- Tanpa secrets signing: workflow menghasilkan `noct-debug-apk` untuk pengujian.
- Dengan semua secrets: workflow juga menghasilkan `noct-release-apk` yang ditandatangani.

Sebelum rilis final, lakukan backup keystore secara terenkripsi pada media privat yang Anda kuasai. Kehilangan key lama dapat menghalangi pembaruan aplikasi dengan identitas yang sama.
