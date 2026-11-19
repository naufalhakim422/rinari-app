enum RinariTier {
  free('Free', 'Paket Dasar Pribadi'),
  pro('Pro', 'Paket Cerdas Masa Depan');

  final String label;
  final String description;

  const RinariTier(this.label, this.description);
}

class TierFeature {
  final String title;
  final String description;
  final bool isAvailableInFree;
  final bool isProUpcoming;

  const TierFeature({
    required this.title,
    required this.description,
    required this.isAvailableInFree,
    this.isProUpcoming = false,
  });

  static const List<TierFeature> freeFeatures = [
    TierFeature(
      title: 'Pencatatan Transaksi Harian',
      description: 'Catat pemasukan dan pengeluaran secara cepat dan fleksibel.',
      isAvailableInFree: true,
    ),
    TierFeature(
      title: 'Quick Capture Berbasis Bahasa Alami',
      description: 'Ekstraksi transaksi instan hanya dengan mengetik kalimat biasa.',
      isAvailableInFree: true,
    ),
    TierFeature(
      title: 'Jurnal Keuangan Reflektif',
      description: 'Simpan renungan emosional dan catatan di samping angka finansial.',
      isAvailableInFree: true,
    ),
    TierFeature(
      title: 'Manajemen Multi-Dompet',
      description: 'Kelola kas tunai, rekening bank, dan dompet digital tanpa batas.',
      isAvailableInFree: true,
    ),
    TierFeature(
      title: 'Visualisasi Insights Finansial',
      description: 'Grafik pengeluaran bulanan dan komposisi arus kas.',
      isAvailableInFree: true,
    ),
    TierFeature(
      title: 'Ekspor Data CSV Mandiri',
      description: 'Unduh dan salin seluruh data finansial kapan saja tanpa terikat.',
      isAvailableInFree: true,
    ),
    TierFeature(
      title: '100% Offline-First & Privasi Mutlak',
      description: 'Data sepenuhnya milik Anda, tersimpan aman di perangkat lokal.',
      isAvailableInFree: true,
    ),
  ];

  static const List<TierFeature> upcomingProFeatures = [
    TierFeature(
      title: 'AI Financial Insights & Health Check',
      description: 'Analisis kebiasaan finansial cerdas dengan model evaluasi AI.',
      isAvailableInFree: false,
      isProUpcoming: true,
    ),
    TierFeature(
      title: 'Evaluasi & Refleksi Finansial Otomatis',
      description: 'Ulasan berkala terhadap psikologi belanja dan rekomendasi penghematan.',
      isAvailableInFree: false,
      isProUpcoming: true,
    ),
    TierFeature(
      title: 'Anggaran Pintar & Target Tabungan Adaptif',
      description: 'Simulasi alokasi dana dan proyeksi tabungan multi-skenario.',
      isAvailableInFree: false,
      isProUpcoming: true,
    ),
    TierFeature(
      title: 'Enkripsi Cloud Backup & Multi-Device Sync',
      description: 'Sinkronisasi terenkripsi end-to-end antar-perangkat.',
      isAvailableInFree: false,
      isProUpcoming: true,
    ),
  ];
}
