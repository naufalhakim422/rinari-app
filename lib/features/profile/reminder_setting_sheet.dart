import 'package:flutter/material.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';

class ReminderSettingSheet extends StatefulWidget {
  const ReminderSettingSheet({super.key});

  @override
  State<ReminderSettingSheet> createState() => _ReminderSettingSheetState();
}

class _ReminderSettingSheetState extends State<ReminderSettingSheet> {
  bool _isReminderEnabled = true;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 20, minute: 0);

  final Map<String, bool> _days = {
    'Sen': true,
    'Sel': true,
    'Rab': true,
    'Kam': true,
    'Jum': true,
    'Sab': true,
    'Min': true,
  };

  void _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: RinariColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 16,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: RinariColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Pengingat Jurnal Harian', style: RinariTypography.titleLarge),
              Switch(
                value: _isReminderEnabled,
                activeColor: RinariColors.brandPrimary,
                onChanged: (val) => setState(() => _isReminderEnabled = val),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Notifikasi santai setiap malam untuk membantu membangun kebiasaan mencatat tanpa rasa bersalah.',
            style: RinariTypography.bodyMedium,
          ),
          const SizedBox(height: 16),

          if (_isReminderEnabled) ...[
            InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: RinariColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: RinariColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Waktu Pengingat', style: RinariTypography.bodyLarge),
                    Row(
                      children: [
                        Text(
                          '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                          style: RinariTypography.financialAmount.copyWith(
                            color: RinariColors.brandPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.access_time, size: 18, color: RinariColors.textSecondary),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text('Hari Aktif', style: RinariTypography.labelSmall),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: _days.keys.map((day) {
                final isSelected = _days[day]!;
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
                      color: isSelected ? RinariColors.brandPrimary : RinariColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        day,
                        style: TextStyle(
                          color: isSelected ? Colors.white : RinariColors.textPrimary,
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
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pengaturan pengingat berhasil disimpan'),
                    backgroundColor: RinariColors.brandPrimary,
                  ),
                );
              },
              child: const Text('Simpan Pengingat'),
            ),
          ),
        ],
      ),
    );
  }
}
