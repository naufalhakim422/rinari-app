import 'package:flutter/material.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';

class ReminderSettingSheet extends StatefulWidget {
  final RinariState state;

  const ReminderSettingSheet({super.key, required this.state});

  @override
  State<ReminderSettingSheet> createState() => _ReminderSettingSheetState();
}

class _ReminderSettingSheetState extends State<ReminderSettingSheet> {
  late bool _isReminderEnabled;
  late TimeOfDay _selectedTime;
  late Map<String, bool> _days;

  @override
  void initState() {
    super.initState();
    _isReminderEnabled = widget.state.isReminderEnabled;
    _selectedTime = widget.state.reminderTime;
    _days = Map<String, bool>.from(widget.state.reminderDays);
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

  void _saveReminder() {
    widget.state.updateReminderSettings(
      isEnabled: _isReminderEnabled,
      time: _selectedTime,
      days: _days,
    );
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pengaturan pengingat berhasil disimpan'),
        backgroundColor: RinariColors.brandPrimary,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? RinariColors.emerald : RinariColors.brandPrimary;

    return Container(
      decoration: BoxDecoration(
        color: RinariColors.surfaceOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 16,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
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
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.alarm, color: primaryColor, size: 22),
                    const SizedBox(width: 8),
                    Text('Pengingat Jurnal Harian', style: RinariTypography.titleLargeOf(context)),
                  ],
                ),
                Switch(
                  value: _isReminderEnabled,
                  activeColor: primaryColor,
                  onChanged: (val) => setState(() => _isReminderEnabled = val),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Notifikasi santai setiap malam untuk membantu membangun kebiasaan mencatat tanpa rasa bersalah.',
              style: RinariTypography.bodyMediumOf(context),
            ),
            const SizedBox(height: 16),

            if (_isReminderEnabled) ...[
              InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: RinariColors.surfaceVariantOf(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: RinariColors.borderOf(context)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Waktu Pengingat', style: RinariTypography.bodyLargeOf(context)),
                      Row(
                        children: [
                          Text(
                            '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                            style: RinariTypography.financialAmount.copyWith(
                              color: primaryColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(Icons.access_time, size: 18, color: RinariColors.textSecondaryOf(context)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text('Hari Aktif', style: RinariTypography.labelSmallOf(context)),
              const SizedBox(height: 8),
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
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isSelected ? primaryColor : RinariColors.surfaceVariantOf(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          day,
                          style: TextStyle(
                            color: isSelected
                                ? (isDark ? RinariColors.darkBackground : Colors.white)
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
            ],
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveReminder,
                child: const Text('Simpan Pengingat'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
