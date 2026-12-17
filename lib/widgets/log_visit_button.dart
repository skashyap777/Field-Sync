import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class LogVisitButton extends StatefulWidget {
  const LogVisitButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<LogVisitButton> createState() => _LogVisitButtonState();
}

class _LogVisitButtonState extends State<LogVisitButton>
    with SingleTickerProviderStateMixin {
  late final _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
  );
  late final _scale = _press.drive(
    TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 0.86,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 0.86,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 60,
      ),
    ]),
  );

  Future<void> _activate() async {
    if (_press.isAnimating) return;
    if (!MediaQuery.disableAnimationsOf(context)) {
      try {
        await _press.forward(from: 0).orCancel;
      } on TickerCanceled {
        return;
      }
    }
    if (mounted) widget.onPressed();
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _scale,
    child: FloatingActionButton(
      onPressed: _activate,
      tooltip: 'Log visit',
      backgroundColor: primary,
      foregroundColor: Colors.white,
      elevation: 3,
      shape: const CircleBorder(),
      child: const Icon(Icons.add_rounded, size: 28),
    ),
  );
}
