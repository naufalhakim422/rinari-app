import 'package:flutter/material.dart';
import 'rinari_colors.dart';

/// RINARI Design System Typography Hierarchy
/// Font: System Sans-Serif bersih, modern, mudah dibaca.
class RinariTypography {
  static const TextStyle display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: RinariColors.lightPrimaryInk, // #18181B
    letterSpacing: -0.6,
    height: 1.25,
  );

  static const TextStyle titleLarge = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: RinariColors.lightPrimaryInk, // #18181B
    letterSpacing: -0.3,
    height: 1.3,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: RinariColors.lightPrimaryInk, // #18181B
    height: 1.35,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: RinariColors.lightPrimaryInk, // #18181B
    height: 1.45,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: RinariColors.lightSecondaryInk, // #71717A
    height: 1.35,
  );

  static const TextStyle labelMedium = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: RinariColors.lightSecondaryInk, // #71717A
    letterSpacing: 0.1,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: RinariColors.lightSecondaryInk, // #71717A
    letterSpacing: 0.2,
  );

  static const TextStyle financialAmount = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  // === Dynamic Context-Aware Typography Resolvers ===
  static TextStyle displayOf(BuildContext context) =>
      display.copyWith(color: RinariColors.textPrimaryOf(context));

  static TextStyle titleLargeOf(BuildContext context) =>
      titleLarge.copyWith(color: RinariColors.textPrimaryOf(context));

  static TextStyle titleMediumOf(BuildContext context) =>
      titleMedium.copyWith(color: RinariColors.textPrimaryOf(context));

  static TextStyle bodyLargeOf(BuildContext context) =>
      bodyLarge.copyWith(color: RinariColors.textPrimaryOf(context));

  static TextStyle bodyMediumOf(BuildContext context) =>
      bodyMedium.copyWith(color: RinariColors.textSecondaryOf(context));

  static TextStyle labelMediumOf(BuildContext context) =>
      labelMedium.copyWith(color: RinariColors.textSecondaryOf(context));

  static TextStyle labelSmallOf(BuildContext context) =>
      labelSmall.copyWith(color: RinariColors.textSecondaryOf(context));

  static TextStyle captionOf(BuildContext context) =>
      labelSmall.copyWith(color: RinariColors.textSecondaryOf(context));
}
