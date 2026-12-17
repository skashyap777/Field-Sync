import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class VisitsHeader extends StatelessWidget {
  const VisitsHeader({
    super.key,
    required this.date,
    required this.isToday,
    required this.onSelectDate,
    required this.onToday,
    required this.total,
    required this.synced,
  });

  final DateTime date;
  final bool isToday;
  final VoidCallback onSelectDate;
  final VoidCallback onToday;
  final int total;
  final int synced;

  @override
  Widget build(BuildContext context) {
    final dateLabel = MaterialLocalizations.of(context).formatFullDate(date);
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: accentGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: brandIndigo,
                          borderRadius: BorderRadius.all(Radius.circular(7)),
                        ),
                        child: Image.asset(
                          'assets/brand/field_sync_mark.png',
                          excludeFromSemantics: true,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Field Sync',
                        style: appText(
                          14,
                          color: Colors.white,
                          weight: FontWeight.w700,
                          spacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: Text(
                      isToday ? "Today's Visits" : 'Visits',
                      style: appText(
                        32,
                        color: Colors.white,
                        weight: FontWeight.w700,
                        spacing: -1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Tooltip(
                        message: 'Filter by date',
                        child: TextButton(
                          onPressed: onSelectDate,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: const Color(0x20FFFFFF),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  dateLabel,
                                  style: appText(
                                    13,
                                    color: Colors.white,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!isToday)
                        TextButton(
                          onPressed: onToday,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Today'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Stat(label: 'Total', count: total),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(label: 'Synced', count: synced),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(label: 'Pending', count: total - synced),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0x20FFFFFF),
      border: Border.all(color: const Color(0x30FFFFFF)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Semantics(
      label: '$label, $count',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: appText(
              12,
              weight: FontWeight.w500,
              color: const Color(0xFFF2EDFF),
              spacing: 0.1,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: motion(context, 180),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: animation.drive(
                  Tween(begin: const Offset(0, 0.14), end: Offset.zero),
                ),
                child: child,
              ),
            ),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerLeft,
              children: [...previous, ?current],
            ),
            child: Text(
              '$count',
              key: ValueKey(count),
              style: appText(
                22,
                weight: FontWeight.w700,
                color: Colors.white,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    ),
  );
}
