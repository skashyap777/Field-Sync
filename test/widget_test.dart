import 'dart:async';

import 'package:field_sync/db/visit_database.dart';
import 'package:field_sync/main.dart';
import 'package:field_sync/models/visit.dart';
import 'package:field_sync/services/fake_sync_api.dart';
import 'package:field_sync/services/sync_service.dart';
import 'package:field_sync/widgets/log_visit_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('A local save returns before upload and supports retry', (
    tester,
  ) async {
    final database = _TestDatabase();
    final api = _ControlledApi();
    final service = SyncService(database, api);
    addTearDown(service.dispose);
    await service.sync();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: service, child: const FieldSyncApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('No visits yet'), findsOneWidget);

    final logButton = find.byTooltip('Log visit');
    expect(find.text('Log visit'), findsNothing);
    expect(
      tester
          .widget<FloatingActionButton>(find.byType(FloatingActionButton))
          .shape,
      isA<CircleBorder>(),
    );
    await tester.tap(logButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final press = tester.widget<ScaleTransition>(
      find.descendant(
        of: find.byType(LogVisitButton),
        matching: find.byType(ScaleTransition),
      ),
    );
    expect(press.scale.value, lessThan(1));
    expect(find.text('Log a visit'), findsNothing);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a shop name'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      '  River Market  ',
    );
    final order = find.text('Order placed');
    final note = find.byType(TextFormField).last;
    await tester.ensureVisible(order);
    await tester.tap(order);
    await tester.ensureVisible(note);
    await tester.enterText(note, '  Four cases  ');
    await tester.tap(find.text('Save visit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('River Market'), findsOneWidget);
    expect(find.text('Visit saved — will sync when online'), findsOneWidget);
    expect(database.insertedStatus, SyncStatus.pending);
    expect(database.visits.single.outcome, VisitOutcome.orderPlaced);
    expect(database.visits.single.note, 'Four cases');
    expect(find.text('Syncing'), findsOneWidget);

    api.upload.completeError(StateError('Offline in test'));
    await tester.pumpAndSettle();
    expect(find.text('Failed · 1'), findsOneWidget);
    expect(database.visits.single.retryCount, 1);

    await tester.tap(find.text('Sync now (1)'));
    await tester.pump();
    api.upload.complete();
    await tester.pumpAndSettle();
    expect(database.visits.single.syncStatus, SyncStatus.synced);
    expect(find.text('Sync now (0)'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Filters visits and saves a visit at the selected date and time',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final today = DateTime.now();
      final customDate = DateTime(today.year, today.month - 1, 15, 10, 25);
      final database = _TestDatabase()
        ..visits.addAll([
          Visit(
            id: 'today',
            shopName: 'Today Shop',
            outcome: VisitOutcome.visited,
            createdAt: today,
            syncStatus: SyncStatus.synced,
          ),
          Visit(
            id: 'afternoon',
            shopName: 'Afternoon Shop',
            outcome: VisitOutcome.visited,
            createdAt: customDate.copyWith(hour: 15),
            syncStatus: SyncStatus.synced,
          ),
        ]);
      final api = _ControlledApi();
      final service = SyncService(database, api);
      addTearDown(service.dispose);
      await service.sync();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: service,
          child: const FieldSyncApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Today Shop'), findsOneWidget);
      expect(find.text('Afternoon Shop'), findsNothing);

      await tester.tap(find.byTooltip('Filter by date'));
      await _choosePreviousMonthDate(tester);
      expect(find.text('Today Shop'), findsNothing);
      expect(find.text('Afternoon Shop'), findsOneWidget);

      await tester.tap(find.byTooltip('Log visit'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Select visit date'));
      await _choosePreviousMonthDate(tester);
      await tester.tap(find.byTooltip('Select visit time'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch to text input mode'));
      await tester.pumpAndSettle();
      final timeInputs = find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(timeInputs.at(0), '10');
      await tester.enterText(timeInputs.at(1), '25');
      await tester.tap(find.text('AM'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Morning Shop');
      await tester.tap(find.text('Save visit'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(database.visits.last.createdAt, customDate);
      final morning = find.text('Morning Shop');
      expect(morning, findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Afternoon Shop')).dy,
        lessThan(tester.getTopLeft(morning).dy),
      );
      api.upload.complete();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.text('Today Shop'), findsOneWidget);
      expect(morning, findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
}

Future<void> _choosePreviousMonthDate(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Previous month'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.text('15'),
    ),
  );
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

class _TestDatabase extends VisitDatabase {
  final visits = <Visit>[];
  SyncStatus? insertedStatus;

  @override
  Future<void> recoverInterruptedUploads() async {}

  @override
  Future<List<Visit>> loadVisits() async => visits.toList();

  @override
  Future<void> insert(Visit visit) async {
    insertedStatus = visit.syncStatus;
    visits.add(visit);
  }

  @override
  Future<void> updateSyncStatus(Visit visit) async {
    visits[visits.indexWhere((item) => item.id == visit.id)] = visit;
  }
}

class _ControlledApi extends FakeSyncApi {
  late Completer<void> upload;

  @override
  Future<void> uploadVisit(Visit visit) {
    upload = Completer<void>();
    return upload.future;
  }
}
