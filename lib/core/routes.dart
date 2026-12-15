/// Alamat rute yang dipakai lintas layar.
///
/// ATURAN: semua layar setelah PIN terbuka berada DI DALAM kerangka tab (StatefulShellRoute).
/// Mendorong (push) rute tab dari rute di luar kerangka menggandakan kerangka → error
/// "kunci halaman ganda" / layar kosong di APK rilis (bug Verifikasi invoice v1.5.0).
/// Hanya gerbang PIN (/memuat, /buat-pin, /kunci) yang boleh berada di luar kerangka.
abstract final class Routes {
  // Tab Beranda → Pengaturan & sub-halamannya
  static const pengaturan = '/beranda/pengaturan';
  static const backup = '/beranda/pengaturan/backup';
  static const profilUsaha = '/beranda/pengaturan/profil-usaha';
  static const printer = '/beranda/pengaturan/printer';
  static const tandaTangan = '/beranda/pengaturan/tanda-tangan';
  static const ubahPin = '/beranda/pengaturan/ubah-pin';

  // Tab Usaha
  static const laporan = '/usaha/laporan';
  static const verifikasiInvoice = '/usaha/verifikasi-invoice';
}
