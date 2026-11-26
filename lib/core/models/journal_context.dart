import 'package:flutter/material.dart';

class JournalContext {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final bool isDefault;
  final bool isArchived;
  final DateTime? archivedAt;

  const JournalContext({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    this.isDefault = false,
    this.isArchived = false,
    this.archivedAt,
  });

  JournalContext copyWith({
    String? id,
    String? name,
    String? description,
    IconData? icon,
    bool? isDefault,
    bool? isArchived,
    DateTime? archivedAt,
  }) {
    return JournalContext(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      isDefault: isDefault ?? this.isDefault,
      isArchived: isArchived ?? this.isArchived,
      archivedAt: archivedAt ?? this.archivedAt,
    );
  }

  static const defaultInitialJournal = JournalContext(
    id: 'journal_default',
    name: 'Personal',
    description: 'Jurnal Keuangan Pribadi Default',
    icon: Icons.person_outline,
    isDefault: true,
  );

  static const List<JournalContext> defaultJournals = [
    defaultInitialJournal,
  ];
}
