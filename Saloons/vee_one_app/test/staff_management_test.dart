import 'fixture_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vee_one_salon/screens/main_shell.dart';
import 'package:vee_one_salon/screens/settings_screen.dart';
import 'package:vee_one_salon/screens/billing_screen.dart';
import 'package:vee_one_salon/store/salon_store.dart';
import 'package:vee_one_salon/models/salon_models.dart';

void main() {
  testWidgets('Staff switch persists and keeps Billing reachable', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'staffManagementEnabled': true,
      'billingEnabled': false,
    });
    final prefs = await SharedPreferences.getInstance();
    final store = fixtureStore(preferences: prefs);
    final staff = store.staff.first;
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(store: store, onSignOut: () {}),
      ),
    );
    expect(store.billingEnabled, isFalse);
    expect(find.text('Billing'), findsNothing);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    expect(find.text('Billing'), findsNothing);
    Navigator.pop(tester.element(find.byType(Drawer)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Staff'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(NavigationBar))).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(store: store, onSignOut: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('PERMISSIONS'), findsOneWidget);
    await tester.ensureVisible(find.text('Staff Management'));
    await tester.tap(find.text('Staff Management'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Billing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Billing'));
    await tester.pumpAndSettle();
    expect(SalonStore(preferences: prefs).billingEnabled, isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Staff'), findsNothing);
    expect(find.text('Manage Staff'), findsNothing);
    expect(find.text('Today at the desk'), findsOneWidget);
    expect(SalonStore(preferences: prefs).staffManagementEnabled, isFalse);
    expect(find.text('Billing'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Billing'));
    await tester.pumpAndSettle();
    expect(find.byType(BillingScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(NavigationBar))).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(store: store, onSignOut: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Billing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Billing'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(SalonStore(preferences: prefs).billingEnabled, isFalse);
    expect(find.text('Billing'), findsNothing);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(find.text('Today at the desk'), findsOneWidget);
    final visit = store.visits.firstWhere((v) => v.status == VisitStatus.inService);
    final bills = store.bills.toList();
    store.finishWithoutBill(visit);
    expect(visit.status, VisitStatus.completed);
    expect(visit.billId, isNull);
    expect(store.bills, bills);
    await store.setStaffManagement(true);
    await tester.pumpAndSettle();
    expect(find.text('Staff'), findsOneWidget);
    expect(find.text('Billing'), findsNothing);
    await store.setBilling(true);
    await tester.pumpAndSettle();
    expect(find.byType(BillingScreen), findsOneWidget);
    expect(store.staff.first, same(staff));
  });
}
