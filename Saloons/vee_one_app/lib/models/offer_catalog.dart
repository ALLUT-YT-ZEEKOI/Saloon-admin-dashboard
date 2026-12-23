import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'salon_models.dart';

class Promotion {
  final ServiceItem item;
  final int original;
  final String type, start, end;
  bool paused = false;
  bool archived = false;
  List<String> serviceIds = [];
  int quantity = 1;
  String get title => item.name.substring(type.length + 3);
  String get details => item.note.split('\n').first;
  String get terms => item.note.split('\n').skip(1).join('\n');
  int get percent => ((original - item.price) * 100 / original).round();
  Promotion(this.item, this.original, this.type, this.start, this.end);
  String status(String day) => day.compareTo(end) > 0
      ? 'Expired'
      : paused
      ? 'Paused'
      : day.compareTo(start) < 0
      ? 'Scheduled'
      : 'Active';
  bool valid(String day) => !archived && status(day) == 'Active';
}

class VisitReview {
  final String key, day, service, comment;
  final int stars;
  final List<String> offers;
  const VisitReview(
    this.key,
    this.day,
    this.service,
    this.stars,
    this.comment,
    this.offers,
  );
}

class OfferCatalog extends ChangeNotifier {
  final reviews = <String, VisitReview>{};
  final favorites = <String, Set<String>>{};
  Iterable<Promotion> get visible => entries.values.where((p) => !p.archived);
  void toggleFavorite(String owner, String id) {
    final ids = favorites.putIfAbsent(owner, () => {});
    if (!ids.remove(id)) ids.add(id);
    notifyListeners();
  }

  void togglePause(Promotion p) {
    p.paused = !p.paused;
    notifyListeners();
  }

  static String reviewKey(Visit visit) => '${visit.dateKey}/${visit.id}';
  void rate(Visit visit, String service, int stars, String comment) {
    if (visit.status != VisitStatus.completed || stars < 1 || stars > 5) {
      throw ArgumentError('Invalid rating');
    }
    final key = reviewKey(visit);
    reviews[key] = VisitReview(
      key,
      visit.dateKey,
      service,
      stars,
      comment.trim(),
      visit.serviceIds.where(entries.containsKey).toList(),
    );
    notifyListeners();
  }

  String encode() => jsonEncode({
    'items': [
      for (final p in entries.values)
        {
          'id': p.item.id,
          'name': p.item.name,
          'note': p.item.note,
          'price': p.item.price,
          'duration': p.item.durationMin,
          'original': p.original,
          'type': p.type,
          'start': p.start,
          'end': p.end,
          'paused': p.paused,
          'archived': p.archived,
          'ids': p.serviceIds,
          'qty': p.quantity,
        },
    ],
    'favorites': favorites.map((k, v) => MapEntry(k, v.toList())),
    'reviews': [
      for (final r in reviews.values)
        [r.key, r.day, r.service, r.stars, r.comment, r.offers],
    ],
  });
  /// True only when legacy built-in records were removed on load.
  bool restore(String? raw) {
    if (raw == null) return false;
    try {
      final data = jsonDecode(raw);
      final restored = <String, Promotion>{};
      // The original catalog reserved its first three IDs for built-in examples.
      const examples = {'promo-0', 'promo-1', 'promo-2'};
      for (final row in data['items']) {
        if (examples.contains(row['id'])) continue;
        final item = ServiceItem(
          id: row['id'],
          name: row['name'],
          category: 'Offers',
          durationMin: row['duration'],
          price: row['price'],
          note: row['note'],
          offerValidUntil: row['end'],
        );
        restored[item.id] =
            Promotion(
                item,
                row['original'],
                row['type'],
                row['start'],
                row['end'],
              )
              ..paused = row['paused']
              ..archived = row['archived']
              ..serviceIds = List<String>.from(row['ids'])
              ..quantity = row['qty'];
      }
      final ratings = <String, VisitReview>{
        for (final r in data['reviews'])
          if (!RegExp(
            r'/(v-done1|v-done2|v-chair|v-wait|v-up1|v-tom)$',
          ).hasMatch(r[0]))
            r[0]: VisitReview(
              r[0],
              r[1],
              r[2],
              r[3],
              r[4],
              List<String>.from(r[5]),
            ),
      };
      final saved = <String, Set<String>>{
        for (final e in (data['favorites'] as Map).entries)
          e.key: Set<String>.from(e.value)..retainAll(restored.keys),
      };
      entries
        ..clear()
        ..addAll(restored);
      reviews
        ..clear()
        ..addAll(ratings);
      favorites
        ..clear()
        ..addAll(saved);
      return restored.length != data['items'].length ||
          ratings.length != data['reviews'].length;
    } catch (_) {
      return false;
    }
  }

  final entries = <String, Promotion>{};
  Iterable<Promotion> live(String day) =>
      entries.values.where((p) => p.valid(day));
  bool allows(Iterable<String> ids, String day) =>
      ids.every((id) => entries[id]?.valid(day) ?? !id.startsWith('promo-'));

  Promotion create(
    List<ServiceItem> services,
    int count,
    String name,
    int price,
    String start,
    String end,
    String terms, {
    Promotion? replace,
  }) {
    final original =
        services.fold<int>(0, (sum, s) => sum + s.effectivePrice) * count;
    final duration =
        services.fold<int>(0, (sum, s) => sum + s.durationMin) * count;
    if (services.isEmpty ||
        count < 1 ||
        count > 10 ||
        services.length > 1 && count != 1 ||
        services.map((s) => s.id).toSet().length != services.length ||
        services.any((s) => s.effectivePrice <= 0 || s.category == 'Offers') ||
        name.trim().isEmpty ||
        price <= 0 ||
        price >= original ||
        duration > 480 ||
        start.compareTo(end) > 0) {
      throw ArgumentError('Invalid offer');
    }
    final type = count > 1
        ? 'Bulk'
        : services.length > 1
        ? 'Combo'
        : 'Single';
    final details = count > 1
        ? '$count × ${services.single.name} · consecutive slots'
        : services.map((s) => s.name).join(" + ");
    final item = ServiceItem(
      id: 'promo-${DateTime.now().microsecondsSinceEpoch}-${entries.length}',
      name: '$type · ${name.trim()}',
      category: 'Offers',
      price: price,
      durationMin: duration,
      note: [details, terms.trim()].where((t) => t.isNotEmpty).join('\n'),
      offerValidUntil: end,
    );
    final promotion = entries[item.id] = Promotion(
      item,
      original,
      type,
      start,
      end,
    );
    promotion.serviceIds = services.map((s) => s.id).toList();
    promotion.quantity = count;
    if (replace != null) {
      replace.archived = true;
      promotion.paused = replace.paused;
      for (final ids in favorites.values) {
        if (ids.remove(replace.item.id)) ids.add(item.id);
      }
    }
    notifyListeners();
    return promotion;
  }
}
