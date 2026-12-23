import 'package:vee_one_salon/screens/main_shell.dart';
import 'fixture_store.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vee_one_salon/main.dart';
import 'package:vee_one_salon/store/salon_store.dart';
import 'package:vee_one_salon/widgets/app_dropdown.dart';

void main() {
  testWidgets('Partner login opens the desk and all main tabs', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({'staffManagementEnabled': true});
    await tester.pumpWidget(VeeOneSalonApp(preferences: await SharedPreferences.getInstance()));
    expect(find.text('Salon Partner App'), findsOneWidget);

    // Splash opens partner login directly.
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.text('Sign in with phone'), findsNothing);
    expect(find.text('Customer'), findsNothing);
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('SALON PARTNER PORTAL'), findsOneWidget);
    // Ensure multi-role login chips are removed (single unified login)
    expect(find.text('Owner & Manager'), findsNothing);
    expect(find.text('Front Desk'), findsNothing);
    expect(find.text('Senior Stylist'), findsNothing);
    // Ensure Vendor login itself is generic (not tied to Vishnu)
    expect(find.textContaining('Vishnu'), findsNothing);
    expect(find.text('Explore demo workspace'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, 'owner@example.com');
    await tester.enterText(find.byType(TextFormField).last, 'test-password');
    await tester.ensureVisible(find.text('Sign in').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in').last);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // A new workspace starts without appointments.
    expect(find.text('Today at the desk'), findsOneWidget);
    expect(find.text('Online bookings'), findsNothing);
    expect(find.text('Add your first service'), findsOneWidget);

    // Switch across bottom nav tabs
    expect(find.text('Billing'), findsOneWidget);
    for (final label in ['Bookings', 'Clients', 'Staff']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    // Back to Today
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Today at the desk'), findsOneWidget);

    await tester.tap(find.text('Add your first service'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('Client, service and stylist selection with a populated catalog', (tester) async {
    final store = fixtureStore()..setStaffManagement(true);
    await tester.pumpWidget(MaterialApp(home: MainShell(store: store, onSignOut: () {})));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book slot'));
    await tester.pumpAndSettle();
    expect(find.text('Book appointment'), findsOneWidget);

    // Open compact Service Selector sheet from Book slot
    await tester.tap(find.text('Add / change services'));
    await tester.pumpAndSettle();
    expect(find.text('Select services'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // A booking starts as a new client; switch to a saved one.
    await tester.ensureVisible(find.text('Existing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Existing'));
    await tester.pumpAndSettle();

    // Open searchable Client picker
    await tester.tap(
      find.descendant(
        of: find.byType(PremiumDropdownField<String>),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Select client'), findsOneWidget);
    expect(find.text('Search by client name or phone...'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Scroll Step 3 (Stylist picker) into view and verify nullable 'Any available stylist'
    final sheetList = find
        .descendant(
          of: find.byType(DraggableScrollableSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byType(PremiumDropdownField<String?>),
      220,
      scrollable: sheetList,
    );
    await tester.pumpAndSettle();
    final stylistInkWell = find.descendant(
      of: find.byType(PremiumDropdownField<String?>),
      matching: find.byType(InkWell),
    );
    await tester.ensureVisible(stylistInkWell);
    await tester.tap(stylistInkWell);
    await tester.pumpAndSettle();
    expect(find.text('Assign stylist'), findsOneWidget);
    await tester.tap(find.text('Any available stylist'));
    await tester.pumpAndSettle();
    expect(find.text('Assign stylist'), findsNothing);
    expect(find.text('Any available stylist'), findsWidgets);
  });

  test(
    'Auto-free staff slot after exact service duration (Sneha 10:00-10:30)',
    () {
      final store = fixtureStore()..setStaffManagement(true);
      final tomorrow = Fmt.addDays(Fmt.todayKey(), 1);
      final snehaId = 'st-sne';
      final haircutId = 's-hcm'; // 30 minutes

      // Book Sneha for a 30-min Haircut at 10:00 AM (600 min)
      final v = store.addBooking(
        clientId: store.clients.first.id,
        staffId: snehaId,
        dateKey: tomorrow,
        startMin: 10 * 60,
        serviceIds: [haircutId],
      );

      // End minute is locked to 10:30 AM (630 min)
      expect(store.visitEnd(v), 10 * 60 + 30);

      // 10:00 AM slot is BUSY
      expect(
        store.findClash(
          staffId: snehaId,
          dateKey: tomorrow,
          startMin: 10 * 60,
          durationMin: 30,
        ),
        isNotNull,
      );

      // 10:30 AM slot is automatically FREE right after 30 minutes!
      expect(
        store.findClash(
          staffId: snehaId,
          dateKey: tomorrow,
          startMin: 10 * 60 + 30,
          durationMin: 30,
        ),
        isNull,
      );

      // Dynamic slot list includes 10:30 AM immediately
      final slots = store.bookingSlotsFor(
        staffId: snehaId,
        dateKey: tomorrow,
        durMin: 30,
      );
      expect(slots.contains(10 * 60 + 30), isTrue);

      // Custom service + % offer + custom category work cleanly
      final added = store.addService(
        name: 'Festive Spa Offer',
        category: 'Seasonal Specials',
        durationMin: 45,
        price: 1000,
        offerPercent: 30,
        note: 'Free eyebrow',
        offerValidUntil: '10 Jan',
      );
      expect(store.allCategories.contains('Seasonal Specials'), isTrue);
      expect(added.effectivePrice, 700);
      expect(added.isPercentOffer, isTrue);
    },
  );

  test(
    'Extend visit: Haircut 10:00-10:30 + Beard 20m (no clash, shift, split)',
    () {
      final store = fixtureStore()..setStaffManagement(true);
      final testDay = Fmt.addDays(Fmt.todayKey(), 10);
      const snehaId = 'st-sne';
      const rahulId = 'st-rah';
      const haircutId = 's-hcm'; // 30m, ₹200
      const beardId = 's-brd'; // 20m, ₹120

      // 1. Haircut 10:00-10:30 with Sneha (no clash yet)
      final v1 = store.addBooking(
        clientId: store.clients[0].id,
        staffId: snehaId,
        dateKey: testDay,
        startMin: 10 * 60,
        serviceIds: [haircutId],
      );
      expect(store.checkExtendClash(v1.id, [beardId]), isNull);
      store.extendVisit(v1.id, [beardId]);
      expect(store.visitEnd(v1), 10 * 60 + 50); // 10:50 AM!
      expect(store.priceOf(v1.serviceIds), 320); // ₹200 + ₹120

      // 2. Now book a conflicting slot for Sneha at 10:50-11:20 (Meera)
      final v2 = store.addBooking(
        clientId: store.clients[1].id,
        staffId: snehaId,
        dateKey: testDay,
        startMin: 10 * 60 + 50,
        serviceIds: [haircutId],
      );
      final clash = store.checkExtendClash(v1.id, [beardId]);
      expect(clash?.id, v2.id);

      // 3. Free alternative stylist (Rahul) is available for 10:50-11:10
      final freeAlts = store.findFreeStaffForWindow(
        dateKey: testDay,
        startMin: 10 * 60 + 50,
        durationMin: 20,
        excludeStaffId: snehaId,
      );
      expect(freeAlts.any((s) => s.id == rahulId), isTrue);

      // 4. Split extra Beard to Rahul at 10:50-11:10 (v1 & v2 untouched)
      final split = store.splitExtendToStaff(
        visitId: v1.id,
        extraServiceIds: [beardId],
        newStaffId: rahulId,
      );
      expect(split?.startMin, 10 * 60 + 50);
      expect(split?.endMin, 11 * 60 + 10);
      expect(split?.staffId, rahulId);

      // 5. Shift clash forward: extend v1 by another 20m -> pushes v2 from 10:50 to 11:10
      final shifted = store.extendAndShiftClashes(v1.id, [beardId]);
      expect(shifted, 1);
      expect(store.visitEnd(v1), 11 * 60 + 10);
      expect(v2.startMin, 11 * 60 + 10);
      expect(v2.endMin, 11 * 60 + 40);
    },
  );

  test('Online appointments reserve their stylist on the partner calendar', () {
    final store = fixtureStore()..setStaffManagement(true);
    final visit = store.onlineBookings().first;
    expect(
      store.findClash(
        staffId: visit.staffId!,
        dateKey: visit.dateKey,
        startMin: visit.startMin,
        durationMin: 15,
      ),
      isNotNull,
    );
  });
}
