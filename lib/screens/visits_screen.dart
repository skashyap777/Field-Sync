import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/visit.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_visits.dart';
import '../widgets/log_visit_button.dart';
import '../widgets/visit_card.dart';
import '../widgets/visit_date_picker.dart';
import '../widgets/visits_header.dart';
import 'log_visit_screen.dart';

class VisitsScreen extends StatefulWidget {
  const VisitsScreen({super.key});

  @override
  State<VisitsScreen> createState() => _VisitsScreenState();
}

class _VisitsScreenState extends State<VisitsScreen> {
  DateTime _today = DateTime.now();
  DateTime? _filterDate;
  Timer? _midnight;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _updateDate);
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final tomorrow = DateTime(_today.year, _today.month, _today.day + 1);
    _midnight = Timer(tomorrow.difference(DateTime.now()), _updateDate);
  }

  void _updateDate() {
    setState(() => _today = DateTime.now());
    _scheduleMidnight();
  }

  void _setDateFilter(DateTime? date) {
    setState(() {
      _today = DateTime.now();
      _filterDate = DateUtils.isSameDay(date, _today) ? null : date;
    });
    _scheduleMidnight();
  }

  Future<void> _pickDateFilter() async {
    final date = await pickVisitDate(context, _filterDate ?? _today);
    if (mounted && date != null) _setDateFilter(date);
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _openForm() async {
    final savedDate = await Navigator.of(context).push<DateTime>(
      PageRouteBuilder<DateTime>(
        transitionDuration: motion(context, 260),
        reverseTransitionDuration: motion(context, 200),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const LogVisitScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final slide = animation.drive(
            Tween(
              begin: const Offset(0, 0.045),
              end: Offset.zero,
            ).chain(CurveTween(curve: Curves.easeOutCubic)),
          );
          return FadeTransition(
            opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
            child: SlideTransition(position: slide, child: child),
          );
        },
      ),
    );
    if (!mounted || savedDate == null) return;
    _setDateFilter(DateUtils.dateOnly(savedDate));
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: Color(0xFFA7F3D0),
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(child: Text('Visit saved — will sync when online')),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<SyncService>();
    final selectedDate = _filterDate ?? _today;
    final isToday = DateUtils.isSameDay(selectedDate, _today);
    final visits = service.visitsOn(selectedDate);
    final synced = visits
        .where((visit) => visit.syncStatus == SyncStatus.synced)
        .length;
    final safeSides = MediaQuery.viewPaddingOf(context);
    final horizontal =
        (MediaQuery.sizeOf(context).width - 680).clamp(0.0, double.infinity) /
        2;
    final contentPadding = EdgeInsets.fromLTRB(
      20 + horizontal + safeSides.left,
      0,
      20 + horizontal + safeSides.right,
      0,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        floatingActionButton: Padding(
          padding: EdgeInsets.only(right: 4 + horizontal, bottom: 4),
          child: LogVisitButton(onPressed: _openForm),
        ),
        body: RefreshIndicator(
          onRefresh: service.sync,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle.light.copyWith(
                    statusBarColor: Colors.transparent,
                  ),
                  child: VisitsHeader(
                    date: selectedDate,
                    isToday: isToday,
                    onSelectDate: _pickDateFilter,
                    onToday: () => _setDateFilter(null),
                    total: visits.length,
                    synced: synced,
                  ),
                ),
              ),
              SliverPadding(
                padding: contentPadding.copyWith(top: 16, bottom: 12),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Visit log',
                            style: appText(
                              20,
                              weight: FontWeight.w700,
                              spacing: -0.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(child: _SyncAction(service: service)),
                    ],
                  ),
                ),
              ),
              if (service.error case final message?)
                SliverPadding(
                  padding: contentPadding.copyWith(bottom: 16),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      message,
                      style: appText(14, color: const Color(0xFF991B1B)),
                    ),
                  ),
                ),
              if (service.isLoading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (visits.isEmpty && service.error == null)
                SliverPadding(
                  padding: contentPadding,
                  sliver: SliverToBoxAdapter(
                    child: EmptyVisits(isToday: isToday),
                  ),
                )
              else
                SliverPadding(
                  padding: contentPadding,
                  sliver: SliverList.builder(
                    itemCount: visits.length,
                    findChildIndexCallback: (key) {
                      final index = visits.indexWhere(
                        (visit) => visit.id == (key as ValueKey<String>).value,
                      );
                      return index == -1 ? null : index;
                    },
                    itemBuilder: (context, index) {
                      final visit = visits[index];
                      return Padding(
                        key: ValueKey(visit.id),
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _VisitEntrance(
                          index: index,
                          child: VisitCard(visit: visit),
                        ),
                      );
                    },
                  ),
                ),
              SliverToBoxAdapter(
                child: SizedBox(height: 96 + safeSides.bottom),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncAction extends StatelessWidget {
  const _SyncAction({required this.service});

  final SyncService service;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: TextButton(
      onPressed: service.isSyncing ? null : service.sync,
      style: TextButton.styleFrom(
        backgroundColor: const Color(0xFFEEEDFF),
        disabledBackgroundColor: const Color(0xFFEEEDFF),
        foregroundColor: primary,
        disabledForegroundColor: primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (service.isSyncing)
            const SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 1.5),
            )
          else
            const Icon(Icons.sync_rounded, size: 16),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              '${service.isSyncing ? 'Syncing' : 'Sync now'} (${service.pendingCount})',
              style: appText(12, weight: FontWeight.w700, color: primary),
            ),
          ),
        ],
      ),
    ),
  );
}

class _VisitEntrance extends StatelessWidget {
  const _VisitEntrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    const motionMs = 220;
    final delay = index.clamp(0, 5) * 24;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: motionMs + delay),
      curve: Interval(
        delay / (motionMs + delay),
        1,
        curve: Curves.easeOutCubic,
      ),
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}
