import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vee_one_salon/models/booking_rules.dart';
import 'package:vee_one_salon/models/salon_models.dart';
import 'package:vee_one_salon/screens/main_shell.dart';
import 'package:vee_one_salon/store/salon_store.dart';
import 'fixture_store.dart';

void main() {
  test('Desk records and bills are still there after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = SalonStore(preferences: prefs);
    final service = store.addService(name: 'Cut', category: 'Hair', durationMin: 30, price: 200);
    final client = store.addClient(name: 'Maya', phone: '9000000000');
    final visit = store.addWalkIn(clientId: client.id, serviceIds: [service.id], startImmediately: true);
    final bill = store.finishAndCreateBill(
      visitId: visit.id,
      items: [BillItem(serviceId: service.id, name: 'Cut', price: 200)],
      isPaid: true,
      method: PaymentMethod.upi,
    );

    final again = SalonStore(preferences: prefs);
    expect(again.services.single.name, 'Cut');
    expect(again.clients.single.phone, '9000000000');
    expect(again.visits.single.status, VisitStatus.completed);
    expect(again.billById(bill.id)?.method, PaymentMethod.upi);
    expect(again.clientStats(again.clients.single).totalSpent, 200);
  });

  test('A service running over time still holds its chair', () async {
    final store = fixtureStore()..staff.clear();
    await store.saveRules(const BookingRules(capacity: 1));
    final walk = store.addWalkIn(
      clientId: store.clients.last.id,
      serviceIds: ['s-brd'],
      startImmediately: true,
    );
    expect(store.freeChairs, 0);
    expect(walk.status, VisitStatus.waiting);
    expect(store.startService(walk.id), isFalse);
  });

  testWidgets('Chairs fill from the queue and online bookings get answered', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = fixtureStore()..staff.clear();
    final waiting = store.addWalkIn(
      clientId: store.clients.last.id,
      serviceIds: ['s-brd'],
      startImmediately: false,
    );
    await tester.pumpWidget(MaterialApp(home: MainShell(store: store, onSignOut: () {})));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3 chairs free'), findsOneWidget);
    await tester.tap(find.text('Start next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, start'));
    await tester.pumpAndSettle();
    expect(waiting.status, VisitStatus.inService);
    expect(find.text('1 of 3 chairs free'), findsOneWidget);

    final online = store.pendingOnline().single;
    await tester.tap(find.text('1 new online booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(online.confirmed, isTrue);
    expect(store.pendingOnline(), isEmpty);
    expect(find.text('Confirmed (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
