import 'category_item.dart';
export 'category_item.dart' show TransactionType;

class TransactionItem {
  final String id;
  final String description;
  final double amount; // 0.0 jika bertipe note
  final TransactionType type;
  final String categoryId;
  final String walletId;
  final String journalId;
  final DateTime timestamp;
  final String? rawInputText;
  final bool isNote;

  const TransactionItem({
    required this.id,
    required this.description,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.walletId,
    required this.journalId,
    required this.timestamp,
    this.rawInputText,
    this.isNote = false,
  });

  TransactionItem copyWith({
    String? id,
    String? description,
    double? amount,
    TransactionType? type,
    String? categoryId,
    String? walletId,
    String? journalId,
    DateTime? timestamp,
    String? rawInputText,
    bool? isNote,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      walletId: walletId ?? this.walletId,
      journalId: journalId ?? this.journalId,
      timestamp: timestamp ?? this.timestamp,
      rawInputText: rawInputText ?? this.rawInputText,
      isNote: isNote ?? this.isNote,
    );
  }
}
