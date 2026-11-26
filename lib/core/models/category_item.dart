import 'package:flutter/material.dart';

enum TransactionType { expense, income, note }

class CategoryItem {
  final String id;
  final String journalId;
  final String name;
  final IconData icon;
  final TransactionType type;

  const CategoryItem({
    required this.id,
    this.journalId = 'journal_default',
    required this.name,
    required this.icon,
    required this.type,
  });

  CategoryItem copyWith({
    String? id,
    String? journalId,
    String? name,
    IconData? icon,
    TransactionType? type,
  }) {
    return CategoryItem(
      id: id ?? this.id,
      journalId: journalId ?? this.journalId,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      type: type ?? this.type,
    );
  }

  // Kategori Default Sistem
  static const List<CategoryItem> defaultCategories = [
    // Expenses
    CategoryItem(id: 'food', name: 'Makanan & Minuman', icon: Icons.restaurant_outlined, type: TransactionType.expense),
    CategoryItem(id: 'transport', name: 'Transportasi', icon: Icons.directions_car_outlined, type: TransactionType.expense),
    CategoryItem(id: 'shopping', name: 'Belanja', icon: Icons.shopping_bag_outlined, type: TransactionType.expense),
    CategoryItem(id: 'bills', name: 'Tagihan & Utilitas', icon: Icons.receipt_long_outlined, type: TransactionType.expense),
    CategoryItem(id: 'health', name: 'Kesehatan', icon: Icons.favorite_border_outlined, type: TransactionType.expense),
    CategoryItem(id: 'entertainment', name: 'Hiburan', icon: Icons.movie_outlined, type: TransactionType.expense),
    CategoryItem(id: 'education', name: 'Pendidikan', icon: Icons.school_outlined, type: TransactionType.expense),
    CategoryItem(id: 'housing', name: 'Tempat Tinggal', icon: Icons.home_outlined, type: TransactionType.expense),
    CategoryItem(id: 'other_expense', name: 'Lain-lain', icon: Icons.more_horiz_outlined, type: TransactionType.expense),

    // Incomes
    CategoryItem(id: 'salary', name: 'Gaji Bulanan', icon: Icons.payments_outlined, type: TransactionType.income),
    CategoryItem(id: 'freelance', name: 'Freelance & Proyek', icon: Icons.work_outline, type: TransactionType.income),
    CategoryItem(id: 'business', name: 'Hasil Usaha', icon: Icons.storefront_outlined, type: TransactionType.income),
    CategoryItem(id: 'investment', name: 'Investasi & Bunga', icon: Icons.trending_up_outlined, type: TransactionType.income),
    CategoryItem(id: 'gift', name: 'Hadiah / Transfer', icon: Icons.card_giftcard_outlined, type: TransactionType.income),
    CategoryItem(id: 'other_income', name: 'Pemasukan Lain', icon: Icons.attach_money_outlined, type: TransactionType.income),
  ];

  static CategoryItem getById(String id) {
    return defaultCategories.firstWhere(
      (cat) => cat.id == id,
      orElse: () => const CategoryItem(
        id: 'other',
        name: 'Umum',
        icon: Icons.category_outlined,
        type: TransactionType.expense,
      ),
    );
  }
}
