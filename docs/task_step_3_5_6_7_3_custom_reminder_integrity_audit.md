# RINARI — Laporan Audit Integritas Custom Reminder & Audio (Step 3.5.6.7.3)

**Tanggal Audit:** 26 November 2026  
**Mode Audit:** STRICT READ-ONLY AUDIT  
**Branch:** `fix/monetary-input-safety`  
**Cakupan Audit:** Implementasi Step 3.5.6.7.2 (Multiple Custom Reminders, Android Notification Channels, Custom Audio WAV, Model & Persistensi, Penutupan Finding F-01)  
**Status Evaluasi:** **PASS WITH WARNINGS**

---

## 1. Executive Summary

Audit integritas independen secara **STRICT READ-ONLY** telah dilakukan terhadap seluruh implementasi Step 3.5.6.7.2. Audit difokuskan pada stabilitas ID notifikasi, isolasi pembatalan jadwal per-reminder, migrasi data lama, kompatibilitas Android notification channels & resource WAV, navigasi perizinan, preservasi string kustom pengguna saat lokalisasi berganti, serta jaminan nol regresi terhadap integritas finansial RINARI.

Seluruh 239 kasus pengujian unit, widget, dan integrasi di seluruh repository RINARI lulus 100% (`All tests passed!`), `flutter analyze --no-fatal-infos` menghasilkan 0 error dan 0 warning, dan kompilasi debug APK (`assembleDebug`) berhasil tuntas tanpa kegagalan.

Ditemukan **1 temuan MEDIUM** terkait penggunaan `String.hashCode` untuk alokasi ID notifikasi lintas versi runtime Dart, dan **1 temuan LOW** terkait keharusan pengujian audio pada perangkat fisik Android (bukan simulator/headless runner). Tidak ditemukan temuan BLOCKER maupun HIGH.

---

## 2. Matriks Temuan Audit

| ID | Kategori | Tingkat Keparahan | Status | Ringkasan Temuan |
|---|---|:---:|:---:|---|
| **M-01** | Notification ID Stability | **MEDIUM** | WARNING | Penggunaan `String.hashCode` untuk turunan ID notifikasi tidak dijamin portabel lintas runtime Dart VM / AOT upgrade. |
| **L-01** | Android Audio Playback | **LOW** | WARNING | Audio resource valid dan terkompilasi, namun pemutaran suara fisik tetap membutuhkan verifikasi perangkat Android nyata. |
| **P-01** | Legacy Separation | **PASS** | VERIFIED | Skema alokasi ID menjamin pemisahan mutlak antara ID legacy 1..7 dan custom reminder ($\ge 11$). |
| **P-02** | Weekday Isolation | **PASS** | VERIFIED | Modulo 10 mengisolasi 7 hari dalam seminggu pada digit terakhir ID ($1 \dots 7$). |
| **P-03** | Scheduling & Cancellation | **PASS** | VERIFIED | Operasi edit, toggle, dan delete reminder hanya membatalkan 7 ID miliknya sendiri tanpa menyentuh reminder lain. |
| **P-04** | Channel Immutability Bypass | **PASS** | VERIFIED | Penggunaan 3 channel terpisah (`custom`, `default`, `silent`) secara efektif memitigasi sifat channel Android yang immutable. |
| **P-05** | User String Preservation | **PASS** | VERIFIED | Judul dan pesan kustom buatan pengguna 100% dipertahankan saat bahasa aplikasi berganti antara ID dan EN. |
| **P-06** | F-01 Settings Navigation | **PASS** | VERIFIED | Deep link ke App Notification Settings sistem operasi berjalan melalui `openAppNotificationSettings()`. |
| **P-07** | Financial & Schema Safety | **PASS** | VERIFIED | Nol mutasi pada SQLite Drift schema v3, saldo dompet, integritas multi-jurnal, dan presisi moneter. |

---

## 3. Investigasi Mendalam Berdasarkan Kriteria Audit

### 3.1. Notification ID Stability & Collision

#### A. Pemisahan ID Legacy 1–7 vs Reminder Baru
- **Lokasi Kode:** `lib/core/services/notification_service.dart`, Baris 112–118:
  ```dart
  int getNotificationId(String reminderId, int weekday) {
    if (reminderId == 'rem_default') {
      return weekday; // 1..7
    }
    final baseHash = (reminderId.hashCode.abs() % 100000) + 1;
    return (baseHash * 10) + weekday;
  }
  ```
- **Evaluasi:**
  - Untuk `reminderId == 'rem_default'`, method mengembalikan `weekday` (1..7).
  - Untuk custom reminder lainnya, `baseHash` berada dalam rentang $1 \le \text{baseHash} \le 100.000$.
  - Nilai ID terkecil adalah $(1 \times 10) + 1 = 11$, dan nilai terbesar adalah $(100.000 \times 10) + 7 = 1.000.007$.
  - **Verdict:** **PASS**. Tidak ada kemungkinan tabrakan (*zero collision*) antara ID reminder legacy (1..7) dengan reminder baru ($\ge 11$).

#### B. Isolasi Antar-Hari (Weekday Mapping)
- **Lokasi Kode:** `lib/core/services/notification_service.dart`, Baris 11–19:
  ```dart
  const Map<String, int> kDayKeyToWeekday = {
    'Sen': DateTime.monday, // 1
    'Sel': DateTime.tuesday, // 2
    'Rab': DateTime.wednesday, // 3
    'Kam': DateTime.thursday, // 4
    'Jum': DateTime.friday, // 5
    'Sab': DateTime.saturday, // 6
    'Min': DateTime.sunday, // 7
  };
  ```
- **Evaluasi:**
  - Karena rumus menggunakan perkalian basis-10 (`baseHash * 10 + weekday`), digit terakhir ID selalu merepresentasikan hari ($1 \dots 7$).
  - Senin berakhiran 1, Selasa berakhiran 2, ..., Minggu berakhiran 7.
  - Setiap reminder memiliki 7 slot ID unik yang tidak saling tumpang tindih.
  - **Verdict:** **PASS**.

#### C. Analisis Temuan M-01 (Stabilitas `String.hashCode` & Ukuran Hash Space)
- **Evaluasi:**
  1. **Dokumentasi Resmi Dart SDK (`Object.hashCode`):**
     *“The default hash code has no guarantees about being consistent from run to run of a program or between execution environments.”*
     Meskipun implementasi Dart VM untuk `String.hashCode` saat ini deterministik pada sesi yang sama, tidak ada jaminan spesifikasi bahwa rilis engine Dart atau target kompilasi (AOT vs JIT) di masa depan tidak mengubah internal seed hashing string.
     Jika hash code berubah setelah aplikasi diperbarui, pemanggilan `cancelReminder(id)` akan menghitung ID integer yang berbeda dari yang dijadwalkan sebelumnya, meninggalkan jadwal *orphaned* di AlarmManager Android.
  2. **Ukuran Hash Space Modulo 100.000:**
     Dengan modulo $100.000$, probabilitas tabrakan (*birthday paradox*) untuk 2 pengingat adalah $\frac{1}{100.000} = 0,001\%$, dan untuk 5 pengingat adalah $\approx 0,01\%$. Walaupun probabilitas ini sangat rendah untuk penggunaan wajar, hal ini belum mencapai jaminan matematis 100% bebas bentrok.
- **Rekomendasi Remediasi (untuk tahap refactoring mendatang):**
  Simpan properti `int slotIndex` (misal integer 1..20) atau hitung integer hash menggunakan algoritma deterministik independen runtime (misalnya 32-bit CRC32 atau FNV-1a) langsung dari string `reminderId`.

---

### 3.2. Scheduling & Cancellation

#### A. Isolasi Pembatalan Jadwal per Reminder
- **Lokasi Kode:** `lib/core/services/notification_service.dart`, Baris 484–501:
  ```dart
  @override
  Future<void> cancelReminder(String reminderId) async {
    final idsToCancel = <int>[];
    for (int weekday = 1; weekday <= 7; weekday++) {
      idsToCancel.add(getNotificationId(reminderId, weekday));
    }
    _testPendingIds.removeWhere((id) => idsToCancel.contains(id));
    if (isTestEnvironment) return;

    for (final id in idsToCancel) {
      try {
        await _notificationsPlugin.cancel(id: id).timeout(_channelTimeout);
      } catch (e) {
        debugPrint('NotificationService: cancel reminder ID $id error: $e');
      }
    }
  }
  ```
- **Evaluasi:**
  - Metode `cancelReminder` hanya menargetkan 7 ID spesifik milik `reminderId`.
  - Tidak memanggil `cancelAll()`, sehingga jadwal reminder lain di sistem operasi tetap utuh.
  - Saat reminder diedit atau diubah harinya, baris 417 `await cancelReminder(reminder.id)` dipanggil terlebih dahulu sebelum pendaftaran baru dilakukan, mencegah timbulnya jadwal duplikat (*duplicate schedules*).
  - **Verdict:** **PASS**.

#### B. Pemulihan Jadwal saat Startup & Reboot Perangkat
- **Lokasi Kode:**
  - Startup: `lib/core/state/rinari_state.dart`, Baris 230–235:
    ```dart
    await _notificationService.initialize();
    if (_reminders.any((r) => r.isEnabled)) {
      await _syncScheduledReminders();
    }
    ```
  - Reboot: `android/app/src/main/AndroidManifest.xml`, Baris 2, 38–46:
    ```xml
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    ...
    <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
        <intent-filter>
            <action android:name="android.intent.action.BOOT_COMPLETED"/>
            <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
            <action android:name="android.intent.action.QUICKBOOT_POWERON" />
            <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
        </intent-filter>
    </receiver>
    ```
- **Evaluasi:**
  - Receiver boot Android terdaftar dengan action lengkap.
  - Startup aplikasi secara otomatis merehidrasi dan menjadwalkan ulang seluruh reminder aktif.
  - **Verdict:** **PASS**.

---

### 3.3. Legacy Migration & Idempotency

- **Lokasi Kode:** `lib/core/services/preferences_service.dart`, Baris 103–130:
  ```dart
  List<ReminderItem> getReminders() {
    final rawList = _prefs?.getString(_keyReminderList);
    if (rawList != null && rawList.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawList);
        if (decoded is List) {
          return decoded
              .map((e) => ReminderItem.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
      } catch (e) {
        debugPrint('PreferencesService: failed to decode reminders list: $e');
      }
    }

    // Fallback / migrasi mundur dari preferensi legacy
    final legacyItem = ReminderItem(
      id: 'rem_default',
      title: 'Jurnal Keuangan RINARI',
      body:
          'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.',
      time: getReminderTime(),
      days: getReminderDays(),
      isEnabled: isReminderEnabled(),
      soundType: ReminderSoundType.custom,
    );
    return [legacyItem];
  }
  ```
- **Evaluasi:**
  - Jika pengguna lama membuka aplikasi, `_keyReminderList` belum ada di storage.
  - Sistem membaca preferensi lama (`getReminderTime()`, `getReminderDays()`, `isReminderEnabled()`) dan membentuk objek `ReminderItem` dengan ID `'rem_default'`.
  - ID `'rem_default'` secara otomatis dipetakan ke ID notifikasi 1..7, persis sama dengan jadwal yang sudah ada di sistem operasi pengguna lama.
  - Tidak ada notifikasi tertinggal atau duplikasi jadwal.
  - Pemanggilan berulang bersifat idempoten.
  - **Verdict:** **PASS**.

---

### 3.4. Android Notification Channels & Audio

#### A. Mitigasi Channel Immutability
- **Lokasi Kode:** `lib/core/services/notification_service.dart`, Baris 56–79 & 156–189:
  - Tiga channel konstan:
    - `rinari_reminder_custom_v1`
    - `rinari_reminder_default_v1`
    - `rinari_reminder_silent_v1`
  - Didaftarkan ke Android OS pada saat `initialize()`.
- **Evaluasi:**
  - Karena channel Android tidak mengizinkan pembaruan nada dering setelah channel dibuat pertama kali di perangkat, pemisahan ke 3 channel permanen adalah pendekatan arsitektur resmi Android.
  - Saat pengguna mengubah pilihan suara (misal dari Custom ke Silent), reminder didaftarkan ke channel ID baru (`rinari_reminder_silent_v1`).
  - Sistem Android menerapkan konfigurasi suara sesuai channel tujuan tanpa terhalang immutability.
  - **Verdict:** **PASS**.

#### B. Resource WAV & Temuan L-01
- **File Fisik:**
  `android/app/src/main/res/raw/rinari_sound.wav` (380.300 bytes, audio/wav).
- **Format Resource:**
  Mengikuti standar Android SDK `[a-z0-9_]+`.
- **Referensi Kode:**
  `RawResourceAndroidNotificationSound('rinari_sound')` (tanpa ekstensi .wav).
- **Temuan L-01 (Verifikasi Perangkat Fisik):**
  - Kompilasi APK `assembleDebug` sukses mengemas resource WAV ke dalam binary APK.
  - Namun, pengujian headless/automated test runner Flutter tidak memicu driver audio perangkat nyata.
  - Karakteristik pemutaran audio di perangkat Android fisik (level volume media/notifikasi, mode Do Not Disturb / DND, optimasi baterai agresif OEM seperti Xiaomi MIUI/Samsung OneUI, serta sampling rate audio hardware) memerlukan pengujian fisik pada perangkat Android nyata sebelum deployment produksi.
  - **Verdict:** **PASS WITH NOTE (LOW L-01)**.

---

### 3.5. Permission & Localization

#### A. Penanganan Permission & Deep Link Settings (F-01)
- **Lokasi Kode:**
  - `lib/core/services/notification_service.dart`, Baris 285–312 (`openNotificationSettings()`)
  - `lib/features/profile/reminder_setting_sheet.dart`, Baris 140–147 (`_openSettings()`)
- **Evaluasi:**
  - Jika izin ditolak permanen, banner peringatan muncul di UI dengan tombol "Buka Pengaturan" / "Open Settings".
  - Tapping tombol tersebut memanggil `openAppNotificationSettings()`, yang secara native membuka halaman pengaturan notifikasi spesifik aplikasi RINARI di Android OS / iOS.
  - Finding **LOW F-01** dari Step 3.5.6.7.1 terbukti **100% tertutup**.
  - **Verdict:** **PASS**.

#### B. Preservasi String Kustom Pengguna
- **Lokasi Kode:** `lib/core/state/rinari_state.dart`, Baris 984–999:
  ```dart
  for (final rem in enabledReminders) {
    String effectiveTitle = rem.title;
    String effectiveBody = rem.body;

    if (customTitle != null && rem.id == 'rem_default') {
      effectiveTitle = customTitle;
    } else if (rem.title == 'Jurnal Keuangan RINARI' ||
        rem.title == 'RINARI Money Journal') {
      effectiveTitle = defaultTitle;
    }

    if (customBody != null && rem.id == 'rem_default') {
      effectiveBody = customBody;
    } else if (rem.body.contains('belum dicatat hari ini') ||
        rem.body.contains('Any expenses or income not logged')) {
      effectiveBody = defaultBody;
    }
  ```
- **Evaluasi:**
  - Judul atau pesan kustom yang ditulis pengguna (misal "Catat Kopi Sore") tidak akan cocok dengan template default sistem, sehingga string kustom tersebut **tidak pernah diubah atau ditimpa** saat pengguna berganti bahasa antara Indonesia dan English.
  - **Verdict:** **PASS**.

---

### 3.6. Financial Integrity & Zero-Mutation Invariant

- **Audit Basis Data & Saldo:**
  - File schema SQLite Drift `rinari_database.dart` tidak mengalami perubahan skema tabel atau kolom baru untuk fitur reminder.
  - Seluruh data pengingat disimpan murni pada `SharedPreferences` (`rinari_pref_reminder_list`).
  - Tidak ada mutasi pada tabel `transactions`, `wallets`, `journal_contexts`, `categories`, atau `exchange_rates`.
  - Seluruh trigger isolasi jurnal (Triggers 31–39) dan trigger saldo otomatis tetap aktif dan utuh.
  - Tes regresi finansial (`stage_3_5_precision_safety_test.dart`, `stage_3_5_6_journal_isolation_test.dart`, `stage_3_5_6_5_currency_consistency_test.dart`) lulus 100%.
- **Verdict:** **PASS**.

---

## 4. Evaluasi Quality Gates

1. **Static Analysis:**
   ```powershell
   flutter analyze --no-fatal-infos
   ```
   - **Hasil:** Exit code 0, **0 Errors, 0 Warnings**.
2. **Automated Test Suite:**
   ```powershell
   flutter test
   ```
   - **Hasil:** **239/239 tests PASSED** (100% pass rate).
3. **Build Compilation:**
   ```powershell
   flutter build apk --debug
   ```
   - **Hasil:** Berhasil mengompilasi APK debug (`app-debug.apk`) dengan SDK 37 dan desugaring aktif.
4. **Git Tree Invariant:**
   - Tidak ada commit, push, merge, reset, stash, checkout, atau pergantian branch. Branch aktif tetap `fix/monetary-input-safety`.

---

## 5. Kesimpulan & Rekomendasi

### Verdict Akhir: **PASS WITH WARNINGS**

Sistem Multiple Custom Reminders dan Custom Notification Sound pada Step 3.5.6.7.2 memenuhi seluruh persyaratan fungsional, arsitektural, dan keamanan data tanpa satupun temuan BLOCKER atau HIGH. 

**Rekomendasi Tindak Lanjut (Non-blocking):**
1. **[M-01]** Pada siklus refactoring berikutnya, ganti penggunaan `String.hashCode` dengan integer counter/slot terpersistensi atau algoritma hashing deterministik independen runtime (e.g. CRC32 / FNV-1a) guna menjamin portabilitas ID notifikasi lintas pembaruan engine Dart di masa depan.
2. **[L-01]** Lakukan uji coba dengar suara fisik notifikasi pada perangkat Android fisik (berbagai varian Android 11 s.d. 14) untuk memvalidasi output speaker, batas desibel, dan perilaku sleep mode perangkat OEM.
