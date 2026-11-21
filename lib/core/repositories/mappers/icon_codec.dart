import 'package:flutter/material.dart';

/// Helper serializer dan deserializer bidirectional untuk IconData <-> String code
class IconCodec {
  static const Map<String, IconData> _codeToIcon = {
    // Categories
    'restaurant': Icons.restaurant_outlined,
    'directions_car': Icons.directions_car_outlined,
    'shopping_bag': Icons.shopping_bag_outlined,
    'receipt_long': Icons.receipt_long_outlined,
    'favorite_border': Icons.favorite_border_outlined,
    'medical_services': Icons.medical_services_outlined,
    'movie': Icons.movie_outlined,
    'school': Icons.school_outlined,
    'home': Icons.home_outlined,
    'more_horiz': Icons.more_horiz_outlined,
    'payments': Icons.payments_outlined,
    'work': Icons.work_outline,
    'laptop_mac': Icons.work_outline,
    'storefront': Icons.storefront_outlined,
    'trending_up': Icons.trending_up_outlined,
    'card_giftcard': Icons.card_giftcard_outlined,
    'attach_money': Icons.attach_money_outlined,
    'edit_note': Icons.edit_note_outlined,
    'category': Icons.category_outlined,

    // Journals
    'person': Icons.person_outline,
    'business_center': Icons.business_center_outlined,
    'flight_takeoff': Icons.flight_takeoff_outlined,
    'book': Icons.book_outlined,

    // Wallets
    'account_balance_wallet': Icons.account_balance_wallet_outlined,
    'account_balance': Icons.account_balance_outlined,
    'phone_android': Icons.phone_android_outlined,
    'savings': Icons.savings_outlined,
  };

  static IconData decode(String code, {IconData fallback = Icons.category_outlined}) {
    return _codeToIcon[code] ?? fallback;
  }

  static String encode(IconData icon) {
    for (final entry in _codeToIcon.entries) {
      if (entry.value.codePoint == icon.codePoint) {
        return entry.key;
      }
    }
    return 'category';
  }
}
