import 'package:flutter/material.dart';

enum WalletType { cash, bank, ewallet, savings }

class Wallet {
  final String id;
  final String name;
  final WalletType type;
  final double balance;
  final String currency;
  final bool isArchived;

  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.currency = 'IDR',
    this.isArchived = false,
  });

  IconData get icon {
    switch (type) {
      case WalletType.cash:
        return Icons.account_balance_wallet_outlined;
      case WalletType.bank:
        return Icons.account_balance_outlined;
      case WalletType.ewallet:
        return Icons.phone_android_outlined;
      case WalletType.savings:
        return Icons.savings_outlined;
    }
  }

  String get typeLabel {
    switch (type) {
      case WalletType.cash:
        return 'Kas Tunai';
      case WalletType.bank:
        return 'Rekening Bank';
      case WalletType.ewallet:
        return 'Dompet Digital';
      case WalletType.savings:
        return 'Tabungan Khusus';
    }
  }

  Wallet copyWith({
    String? id,
    String? name,
    WalletType? type,
    double? balance,
    String? currency,
    bool? isArchived,
  }) {
    return Wallet(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      currency: currency ?? this.currency,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}
