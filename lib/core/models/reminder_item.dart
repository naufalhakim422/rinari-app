import 'package:flutter/material.dart';

/// Pilihan tipe suara notifikasi untuk reminder jurnal RINARI.
enum ReminderSoundType {
  /// Melodi khusus bawaan RINARI (rinari_sound.wav).
  custom,

  /// Suara notifikasi standar sistem Android/perangkat.
  defaultSound,

  /// Tanpa nada dering dan tanpa getar.
  silent;

  static ReminderSoundType fromString(String? value) {
    switch (value) {
      case 'custom':
        return ReminderSoundType.custom;
      case 'silent':
        return ReminderSoundType.silent;
      case 'defaultSound':
      default:
        return ReminderSoundType.defaultSound;
    }
  }

  String toJson() => name;
}

/// Model data pengingat jurnal mandiri (Custom Reminder).
class ReminderItem {
  final String id;

  /// Slot ID integer stabil untuk kalkulasi Notification ID Android.
  /// - `0` khusus dialokasikan untuk legacy single reminder (`rem_default`).
  /// - `>= 1` dialokasikan secara unik untuk setiap custom reminder.
  /// - `null` menandakan data lama sebelum migrasi Step 3.5.6.7.4.
  final int? slotId;

  final String title;
  final String body;
  final TimeOfDay time;
  final Map<String, bool> days;
  final bool isEnabled;
  final ReminderSoundType soundType;

  const ReminderItem({
    required this.id,
    this.slotId,
    required this.title,
    required this.body,
    required this.time,
    required this.days,
    this.isEnabled = true,
    this.soundType = ReminderSoundType.custom,
  });

  /// Slot ID efektif untuk alokasi notification ID.
  /// Menjamin bahwa 'rem_default' selalu bernilai 0 (dipetakan ke weekday 1..7).
  int get effectiveSlotId {
    if (id == 'rem_default') return 0;
    return slotId ?? 1;
  }

  /// Daftar hari aktif dalam bentuk singkatan (Sen..Min).
  List<String> get activeDays =>
      days.entries.where((e) => e.value).map((e) => e.key).toList();

  /// Jumlah hari aktif yang dipilih.
  int get activeDaysCount => activeDays.length;

  /// Apakah minimal satu hari dipilih.
  bool get hasActiveDays => activeDays.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        if (slotId != null) 'slotId': slotId,
        'title': title,
        'body': body,
        'hour': time.hour,
        'minute': time.minute,
        'days': days,
        'isEnabled': isEnabled,
        'soundType': soundType.name,
      };

  factory ReminderItem.fromJson(Map<String, dynamic> json) {
    final hour = json['hour'] as int? ?? 20;
    final minute = json['minute'] as int? ?? 0;
    final rawDays = json['days'] as Map<String, dynamic>?;

    final Map<String, bool> parsedDays;
    if (rawDays != null) {
      parsedDays = rawDays.map((k, v) => MapEntry(k, v == true));
    } else {
      parsedDays = const {
        'Sen': true,
        'Sel': true,
        'Rab': true,
        'Kam': true,
        'Jum': true,
        'Sab': true,
        'Min': true,
      };
    }

    final id = json['id'] as String? ?? 'rem_default';
    final int? rawSlotId = json['slotId'] as int?;
    final int? slotId = rawSlotId ?? (id == 'rem_default' ? 0 : null);

    return ReminderItem(
      id: id,
      slotId: slotId,
      title: json['title'] as String? ?? 'Jurnal Keuangan RINARI',
      body: json['body'] as String? ??
          'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.',
      time: TimeOfDay(hour: hour, minute: minute),
      days: parsedDays,
      isEnabled: json['isEnabled'] as bool? ?? true,
      soundType: ReminderSoundType.fromString(json['soundType'] as String?),
    );
  }

  ReminderItem copyWith({
    String? id,
    int? slotId,
    String? title,
    String? body,
    TimeOfDay? time,
    Map<String, bool>? days,
    bool? isEnabled,
    ReminderSoundType? soundType,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      slotId: slotId ?? this.slotId,
      title: title ?? this.title,
      body: body ?? this.body,
      time: time ?? this.time,
      days: days != null ? Map<String, bool>.from(days) : Map<String, bool>.from(this.days),
      isEnabled: isEnabled ?? this.isEnabled,
      soundType: soundType ?? this.soundType,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReminderItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          slotId == other.slotId &&
          title == other.title &&
          body == other.body &&
          time.hour == other.time.hour &&
          time.minute == other.time.minute &&
          isEnabled == other.isEnabled &&
          soundType == other.soundType &&
          _mapsEqual(days, other.days);

  @override
  int get hashCode =>
      id.hashCode ^
      slotId.hashCode ^
      title.hashCode ^
      body.hashCode ^
      time.hour.hashCode ^
      time.minute.hashCode ^
      isEnabled.hashCode ^
      soundType.hashCode;

  static bool _mapsEqual(Map<String, bool> a, Map<String, bool> b) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || b[key] != a[key]) return false;
    }
    return true;
  }
}
