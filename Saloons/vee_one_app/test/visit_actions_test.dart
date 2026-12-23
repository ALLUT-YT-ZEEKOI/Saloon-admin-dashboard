import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vee_one_salon/models/booking_rules.dart';
import 'package:vee_one_salon/models/salon_models.dart';
import 'package:vee_one_salon/screens/appointments_screen.dart';
import 'package:vee_one_salon/store/salon_store.dart';
import 'fixture_store.dart';

void main() {
  test('Direct start checks in once and never restarts a running visit', () {
    final s = fixtureStore();
    final v = s.onlineBookings().first;
    expect(s.startService(v.id), isTrue);
    expect(v.status, VisitStatus.inService);
    expect(v.checkedInAt, v.startedAt);
    final start = v.startedAt;
    expect(s.startService(v.id), isFalse);
    expect(v.startedAt, start);
  });
  test(
    'Full salon checks in without starting and keeps arrival on retry',
    () async {
      final s = fixtureStore();
      await s.saveRules(const BookingRules(capacity: 1));
      await s.setBilling(false);
      final v = s.onlineBookings().first;
      final active = s.visits.firstWhere(
        (v) => v.status == VisitStatus.inService,
      );
      active.startMin = Fmt.nowMin();
      active.endMin = active.startMin + 30;
      expect(s.startService(v.id), isFalse);
      expect(v.status, VisitStatus.waiting);
      expect(v.startedAt, isNull);
      final arrival = v.checkedInAt;
      expect(arrival, isNotNull);
      s.finishWithoutBill(active);
      expect(s.startService(v.id), isTrue);
      expect(v.checkedInAt, arrival);
    },
  );
  test(
    'Time extensions leave price intact and respect the next slot',
    () async {
      final s = fixtureStore();
      await s.saveRules(const BookingRules(capacity: 1));
      final active = s.visits.firstWhere(
        (v) => v.status == VisitStatus.inService,
      );
      final next = s.onlineBookings().first;
      next.startMin = 645;
      next.endMin = 675;
      final price = s.priceOf(active.serviceIds);
      expect(s.extendTime(active.id, 15), isTrue);
      expect(s.visitEnd(active), 645);
      expect(s.priceOf(active.serviceIds), price);
      expect(s.extendTime(active.id, 5), isFalse);
      expect(next.startMin, 645);
    },
  );
  testWidgets('Calendar permits direct start and finish', (tester) async {
    final s = fixtureStore();
    await s.setBilling(false);
    final v = s.onlineBookings().first;
    s.visits.removeWhere((other) => other != v);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: s,
            builder: (_, _) => AppointmentsScreen(store: s),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Start service'), findsNothing);
    for (final label in ['Confirm', 'Start service', 'Finish service']) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      if (label == 'Start service') {
        await tester.tap(find.text('Yes, start'));
        await tester.pumpAndSettle();
      }
      if (label == 'Start service') {
        expect(find.text('Extend time'), findsOneWidget);
      }
    }
    expect(v.status, VisitStatus.completed);
    expect(v.finishedAt, isNotNull);
  });
}
