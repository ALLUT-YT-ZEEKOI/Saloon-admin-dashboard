import 'dart:typed_data';

import 'package:flutter/material.dart';

class SalonInfo {
  static const shortName = 'Partner Desk';
  static const brand = 'FindMyStyle';
  static const hours = 'Mon – Sun · 9:00 AM – 9:00 PM';
  static const openMin = 9 * 60;
  static const closeMin = 21 * 60;
  static const slotStep = 15;
}

const List<String> serviceCategories = [
  'Hair',
  'Beard & Grooming',
  'Skin & Facial',
  'D-tan & Bleach',
  'Combos',
  'Nails & Spa',
  'Makeup',
  'Bridal',
  'Offers',
];

const List<String> rolePresets = [
  'Senior stylist',
  'Hair stylist',
  'Beautician',
  'Barber',
  'Hair & skin specialist',
  'Nail technician',
  'Makeup artist',
  'Trainee',
];

enum VisitKind { booking, walkIn, online }

enum VisitStatus { booked, waiting, inService, completed, cancelled, noShow }

enum PaymentMethod { cash, upi, card }

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
    PaymentMethod.cash => 'Cash',
    PaymentMethod.upi => 'UPI',
    PaymentMethod.card => 'Card',
  };

  IconData get icon => switch (this) {
    PaymentMethod.cash => Icons.payments_outlined,
    PaymentMethod.upi => Icons.qr_code_2_rounded,
    PaymentMethod.card => Icons.credit_card_rounded,
  };
}

enum StaffAvailability { free, busy, off }

class ServiceItem {
  final String id;
  String name;
  String category;
  int durationMin;
  int price;
  int? offerPercent;
  String note;
  String offerValidUntil;

  ServiceItem({
    required this.id,
    required this.name,
    required this.category,
    required this.durationMin,
    required this.price,
    this.offerPercent,
    this.note = '',
    this.offerValidUntil = '',
  });

  bool get isPercentOffer => offerPercent != null && offerPercent! > 0;

  /// Price used for billing calculations (handles fixed prices and % offers with a base price).
  int get effectivePrice {
    if (isPercentOffer && price > 0) {
      return (price * (100 - offerPercent!) / 100).round();
    }
    return price;
  }

  /// Display text for price chips and booking tags (e.g., `₹599` or `30% OFF`).
  String get priceDisplay =>
      isPercentOffer && price <= 0 ? '$offerPercent% OFF' : '₹$price';

  ServiceItem copy() => ServiceItem(
    id: id,
    name: name,
    category: category,
    durationMin: durationMin,
    price: price,
    offerPercent: offerPercent,
    note: note,
    offerValidUntil: offerValidUntil,
  );
}

class WorkShift {
  final int start, end, breakMinutes, regularMinutes;

  const WorkShift({
    this.start = 540,
    this.end = 1080,
    this.breakMinutes = 60,
    this.regularMinutes = 480,
  });

  int get worked => end - start - breakMinutes;
  int get overtime => worked > regularMinutes ? worked - regularMinutes : 0;
  bool get valid => start >= 0 && end < 1440 && breakMinutes >= 0 &&
      worked > 0 && regularMinutes > 0;
}

class WorkedTime {
  final int regular, overtime;
  const WorkedTime(this.regular, this.overtime);
  int get total => regular + overtime;
}

class WorkReport {
  final Map<String, WorkedTime> days;
  WorkReport(this.days);
  int get overtimeDays => days.values.where((d) => d.overtime > 0).length;
  int get regular => days.values.fold(0, (sum, d) => sum + d.regular);
  int get overtime => days.values.fold(0, (sum, d) => sum + d.overtime);
  int get total => regular + overtime;
}

class StaffMember {
  final String id;
  String name;
  Uint8List? photo;
  Set<String> roles;
  Set<String> taskIds;
  String get role => roles.join(', ');
  String phone;
  Color hue;
  Set<String> leaveDays;
  WorkShift? shift;
  final Map<String, WorkShift> workLog = {};
  final Map<String, int> extraOvertime = {};

  WorkedTime workedOn(String day) {
    final shift = workLog[day];
    final automatic = shift?.overtime ?? 0;
    return WorkedTime(
      (shift?.worked ?? 0) - automatic,
      automatic + (extraOvertime[day] ?? 0),
    );
  }

  WorkReport reportFor(String month) {
    final dates = {...workLog.keys, ...extraOvertime.keys}
        .where((key) => key.startsWith('$month-')).toList()
      ..sort((a, b) => b.compareTo(a));
    return WorkReport({for (final day in dates) day: workedOn(day)});
  }

  StaffMember({
    required this.id,
    required this.name,
    this.photo,
    this.shift,
    required Set<String> roles,
    Set<String> taskIds = const {},
    this.phone = '',
    required this.hue,
    Set<String>? leaveDays,
  }) : roles = Set.unmodifiable(roles),
       taskIds = Set.of(taskIds),
       leaveDays = leaveDays ?? <String>{};
}

class Client {
  final String id;
  String name;
  String phone;
  String note;
  DateTime createdAt;

  Client({
    required this.id,
    required this.name,
    required this.phone,
    this.note = '',
    required this.createdAt,
  });
}

class Visit {
  final String id;
  final VisitKind kind;
  final String clientId;
  String? staffId;
  String dateKey; // YYYY-MM-DD
  int startMin; // minutes since midnight
  int? endMin;
  List<String> serviceIds;
  VisitStatus status;
  String note;
  String? billId;
  DateTime createdAt;
  DateTime? checkedInAt;
  DateTime? startedAt;
  DateTime? finishedAt;
  /// Online bookings wait for the desk to accept them.
  bool confirmed;

  Visit({
    required this.id,
    required this.kind,
    required this.clientId,
    this.staffId,
    required this.dateKey,
    required this.startMin,
    this.endMin,
    required this.serviceIds,
    this.status = VisitStatus.booked,
    this.note = '',
    this.billId,
    required this.createdAt,
    this.checkedInAt,
    this.startedAt,
    this.finishedAt,
    bool? confirmed,
  }) : confirmed = confirmed ?? kind != VisitKind.online;

  bool get isPending => !confirmed && status == VisitStatus.booked;

  bool get isActive =>
      status == VisitStatus.booked ||
      status == VisitStatus.waiting ||
      status == VisitStatus.inService;
}

class BillItem {
  final String serviceId;
  final String name;
  final int price;

  const BillItem({
    required this.serviceId,
    required this.name,
    required this.price,
  });
}

class Bill {
  final String id;
  final int no;
  final String visitId;
  final String clientId;
  final String? staffId;
  final List<BillItem> items;
  final int total;
  bool isPaid;
  PaymentMethod? method;
  final DateTime createdAt;
  DateTime? paidAt;

  Bill({
    required this.id,
    required this.no,
    required this.visitId,
    required this.clientId,
    this.staffId,
    required this.items,
    required this.total,
    this.isPaid = false,
    this.method,
    required this.createdAt,
    this.paidAt,
  });
}

class StaffNowInfo {
  final StaffAvailability state;
  final String label;
  final String short;
  final String detail;
  final Visit? currentVisit;
  final int? freeAtMin;

  const StaffNowInfo({
    required this.state,
    required this.label,
    required this.short,
    required this.detail,
    this.currentVisit,
    this.freeAtMin,
  });
}

class StatusBadgeInfo {
  final String label;
  final Color fg;
  final Color bg;
  final Color border;
  final bool isLate;

  const StatusBadgeInfo({
    required this.label,
    required this.fg,
    required this.bg,
    required this.border,
    this.isLate = false,
  });
}

class ClientStats {
  final int visitCount;
  final int totalSpent;
  final int dueAmount;
  final String? lastDateKey;
  final String? favoriteServiceId;
  final List<Visit> upcomingVisits;

  const ClientStats({
    required this.visitCount,
    required this.totalSpent,
    required this.dueAmount,
    this.lastDateKey,
    this.favoriteServiceId,
    required this.upcomingVisits,
  });
}

class OpenSlot {
  final String dateKey;
  final int startMin;
  const OpenSlot({required this.dateKey, required this.startMin});
}
