import 'fixture_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vee_one_salon/screens/offers_screen.dart';
import 'package:vee_one_salon/screens/offer_editor.dart';
import 'package:vee_one_salon/screens/feedback_screen.dart';
import 'package:vee_one_salon/models/offer_catalog.dart';
import 'package:vee_one_salon/models/salon_models.dart';

void main() {
  test('Editing keeps old booking prices and restores offers and reviews', () {
    final store = fixtureStore();
    final offers = store.offers;
    final old = offers.entries.values.first;
    final visit = store.visits.firstWhere(
      (v) => v.status == VisitStatus.completed,
    );
    offers.rate(visit, 'Cut', 3, 'Good');
    offers.rate(visit, 'Cut', 5, 'Great');
    offers.toggleFavorite('vendor', old.item.id);
    final next = offers.create(
      [store.serviceById('s-hcm')!],
      1,
      'Fresh',
      150,
      old.start,
      old.end,
      '',
      replace: old,
    );
    expect(store.priceOf([old.item.id]), 169);
    expect(offers.allows([old.item.id], old.start), isFalse);
    offers.togglePause(next);
    final copy = OfferCatalog()..restore(offers.encode());
    expect(copy.visible.length, 3);
    expect(copy.reviews.values.single.stars, 5);
    expect(copy.favorites['vendor'], contains(next.item.id));
    expect(copy.entries[next.item.id]!.paused, isTrue);
  });
  for (final width in [350.0, 1200.0]) {
    testWidgets('Promotions at $width', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = fixtureStore();
      await tester.pumpWidget(
        MaterialApp(
          home: OffersScreen(
            store: store,
            book: (_) {},
            edit: (_) {},
            feedback: FeedbackScreen(store: store),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Create offer'), findsOneWidget);
      await tester.tap(find.byTooltip('Save to favourites').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Saved offers'));
      await tester.pumpAndSettle();
      expect(find.byType(OfferCard), findsOneWidget);
      await tester.ensureVisible(find.text('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);
      await tester.tap(find.byTooltip('Customer feedback'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rate visit').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('5 stars'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save feedback'));
      await tester.pumpAndSettle();
      expect(store.offers.reviews.values.single.stars, 5);
    });
  }
  testWidgets('Create offer using price and preview', (tester) async {
    final store = fixtureStore();
    await tester.pumpWidget(MaterialApp(home: OfferEditor(store: store)));
    await tester.enterText(find.byType(TextFormField).first, 'Morning cut');
    await tester.tap(find.text('Choose services'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Haircut (Men)').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '160');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview offer'));
    await tester.pumpAndSettle();
    expect(find.text('Morning cut'), findsWidgets);
    await tester.tap(find.text('Save offer'));
    await tester.pumpAndSettle();
    expect(store.offers.visible.last.item.price, 160);
  });
}
