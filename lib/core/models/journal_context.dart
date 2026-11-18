import 'package:flutter/material.dart';

class JournalContext {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final bool isDefault;

  const JournalContext({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    this.isDefault = false,
  });

  static const List<JournalContext> defaultJournals = [
    JournalContext(
      id: 'personal',
      name: 'Pribadi',
      description: 'Pengeluaran harian dan keuangan keluarga',
      icon: Icons.person_outline,
      isDefault: true,
    ),
    JournalContext(
      id: 'business',
      name: 'Studio Freelance',
      description: 'Operasional proyek freelance dan langganan software',
      icon: Icons.business_center_outlined,
      isDefault: false,
    ),
    JournalContext(
      id: 'vacation',
      name: 'Liburan Bali',
      description: 'Anggaran terisolasi liburan akhir tahun',
      icon: Icons.flight_takeoff_outlined,
      isDefault: false,
    ),
  ];
}
