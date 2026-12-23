import 'fixture_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vee_one_salon/models/booking_rules.dart';
import 'package:vee_one_salon/models/salon_models.dart';
import 'package:vee_one_salon/screens/settings_screen.dart';
import 'package:vee_one_salon/store/salon_store.dart';

void main() {
  final day = Fmt.addDays(Fmt.todayKey(), 7);
  late SalonStore store;
  setUp(() {
    store = fixtureStore();
    store.visits.clear();
  });
  Visit book(int start, [int duration = 30]) {
    final visit = store.addBooking(
      clientId: store.clients.first.id,
      dateKey: day,
      startMin: start,
      serviceIds: ['s-hcm'],
    );
    visit.endMin = start + duration;
    return visit;
  }

  test('Online and manual visits share the same capacity', () {
    final online = fixtureStore().onlineBookings().first;
    online.dateKey = day;
    online.startMin = 570;
    online.endMin = 630;
    store.visits.add(online);
    book(570);
    book(570);
    expect(store.canBook(day, 570, 30), isFalse);
    store.checkIn(online.id);
    expect(store.canBook(day, 570, 30), isFalse);
    online.status = VisitStatus.noShow;
    expect(store.canBook(day, 570, 30), isTrue);
  });

  test('Extensions cannot overbook or move other clients in simple mode', () {
    final visit = book(570);
    book(600);
    book(600);
    book(600);
    expect(store.checkExtendClash(visit.id, ['s-brd']), isNotNull);
    store.extendVisit(visit.id, ['s-brd']);
    expect(store.visitEnd(visit), 600);
    expect(store.extendAndShiftClashes(visit.id, ['s-brd']), 0);
  });

  test('Three concurrent services release one place at each exact end', () {
    expect(store.rules.capacity, 3);
    final first = book(570);
    book(570, 60);
    book(570, 45);
    expect(() => book(570), throwsStateError);
    final slots = store.capacityFor(day);
    expect(slots.check(555, 30).free, 0);
    expect(slots.check(600, 30).free, 1);
    expect(slots.check(615, 30).free, 2);
    expect(slots.check(630, 30).free, 3);
    first.status = VisitStatus.cancelled;
    expect(store.canBook(day, 570, 30), isTrue);
  });
  test('Only peak simultaneous usage counts across a long service', () async {
    await store.saveRules(const BookingRules(capacity: 2));
    book(570);
    book(600);
    expect(store.capacityFor(day).check(570, 60).free, 1);
    book(600);
    expect(store.canBook(day, 570, 60), isFalse);
    expect(store.canBook(day, 570, 30), isTrue);
  });
  test('Daily limits, hours, interval and cleanup persist', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    store = fixtureStore(preferences: prefs);
    await store.saveRules(
      BookingRules(
        opening: 570,
        closing: 720,
        buffer: 5,
        interval: 20,
        overrides: {day: 1},
      ),
    );
    store = fixtureStore(preferences: prefs);
    expect(store.rules.forDate(day), 1);
    expect(store.rules.forDate(Fmt.todayKey()), 3);
    book(570);
    expect(store.canBook(day, 600, 30), isFalse);
    expect(store.canBook(day, 605, 30), isTrue);
    expect(store.nextAvailable(null, day, 30)?.startMin, 605);
    expect(store.bookingSlotsFor(dateKey: day, durMin: 30), [
      570,
      590,
      605,
      610,
      630,
      650,
      670,
      690,
    ]);
    expect(store.canBook(day, 550, 30), isFalse);
    expect(store.canBook(day, 691, 30), isFalse);
  });
  test('Walk-ins wait when full and can start once a place opens', () async {
    await store.setBilling(false);
    Visit walk() => store.addWalkIn(
      clientId: store.clients.first.id,
      serviceIds: ['s-hcm'],
      startImmediately: true,
    );
    final first = walk();
    walk();
    walk();
    final queued = walk();
    expect(queued.status, VisitStatus.waiting);
    expect(store.startService(queued.id), isFalse);
    store.finishWithoutBill(first);
    expect(store.startService(queued.id), isTrue);
  });
  testWidgets('Booking settings update the default capacity', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(store: store, onSignOut: () {}),
      ),
    );
    await tester.tap(find.text('Booking settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Increase capacity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save settings'));
    await tester.pumpAndSettle();
    expect(store.rules.capacity, 4);
  });

  testWidgets('Booking settings on a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(340, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(store: store, onSignOut: () {}),
      ),
    );
    await tester.tap(find.text('Booking settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Slot interval'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20 min').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Choose date'), 150);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save settings'));
    await tester.pumpAndSettle();
    expect(store.rules.interval, 20);
  });
}
