import 'package:flutter/material.dart';
import '../../core/models/reminder_item.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../l10n/app_localizations.dart';

class ReminderSettingSheet extends StatefulWidget {
  final RinariState state;

  const ReminderSettingSheet({super.key, required this.state});

  @override
  State<ReminderSettingSheet> createState() => _ReminderSettingSheetState();
}

class _ReminderSettingSheetState extends State<ReminderSettingSheet> {
  late String _currentReminderId;
  int? _currentSlotId;
  late bool _isNewReminder;
  late bool _isReminderEnabled;
  late TimeOfDay _selectedTime;
  late Map<String, bool> _days;
  late ReminderSoundType _soundType;
  late TextEditingController _titleController;
  late TextEditingController _bodyController;
  bool _hasPermission = true;

  @override
  void initState() {
    super.initState();
    _initActiveReminder();
    _checkPermission();
  }

  void _initActiveReminder() {
    final reminders = widget.state.reminders;
    if (reminders.isNotEmpty) {
      final first = reminders.first;
      _currentReminderId = first.id;
      _currentSlotId = first.slotId;
      _isNewReminder = false;
      _isReminderEnabled = first.isEnabled;
      _selectedTime = first.time;
      _days = Map<String, bool>.from(first.days);
      _soundType = first.soundType;
      _titleController = TextEditingController(text: first.title);
      _bodyController = TextEditingController(text: first.body);
    } else {
      _currentReminderId = 'rem_${DateTime.now().millisecondsSinceEpoch}';
      _currentSlotId = null;
      _isNewReminder = true;
      _isReminderEnabled = true;
      _selectedTime = const TimeOfDay(hour: 20, minute: 0);
      _days = {
        'Sen': true,
        'Sel': true,
        'Rab': true,
        'Kam': true,
        'Jum': true,
        'Sab': true,
        'Min': true,
      };
      _soundType = ReminderSoundType.custom;
      _titleController =
          TextEditingController(text: 'Jurnal Keuangan RINARI');
      _bodyController = TextEditingController(
          text:
              'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.');
    }
  }

  void _selectReminder(ReminderItem item) {
    setState(() {
      _currentReminderId = item.id;
      _currentSlotId = item.slotId;
      _isNewReminder = false;
      _isReminderEnabled = item.isEnabled;
      _selectedTime = item.time;
      _days = Map<String, bool>.from(item.days);
      _soundType = item.soundType;
      _titleController.text = item.title;
      _bodyController.text = item.body;
    });
  }

  void _startNewReminder() {
    final l10n = AppLocalizations.of(context);
    final isEn = widget.state.currentLocale.languageCode == 'en';
    setState(() {
      _currentReminderId = 'rem_${DateTime.now().millisecondsSinceEpoch}';
      _currentSlotId = null;
      _isNewReminder = true;
      _isReminderEnabled = true;
      _selectedTime = const TimeOfDay(hour: 20, minute: 0);
      _days = {
        'Sen': true,
        'Sel': true,
        'Rab': true,
        'Kam': true,
        'Jum': true,
        'Sab': true,
        'Min': true,
      };
      _soundType = ReminderSoundType.custom;
      _titleController.text = l10n?.reminderNotificationTitle ??
          (isEn ? 'RINARI Money Journal' : 'Jurnal Keuangan RINARI');
      _bodyController.text = l10n?.reminderNotificationBody ??
          (isEn
              ? 'Any expenses or income not logged today? Take a moment to reflect.'
              : 'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.');
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    final hasPerm = await widget.state.notificationService.hasPermission();
    if (mounted) {
      setState(() => _hasPermission = hasPerm);
    }
  }

  Future<void> _requestPermissionInline() async {
    final granted = await widget.state.notificationService.requestPermission();
    if (mounted) {
      setState(() => _hasPermission = granted);
    }
  }

  Future<void> _openSettings() async {
    final opened =
        await widget.state.notificationService.openNotificationSettings();
    if (opened != true) {
      await _requestPermissionInline();
    } else {
      await _checkPermission();
    }
  }

  void _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _deleteCurrentReminder() async {
    final l10n = AppLocalizations.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n?.deleteReminderConfirmTitle ?? 'Hapus Pengingat?'),
        content: Text(
          l10n?.deleteReminderConfirmMessage(_titleController.text) ??
              'Apakah kamu yakin ingin menghapus pengingat ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n?.cancel ?? 'Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: RinariColors.expense,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n?.deleteReminder ?? 'Hapus Pengingat'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await widget.state.deleteReminder(_currentReminderId);
      final remaining = widget.state.reminders;
      if (remaining.isNotEmpty) {
        _selectReminder(remaining.first);
      } else {
        _startNewReminder();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n?.reminderDeleted ?? 'Pengingat berhasil dihapus'),
            backgroundColor: RinariColors.brandPrimary,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _saveReminder() async {
    final l10n = AppLocalizations.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (_isReminderEnabled) {
      final hasSelectedDays = _days.values.any((v) => v);
      if (!hasSelectedDays) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(l10n?.reminderNoDaysSelected ??
                'Pilih minimal satu hari untuk mengaktifkan pengingat'),
            backgroundColor: RinariColors.expense,
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }

      final hasPerm = await widget.state.notificationService.hasPermission();
      if (!hasPerm) {
        final granted =
            await widget.state.notificationService.requestPermission();
        if (mounted) {
          setState(() => _hasPermission = granted);
        }
        if (!granted && mounted) {
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text(l10n?.reminderPermissionDenied ??
                  'Izin notifikasi belum diaktifkan. Buka Pengaturan untuk mengizinkan.'),
              backgroundColor: RinariColors.warning,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }

    final title = _titleController.text.trim().isEmpty
        ? (l10n?.reminderNotificationTitle ?? 'Jurnal Keuangan RINARI')
        : _titleController.text.trim();
    final body = _bodyController.text.trim().isEmpty
        ? (l10n?.reminderNotificationBody ??
            'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.')
        : _bodyController.text.trim();

    final int? effectiveSlotId;
    if (_isNewReminder) {
      effectiveSlotId = await widget.state.allocateSlotId();
    } else {
      effectiveSlotId = _currentSlotId;
    }

    final reminderToSave = ReminderItem(
      id: _currentReminderId,
      slotId: effectiveSlotId,
      title: title,
      body: body,
      time: _selectedTime,
      days: _days,
      isEnabled: _isReminderEnabled,
      soundType: _soundType,
    );

    if (_isNewReminder) {
      await widget.state.addReminder(reminderToSave);
    } else {
      await widget.state.updateReminder(reminderToSave);
    }

    if (!mounted) return;
    navigator.pop();
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text(l10n?.reminderSavedSuccess ??
            'Pengaturan pengingat berhasil disimpan'),
        backgroundColor: RinariColors.brandPrimary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _getLocalizedDayName(String dayKey, AppLocalizations? l10n) {
    if (l10n == null) return dayKey;
    switch (dayKey) {
      case 'Sen':
        return l10n.dayMon;
      case 'Sel':
        return l10n.dayTue;
      case 'Rab':
        return l10n.dayWed;
      case 'Kam':
        return l10n.dayThu;
      case 'Jum':
        return l10n.dayFri;
      case 'Sab':
        return l10n.daySat;
      case 'Min':
        return l10n.daySun;
      default:
        return dayKey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDark ? RinariColors.emerald : RinariColors.brandPrimary;
    final allReminders = widget.state.reminders;

    return Container(
      decoration: BoxDecoration(
        color: RinariColors.surfaceOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 14,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: RinariColors.borderOf(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Header Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.alarm, color: primaryColor, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      l10n?.dailyJournalReminder ?? 'Pengingat Jurnal Harian',
                      style: RinariTypography.titleLargeOf(context),
                    ),
                  ],
                ),
                Switch(
                  value: _isReminderEnabled,
                  activeThumbColor: primaryColor,
                  onChanged: (val) {
                    setState(() => _isReminderEnabled = val);
                    if (val) {
                      _checkPermission();
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l10n?.dailyJournalReminderDesc ??
                  'Notifikasi santai setiap malam untuk membantu membangun kebiasaan mencatat tanpa rasa bersalah.',
              style: RinariTypography.captionOf(context),
            ),
            const SizedBox(height: 12),

            // Multiple Reminders Chip Selector (only when multiple exist or in draft)
            if (allReminders.length > 1 || _isNewReminder) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ...allReminders.map((rem) {
                      final isSelected =
                          !_isNewReminder && rem.id == _currentReminderId;
                      final t = rem.time;
                      final timeStr =
                          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          selected: isSelected,
                          label: Text(
                            '$timeStr • ${rem.title}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected
                                  ? (isDark
                                      ? RinariColors.darkBackground
                                      : Colors.white)
                                  : RinariColors.textPrimaryOf(context),
                            ),
                          ),
                          selectedColor: primaryColor,
                          backgroundColor:
                              RinariColors.surfaceVariantOf(context),
                          onSelected: (_) => _selectReminder(rem),
                        ),
                      );
                    }),
                    ActionChip(
                      avatar: Icon(Icons.add, size: 14, color: primaryColor),
                      label: Text(
                        l10n?.addReminder ?? 'Tambah Pengingat',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: primaryColor,
                        ),
                      ),
                      backgroundColor:
                          RinariColors.surfaceVariantOf(context),
                      onPressed: _startNewReminder,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Content when Switch is ON
            if (_isReminderEnabled) ...[
              // Permission Banner
              if (!_hasPermission) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: RinariColors.warningLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: RinariColors.warning.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_off_outlined,
                        color: RinariColors.warning,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n?.reminderPermissionDesc ??
                              'Aktifkan izin notifikasi agar RINARI dapat mengingatkanmu mengisi jurnal keuangan tepat waktu.',
                          style: RinariTypography.captionOf(context),
                        ),
                      ),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: _openSettings,
                        child: Text(
                          l10n?.reminderPermissionSettingsButton ??
                              'Buka Pengaturan',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: RinariColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Custom Title Field
              TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: l10n?.reminderTitleLabel ?? 'Judul Pengingat',
                  hintText:
                      l10n?.reminderTitleHint ?? 'Contoh: Jurnal Malam',
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 8),

              // Custom Body Field
              TextField(
                controller: _bodyController,
                decoration: InputDecoration(
                  labelText: l10n?.reminderBodyLabel ?? 'Pesan Pengingat',
                  hintText: l10n?.reminderBodyHint ??
                      'Contoh: Sudah catat pengeluaran hari ini?',
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),

              // Time Picker Tap Row
              InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: RinariColors.surfaceVariantOf(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: RinariColors.borderOf(context)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n?.reminderTime ?? 'Waktu Pengingat',
                        style: RinariTypography.bodyMediumOf(context),
                      ),
                      Row(
                        children: [
                          Text(
                            '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                            style: RinariTypography.financialAmount.copyWith(
                              color: primaryColor,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.access_time,
                            size: 16,
                            color: RinariColors.textSecondaryOf(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Active Days Selection
              Text(
                l10n?.activeDays ?? 'Hari Aktif',
                style: RinariTypography.labelSmallOf(context),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _days.keys.map((day) {
                  final isSelected = _days[day] ?? false;
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _days[day] = !isSelected;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? primaryColor
                            : RinariColors.surfaceVariantOf(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          _getLocalizedDayName(day, l10n),
                          style: TextStyle(
                            color: isSelected
                                ? (isDark
                                    ? RinariColors.darkBackground
                                    : Colors.white)
                                : RinariColors.textPrimaryOf(context),
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),

              // Sound Selection Section with Chips
              Text(
                l10n?.reminderSoundSection ?? 'Pilihan Suara Notifikasi',
                style: RinariTypography.labelSmallOf(context),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    selected: _soundType == ReminderSoundType.custom,
                    avatar: Icon(
                      Icons.music_note,
                      size: 14,
                      color: _soundType == ReminderSoundType.custom
                          ? (isDark
                              ? RinariColors.darkBackground
                              : Colors.white)
                          : primaryColor,
                    ),
                    label: Text(
                      l10n?.reminderSoundCustom ?? 'Melodi Khas RINARI',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: _soundType == ReminderSoundType.custom
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _soundType == ReminderSoundType.custom
                            ? (isDark
                                ? RinariColors.darkBackground
                                : Colors.white)
                            : RinariColors.textPrimaryOf(context),
                      ),
                    ),
                    selectedColor: primaryColor,
                    backgroundColor: RinariColors.surfaceVariantOf(context),
                    onSelected: (_) =>
                        setState(() => _soundType = ReminderSoundType.custom),
                  ),
                  ChoiceChip(
                    selected: _soundType == ReminderSoundType.defaultSound,
                    avatar: Icon(
                      Icons.notifications_active,
                      size: 14,
                      color: _soundType == ReminderSoundType.defaultSound
                          ? (isDark
                              ? RinariColors.darkBackground
                              : Colors.white)
                          : primaryColor,
                    ),
                    label: Text(
                      l10n?.reminderSoundDefault ?? 'Bawaan Sistem',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: _soundType == ReminderSoundType.defaultSound
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _soundType == ReminderSoundType.defaultSound
                            ? (isDark
                                ? RinariColors.darkBackground
                                : Colors.white)
                            : RinariColors.textPrimaryOf(context),
                      ),
                    ),
                    selectedColor: primaryColor,
                    backgroundColor: RinariColors.surfaceVariantOf(context),
                    onSelected: (_) => setState(
                        () => _soundType = ReminderSoundType.defaultSound),
                  ),
                  ChoiceChip(
                    selected: _soundType == ReminderSoundType.silent,
                    avatar: Icon(
                      Icons.volume_off,
                      size: 14,
                      color: _soundType == ReminderSoundType.silent
                          ? (isDark
                              ? RinariColors.darkBackground
                              : Colors.white)
                          : RinariColors.textSecondaryOf(context),
                    ),
                    label: Text(
                      l10n?.reminderSoundSilent ?? 'Hening',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: _soundType == ReminderSoundType.silent
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _soundType == ReminderSoundType.silent
                            ? (isDark
                                ? RinariColors.darkBackground
                                : Colors.white)
                            : RinariColors.textPrimaryOf(context),
                      ),
                    ),
                    selectedColor: primaryColor,
                    backgroundColor: RinariColors.surfaceVariantOf(context),
                    onSelected: (_) =>
                        setState(() => _soundType = ReminderSoundType.silent),
                  ),
                ],
              ),

              // Delete button if multiple reminders exist and not in draft mode
              if (allReminders.length > 1 && !_isNewReminder) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: RinariColors.expense,
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: Text(
                      l10n?.deleteReminder ?? 'Hapus Pengingat Ini',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: _deleteCurrentReminder,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),

            // Save Action Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveReminder,
                child: Text(l10n?.saveReminder ?? 'Simpan Pengingat'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
