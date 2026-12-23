import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vee_one_salon/screens/login_screen.dart';
import 'package:vee_one_salon/store/salon_store.dart';

void main() {
  testWidgets('Register and restore salon profile on a phone', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = SalonStore(preferences: prefs);
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(store: store, onLogin: (_, _) {}),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> fill(int index, String text) async {
      final target = find.byType(TextFormField).at(index);
      await tester.ensureVisible(target);
      await tester.enterText(target, text);
      await tester.pumpAndSettle();
    }

    await tap('Register your salon');
    await tap('Continue');
    expect(find.text('Enter salon name'), findsOneWidget);
    await fill(0, 'Sunshine');
    await tap('Spa');
    await fill(1, 'South Road');
    await fill(2, 'Kochi');
    await tap('Continue');
    await fill(0, 'Owner');
    await fill(1, '123');
    await fill(2, 'bad');
    await tap('Save salon profile');
    expect(find.text('Enter a valid mobile number'), findsOneWidget);
    expect(store.profile, isNull);
    await fill(1, '9876543210');
    await fill(2, 'owner@example.com');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Sunshine'), findsOneWidget);
    await tap('Continue');
    await tap('Save salon profile');
    expect(find.text('owner@example.com'), findsOneWidget);
    final restored = SalonStore(preferences: prefs).profile!;
    expect(restored.name, 'Sunshine');
    expect(restored.type, 'Spa');
    expect(restored.city, 'Kochi');
    expect(restored.phone, '9876543210');
  });
}
