import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class EmptyVisits extends StatelessWidget {
  const EmptyVisits({super.key, required this.isToday});

  final bool isToday;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: surfaceBorder),
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [cardShadow],
    ),
    child: Column(
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xFFEEEDFF),
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          child: SizedBox.square(
            dimension: 60,
            child: Icon(Icons.assignment_outlined, size: 28, color: primary),
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            isToday ? 'No visits yet' : 'No visits on this date',
            style: appText(20, weight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 252),
          child: Text(
            isToday
                ? 'Log your first shop visit — it works without signal too.'
                : 'Choose another date or log a visit for this day.',
            textAlign: TextAlign.center,
            style: appText(14, color: muted, height: 1.5),
          ),
        ),
      ],
    ),
  );
}
