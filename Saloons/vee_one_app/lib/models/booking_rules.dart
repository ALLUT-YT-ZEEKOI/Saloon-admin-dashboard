import 'dart:convert';
import 'salon_models.dart';

class BookingRules {
  final int capacity, opening, closing, interval, buffer;
  final Map<String, int> overrides;
  const BookingRules({
    this.capacity = 3,
    this.opening = SalonInfo.openMin,
    this.closing = SalonInfo.closeMin,
    this.interval = 15,
    this.buffer = 0,
    this.overrides = const {},
  });

  int forDate(String date) => overrides[date] ?? capacity;
  bool get valid =>
      capacity > 0 &&
      opening >= 0 &&
      closing <= 1440 &&
      closing > opening &&
      interval > 0 &&
      buffer >= 0 &&
      overrides.values.every((n) => n > 0);

  String encode() => jsonEncode({
    'capacity': capacity,
    'opening': opening,
    'closing': closing,
    'interval': interval,
    'buffer': buffer,
    'overrides': overrides,
  });

  static BookingRules load(String? source) {
    if (source != null) {
      try {
        final data = jsonDecode(source);
        final rules = BookingRules(
          capacity: data['capacity'],
          opening: data['opening'],
          closing: data['closing'],
          interval: data['interval'],
          buffer: data['buffer'],
          overrides: Map<String, int>.unmodifiable(data['overrides'] as Map),
        );
        if (rules.valid) return rules;
      } catch (_) {
        // Ignore unreadable preferences.
      }
    }
    return const BookingRules();
  }
}

/// Half-open intervals let a new visit start exactly when another frees up.
class DailyCapacity {
  final int limit, buffer;
  final List<({int start, int end, Visit visit})> reservations;
  DailyCapacity(this.limit, this.buffer, this.reservations);

  ({int free, Visit? conflict}) check(
    int start,
    int duration, {
    bool includeBuffer = true,
  }) {
    final end = start + duration + (includeBuffer ? buffer : 0);
    final events = <({int time, int delta, Visit visit})>[];
    for (final r in reservations) {
      if (r.start >= end || r.end <= start || r.end <= r.start) continue;
      events.add((
        time: r.start < start ? start : r.start,
        delta: 1,
        visit: r.visit,
      ));
      events.add((time: r.end, delta: -1, visit: r.visit));
    }
    events.sort(
      (a, b) => a.time == b.time
          ? a.delta.compareTo(b.delta)
          : a.time.compareTo(b.time),
    );
    int count = 0, peak = 0;
    for (final event in events) {
      count += event.delta;
      if (count >= limit) return (free: 0, conflict: event.visit);
      if (count > peak) peak = count;
    }
    return (free: limit - peak, conflict: null);
  }
}
