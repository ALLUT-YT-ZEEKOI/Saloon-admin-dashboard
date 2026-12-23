import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vee_one_salon/main.dart';
import 'package:vee_one_salon/models/salon_models.dart';
import 'package:vee_one_salon/screens/main_shell.dart';
import 'package:vee_one_salon/store/salon_store.dart';
import 'package:vee_one_salon/theme/app_theme.dart';

import 'fixture_store.dart';

Future<void> open(WidgetTester tester, SalonStore store) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.light, home: MainShell(store: store, onSignOut: () {})),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

SalonStore emptyChairs() => fixtureStore()
  ..staff.clear()
  ..visits.clear();

void main() {
  testWidgets('QA: the very first walk-in can type a name', (tester) async {
    final store = emptyChairs()..clients.clear();
    await open(tester, store);
    await tap(tester, find.text('Walk-in').first);
    expect(find.widgetWithText(TextField, 'Client name'), findsOneWidget);
  });

  testWidgets('QA: a missing name is reported where it can be seen', (tester) async {
    final store = emptyChairs();
    await open(tester, store);
    await tap(tester, find.text('Walk-in').first);
    await tap(tester, find.text('Seat & Start'));
    expect(find.textContaining('Enter client name').hitTestable(), findsOneWidget);
    expect(store.visits, isEmpty);
  });

  testWidgets('QA: a new booking does not default to somebody else', (tester) async {
    final store = emptyChairs();
    await open(tester, store);
    await tap(tester, find.text('Book slot'));
    expect(find.widgetWithText(TextField, 'Client full name'), findsOneWidget);
  });

  testWidgets('QA: walk-in, start, extra service, bill later, collect', (tester) async {
    final store = emptyChairs();
    await open(tester, store);
    await tap(tester, find.text('Walk-in').first);
    await tester.enterText(find.widgetWithText(TextField, 'Client name'), 'Maya');
    await tap(tester, find.text('Add to queue'));
    await tap(tester, find.text('Add to Queue'));
    final visit = store.visits.single;
    expect(visit.status, VisitStatus.waiting);

    // Starting asks first, and "Not now" leaves the client waiting.
    await tap(tester, find.text('Start next'));
    expect(find.text('Start service?'), findsOneWidget);
    await tap(tester, find.text('Not now'));
    expect(visit.status, VisitStatus.waiting);
    await tap(tester, find.text('Start next'));
    await tap(tester, find.text('Yes, start'));
    expect(visit.status, VisitStatus.inService);

    await tap(tester, find.text('Finish & bill'));
    await tap(tester, find.text('Add extra service'));
    await tap(tester, find.text('Beard').last);
    await tap(tester, find.text('Pay later (Due)'));
    await tap(tester, find.text('Save Unpaid Bill'));
    await tap(tester, find.text('Done'));
    expect(store.bills.single.total, 320);
    expect(visit.serviceIds, ['s-hcm', 's-brd']);

    await tap(tester, find.widgetWithText(NavigationDestination, 'Billing'));
    await tap(tester, find.text('Collect').first);
    await tap(tester, find.text('Mark Paid · ₹320'));
    expect(store.bills.single.isPaid, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QA: the desk can record a booking that came in online', (tester) async {
    final store = emptyChairs();
    await open(tester, store);
    await tap(tester, find.text('Book slot'));
    await tester.enterText(find.widgetWithText(TextField, 'Client full name'), 'Riya');
    await tap(tester, find.text('Tomorrow'));
    await tap(tester, find.text('Online / phone'));
    await tap(tester, find.text('Confirm Booking'));
    final visit = store.visits.single;
    expect(visit.kind, VisitKind.online);
    expect(visit.confirmed, isTrue);
    await tap(tester, find.widgetWithText(NavigationDestination, 'Online'));
    expect(find.text('Confirmed (1)'), findsOneWidget);
    expect(find.text('Riya'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QA: cancelling a visit asks first', (tester) async {
    final store = emptyChairs();
    final visit = store.addWalkIn(
      clientId: store.clients.first.id,
      serviceIds: ['s-hcm'],
      startImmediately: true,
    );
    await open(tester, store);
    await tap(tester, find.text(store.clients.first.name).first);
    await tap(tester, find.text('Cancel'));
    expect(find.text('Cancel this visit?'), findsOneWidget);
    await tap(tester, find.text('Keep'));
    expect(visit.status, VisitStatus.inService);
  });

  testWidgets('QA: "Keep me signed in" skips the sign-in next time', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'session.user': 'Owner'});
    await tester.pumpWidget(VeeOneSalonApp(preferences: await SharedPreferences.getInstance()));
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
    expect(find.text('Today at the desk'), findsOneWidget);
  });

  test('QA: signing out forgets the saved sign-in', () async {
    SharedPreferences.setMockInitialValues({'session.user': 'Owner'});
    final store = SalonStore(preferences: await SharedPreferences.getInstance());
    store.logout();
    expect(store.rememberedUser, isNull);
  });

  test('QA: a service on an open visit cannot be deleted', () {
    final store = fixtureStore();
    expect(store.deleteService('s-hcm'), isFalse);
    expect(store.serviceById('s-hcm'), isNotNull);
    expect(store.deleteService('s-hcw'), isTrue);
  });

  testWidgets('QA: saving an empty client or service says what is missing', (tester) async {
    final store = emptyChairs()..services.clear();
    await open(tester, store);
    await tap(tester, find.text('Add your first service'));
    await tap(tester, find.text('Add service'));
    expect(find.textContaining('Enter the service name').hitTestable(), findsOneWidget);
    await tap(tester, find.text('OK'));
    Navigator.pop(tester.element(find.text('Add service or offer')));
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(NavigationDestination, 'Clients'));
    await tap(tester, find.text('Add'));
    await tap(tester, find.text('Save client'));
    expect(find.textContaining('Enter the client name').hitTestable(), findsOneWidget);
  });
}
