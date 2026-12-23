import 'fixture_store.dart';
import 'package:vee_one_salon/models/booking_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vee_one_salon/screens/main_shell.dart';
import 'package:vee_one_salon/store/salon_store.dart';

void main() {
  test('Single place reserves salon time without assigning staff', () async {
    final store = fixtureStore();
    await store.saveRules(const BookingRules(capacity: 1));
    expect(store.staffManagementEnabled, isFalse);
    expect(store.billingEnabled, isTrue);
    final day = Fmt.addDays(Fmt.todayKey(), 5);
    final client = store.clients.first.id;
    final staff = store.staff.first.id;
    final walk = store.addWalkIn(
      clientId: client,
      staffId: staff,
      serviceIds: ['s-hcm'],
      startImmediately: false,
    );
    expect(walk.staffId, isNull);
    store.startService(walk.id, staffId: staff);
    expect(walk.staffId, isNull);
    store.staff.clear();
    final booking = store.addBooking(
      clientId: client,
      staffId: staff,
      dateKey: day,
      startMin: 600,
      serviceIds: ['s-hcm', 's-brd'],
    );
    expect(booking.staffId, isNull);
    expect(
      store.findClash(
        staffId: null,
        dateKey: day,
        startMin: 645,
        durationMin: 10,
      ),
      booking,
    );
    expect(store.bookingSlotsFor(dateKey: day, durMin: 30), contains(650));
    expect(
      store.findClash(
        staffId: null,
        dateKey: day,
        startMin: 650,
        durationMin: 30,
      ),
      isNull,
    );
    expect(
      () => store.addBooking(
        clientId: client,
        dateKey: day,
        startMin: 615,
        serviceIds: ['s-hcm'],
      ),
      throwsStateError,
    );
    store.checkIn(booking.id);
    expect(booking.staffId, isNull);
  });
  testWidgets('Simple desk, walk-in, calendar and booking without staff', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = fixtureStore()..staff.clear();
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(store: store, onSignOut: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    for (final label in ['Today', 'Appointments', 'Online Booking', 'Clients']) {
      expect(find.descendant(of: find.byType(Drawer), matching: find.text(label)), findsNothing);
    }
    expect(find.text('Offers & Promotions'), findsOneWidget);
    Navigator.pop(tester.element(find.byType(Drawer)));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Online'));
    await tester.pumpAndSettle();
    expect(find.text('Online bookings'), findsOneWidget);
    expect(find.text('New (1)'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
    expect(find.text('2 of 3 chairs free'), findsNothing);
    expect(find.text('Book'), findsNothing);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Today'));
    await tester.pumpAndSettle();
    expect(find.text('Manage Staff'), findsNothing);
    expect(find.text('2 of 3 chairs free'), findsOneWidget);
    await tester.tap(find.text('Walk-in').first);
    await tester.pumpAndSettle();
    expect(find.text('Assign staff'), findsNothing);
    expect(find.text('Services'), findsWidgets);
    final initial = store.visits.length;
    await tester.enterText(find.widgetWithText(TextField, 'Client name'), 'Maya');
    // A chair is free, so seating is preselected; choose the queue instead.
    expect(find.text('Seat & Start'), findsOneWidget);
    await tester.tap(find.text('Add to queue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to Queue'));
    await tester.pumpAndSettle();
    expect(store.visits.length, initial + 1);
    expect(store.visits.last.staffId, isNull);
    await tester.tap(find.text('Bookings'));
    await tester.pumpAndSettle();
    expect(find.text('By Stylist'), findsNothing);
    expect(find.text('Search client or service...'), findsOneWidget);
    await tester.tap(find.text('Book').first);
    await tester.pumpAndSettle();
    expect(find.text('Book appointment'), findsOneWidget);
    expect(find.text('Day & stylist'), findsNothing);
    expect(find.text('Any stylist'), findsNothing);
    expect(find.text('Booking date'), findsOneWidget);
    final tomorrow = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('Tomorrow'),
    );
    await tester.ensureVisible(tomorrow);
    await tester.pumpAndSettle();
    await tester.tap(tomorrow);
    await tester.pumpAndSettle();
    final name = find.widgetWithText(TextField, 'Client full name');
    await tester.scrollUntilVisible(
      name,
      -200,
      scrollable: find.descendant(of: find.byType(DraggableScrollableSheet), matching: find.byType(Scrollable)).first,
    );
    await tester.enterText(name, 'Nila');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Booking'));
    await tester.pumpAndSettle();
    expect(store.visits.length, initial + 2);
    expect(store.visits.last.dateKey, Fmt.addDays(Fmt.todayKey(), 1));
    expect(store.visits.last.staffId, isNull);
  });
}
