import 'fixture_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vee_one_salon/store/salon_store.dart';

void main() {
  test('Offers retain quoted price, duration and validity', () {
    final store = fixtureStore();
    final catalog = store.offers;
    expect(catalog.live(Fmt.todayKey()).map((p) => p.type), [
      'Single',
      'Combo',
      'Bulk',
    ]);
    final combo = catalog.entries.values.elementAt(1);
    expect(store.priceOf([combo.item.id]), 269);
    expect(store.durationOf([combo.item.id]), 50);
    final bulk = catalog.entries.values.last;
    expect(store.durationOf([bulk.item.id]), 90);
    expect(catalog.allows([bulk.item.id], bulk.end), isTrue);
    expect(catalog.allows([bulk.item.id], '9999-12-31'), isFalse);
    bulk.paused = true;
    expect(catalog.allows([bulk.item.id], bulk.start), isFalse);
    expect(store.priceOf([bulk.item.id]), 499);
    final cut = store.serviceById('s-hcm')!;
    expect(
      () => catalog.create([cut], 1, 'Invalid', 201, bulk.start, bulk.end, ''),
      throwsArgumentError,
    );
  });
}
