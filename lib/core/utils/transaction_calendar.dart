import 'package:timezone/timezone.dart' as tz;
import '../models/transaction_item.dart';

/// Deterministic creation-time wall-clock calendar projection for [tx].
///
/// When [TransactionItem.timezoneOffsetMinutes] is recorded, projects `tx.timestamp`
/// using that exact offset (returning UTC-tagged date components that reflect
/// the original wall-clock date/time safely regardless of device travel or CI runner OS).
/// Legacy items without an offset fall back cleanly to local time if `isUtc` is true.
DateTime effectiveWallClockDateTime(TransactionItem tx) => tx.wallClockDateTime;

/// Formats a signed offset in minutes (`-720..840`) as `Offset±HH:MM`
/// (e.g. `Offset+08:00`, `Offset+07:00`, `Offset-05:00`).
String formatOffsetTimezoneName(int offsetMinutes) {
  final int clamped = offsetMinutes.clamp(-720, 840);
  final String sign = clamped >= 0 ? '+' : '-';
  final int absMin = clamped.abs();
  final String hh = (absMin ~/ 60).toString().padLeft(2, '0');
  final String mm = (absMin % 60).toString().padLeft(2, '0');
  return 'Offset$sign$hh:$mm';
}

/// Resolves an initialized IANA timezone name matching [offsetMinutes] when
/// available, falling back deterministically to `Offset±HH:MM` without
/// fabricating an IANA zone or hardcoding `'Asia/Jakarta'`.
String resolveDeviceTimezoneName({
  int? offsetMinutes,
  DateTime? referenceNow,
}) {
  final int resolvedOffset = (offsetMinutes ??
          (referenceNow ?? DateTime.now()).timeZoneOffset.inMinutes)
      .clamp(-720, 840);
  try {
    final loc = tz.local;
    final int tzOffsetMin = loc.currentTimeZone.offset.inMinutes;
    if (tzOffsetMin == resolvedOffset &&
        (loc.name != 'UTC' || resolvedOffset == 0)) {
      return loc.name;
    }
  } catch (_) {
    // Ignore when tz database is not initialized in unit tests.
  }
  return formatOffsetTimezoneName(resolvedOffset);
}

/// Validates epoch bounds against SQLite `chk_tx_timestamp_epoch` (`2024-01-01..2050-01-01 UTC`).
const int kMinSupportedTransactionEpochMs = 1704067200000;
const int kMaxSupportedTransactionEpochMs = 2524608000000;

bool isEpochWithinSupportedTransactionRange(int epochMs) =>
    epochMs >= kMinSupportedTransactionEpochMs &&
    epochMs <= kMaxSupportedTransactionEpochMs;
