import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vee_one_salon/store/salon_store.dart';

void main() {
  test('New workspace has no business records', () {
    final store = SalonStore();
    expect(store.services, isEmpty);
    expect(store.staff, isEmpty);
    expect(store.clients, isEmpty);
    expect(store.visits, isEmpty);
    expect(store.bills, isEmpty);
    expect(store.offers.entries, isEmpty);
    expect(store.offers.reviews, isEmpty);
    expect(store.onlineBookings(), isEmpty);
  });
  test(
    'Remove legacy samples without losing saved offers or settings',
    () async {
      final original = SalonStore();
      final item = original.addService(
        name: 'Personal service',
        category: 'Hair',
        durationMin: 45,
        price: 500,
      );
      final today = Fmt.todayKey();
      final offer = original.offers.create(
        [item],
        1,
        'Personal offer',
        450,
        today,
        today,
        '',
      );
      final data = jsonDecode(original.offers.encode());
      data['items'].add({'id': 'promo-0'});
      data['favorites']['vendor'] = ['promo-0', offer.item.id];
      data['reviews'] = [
        ['$today/v-done1', today, 'Example', 5, '', []],
        ['$today/v-123-1', today, 'Personal service', 4, 'Good', []],
      ];
      SharedPreferences.setMockInitialValues({
        'offers.v1': jsonEncode(data),
        'billingEnabled': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final store = SalonStore(preferences: prefs);
      expect(store.billingEnabled, isTrue);
      expect(store.offers.entries.keys.single, offer.item.id);
      expect(store.offers.favorites['vendor']!.single, offer.item.id);
      expect(store.offers.reviews.values.single.comment, 'Good');
      expect(prefs.getString('offers.v1'), isNot(contains('promo-0')));
      expect(
        SalonStore(preferences: prefs).offers.visible.single.title,
        'Personal offer',
      );
    },
  );
}
