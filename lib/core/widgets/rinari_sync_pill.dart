import 'package:flutter/material.dart';
import '../state/rinari_state.dart';

class RinariSyncPill extends StatelessWidget {
  final SyncStatus status;
  final VoidCallback onTap;

  const RinariSyncPill({
    super.key,
    required this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: status.color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: status.color.withOpacity(0.25),
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              status.icon,
              size: 13,
              color: status.color,
            ),
            const SizedBox(width: 5),
            Text(
              status.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: status.color,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
