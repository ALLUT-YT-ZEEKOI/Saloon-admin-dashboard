import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vee_one_salon/models/salon_models.dart';
import 'package:vee_one_salon/screens/today_screen.dart';
import 'fixture_store.dart';

void main() {
  testWidgets(
    'Schedule cards adapt to narrow screens and keep actions usable',
    (tester) async {
      final store = fixtureStore();
      final v = store.onlineBookings().first;
      store.clients.firstWhere((c) => c.id == v.clientId).name =
          'A long customer name for a small phone';
      for (final scale in [1.0, 1.6]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: Center(
                  child: SizedBox(
                    width: scale == 1 ? 350 : 272,
                    child: ListenableBuilder(
                      listenable: store,
                      builder: (_, _) => VisitRowCard(store: store, visit: v),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Online'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check in'));
      await tester.pumpAndSettle();
      expect(v.status, VisitStatus.waiting);
      expect(find.text('Start'), findsOneWidget);
      await store.setStaffManagement(true);
      await tester.pumpAndSettle();
      expect(find.text(store.staffName(v.staffId)), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
