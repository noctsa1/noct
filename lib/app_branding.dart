/// Identitas produk yang tampil kepada seluruh pengguna.
///
/// Identitas sekolah dibaca dari dokumen Firestore schools/{schoolCode},
/// sehingga satu aplikasi dapat dipakai oleh banyak sekolah.
class AppBranding {
  AppBranding._();

  static const String appName = 'NOCT';
  static const String tagline = 'Belajar dan Olahraga';
  static const String fallbackSchoolName = 'Sekolah';
  static const String logoAsset = 'assets/app_logo.png';
}
