import 'package:flutter/material.dart';

import '../models/visit.dart';
import '../theme/app_theme.dart';

IconData outcomeIcon(VisitOutcome outcome) => switch (outcome) {
  VisitOutcome.visited => Icons.check_circle_outline_rounded,
  VisitOutcome.orderPlaced => Icons.shopping_bag_outlined,
  VisitOutcome.closed => Icons.cancel_outlined,
  VisitOutcome.noStock => Icons.inventory_2_outlined,
  VisitOutcome.followUp => Icons.schedule_rounded,
};

class VisitCard extends StatelessWidget {
  const VisitCard({super.key, required this.visit});

  final Visit visit;

  static const _tints = [
    (Color(0xFFECEBFF), Color(0xFF5145CD)),
    (Color(0xFFE0F2FE), Color(0xFF075985)),
    (Color(0xFFFCE7F3), Color(0xFF9D174D)),
    (Color(0xFFDCFCE7), Color(0xFF166534)),
    (Color(0xFFFFEDD5), Color(0xFF9A3412)),
  ];

  @override
  Widget build(BuildContext context) {
    final shop = visit.shopName;
    final tintIndex = shop.toLowerCase().codeUnits.fold(
      0,
      (sum, code) => (sum * 31 + code) % _tints.length,
    );
    final (avatarFill, avatarInk) = _tints[tintIndex];
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(visit.createdAt),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: surfaceBorder),
        boxShadow: const [cardShadow],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: avatarFill,
                borderRadius: BorderRadius.circular(8),
              ),
              child: FittedBox(
                child: Text(
                  shop.characters.first.toUpperCase(),
                  style: appText(16, weight: FontWeight.w700, color: avatarInk),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shop,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: appText(16, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: inputFill,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            outcomeIcon(visit.outcome),
                            size: 13,
                            color: muted,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              visit.outcome.label,
                              style: appText(13, color: muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(time, style: appText(13, color: muted)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _StatusPill(visit: visit),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final status = visit.syncStatus;
    final duration = motion(context, 260);
    final (label, fill, foreground, icon) = switch (status) {
      SyncStatus.pending => (
        'Pending',
        const Color(0xFFFEF3C7),
        const Color(0xFF92400E),
        Icons.circle,
      ),
      SyncStatus.syncing => (
        'Syncing',
        const Color(0xFFDBEAFE),
        const Color(0xFF1D4ED8),
        null,
      ),
      SyncStatus.synced => (
        'Synced',
        const Color(0xFFD1FAE5),
        const Color(0xFF065F46),
        Icons.check_rounded,
      ),
      SyncStatus.failed => (
        'Failed · ${visit.retryCount}',
        const Color(0xFFFEE2E2),
        const Color(0xFF991B1B),
        Icons.circle,
      ),
    };
    return Semantics(
      label: status == SyncStatus.failed
          ? 'Failed, retry count ${visit.retryCount}'
          : label,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon == null)
              SizedBox.square(
                dimension: 10,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: foreground,
                ),
              )
            else
              Icon(
                icon,
                color: foreground,
                size: icon == Icons.circle ? 6 : 12,
              ),
            const SizedBox(width: 4),
            AnimatedDefaultTextStyle(
              duration: duration,
              style: appText(
                11,
                color: foreground,
                weight: FontWeight.w600,
                spacing: 0.1,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
