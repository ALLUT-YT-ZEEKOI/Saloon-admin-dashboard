import '../models/salon_profile.dart';
import '../models/booking_rules.dart';
import 'desk_data.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data';

import '../models/offer_catalog.dart';
import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../theme/app_theme.dart';

/// Shared date, time, currency, and label formatters.
class Fmt {
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _wk = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _wkLong = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String todayKey() => dateKey(DateTime.now());

  static DateTime parseKey(String key) {
    final p = key.split('-').map(int.parse).toList();
    return DateTime(p[0], p[1], p[2]);
  }

  static String addDays(String key, int days) => dateKey(parseKey(key).add(Duration(days: days)));

  static String weekdayShort(String key) => _wk[parseKey(key).weekday - 1];

  static String dateLong(String key) {
    final d = parseKey(key);
    return '${_wkLong[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
  }

  static String relDay(String key) {
    final t = todayKey();
    if (key == t) return 'Today';
    if (key == addDays(t, 1)) return 'Tomorrow';
    if (key == addDays(t, -1)) return 'Yesterday';
    final d = parseKey(key);
    return '${d.day} ${_months[d.month - 1]}';
  }

  static int nowMin() {
    final n = DateTime.now();
    return n.hour * 60 + n.minute;
  }

  static int ceilTo(int value, int step) => ((value + step - 1) ~/ step) * step;

  static int minsAgo(DateTime? dt) {
    if (dt == null) return 0;
    return DateTime.now().difference(dt).inMinutes.clamp(0, 999);
  }

  static String time(int min) {
    final h24 = (min ~/ 60) % 24;
    final m = min % 60;
    final ap = h24 >= 12 ? 'PM' : 'AM';
    final h = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h:${m.toString().padLeft(2, '0')} $ap';
  }

  static String duration(int min) {
    if (min < 60) return '$min min';
    final h = min ~/ 60;
    final m = min % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  static String money(int amount) {
    final s = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final posFromRight = s.length - i;
      buf.write(s[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1 && s.length > 3) {
        if (s.length <= 6 || posFromRight == 4 || posFromRight == 6 || posFromRight == 8) {
          buf.write(',');
        }
      }
    }
    return amount < 0 ? '-₹$buf' : '₹$buf';
  }

  static String plural(int count, String word) => '$count ${count == 1 ? word : '${word}s'}';

  static String greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

/// Central in-memory state store for the FindMyStyle multi-vendor salon prototype.
class SalonStore extends ChangeNotifier {
  final offers = OfferCatalog();
  final List<ServiceItem> services = [];
  final List<StaffMember> staff = [];
  final List<Client> clients = [];
  final List<Visit> visits = [];
  final List<Bill> bills = [];
  int _billSeq = 1000;
  int _idSeq = 1;

  // Auth & UI preferences (generic multi-vendor defaults)
  bool isLoggedIn = false;
  String loggedInUser = 'Partner';
  String loggedInRole = 'Salon Partner';
  bool showGuideOnHome = false;
  bool notifyWalkIns = true;
  bool showGstOnReceipt = false;

  final SharedPreferences? preferences;
  static const _staffKey = 'staffManagementEnabled';
  bool _staffEnabled = false;
  bool get staffManagementEnabled => _staffEnabled;

  Future<bool> setStaffManagement(bool enabled) async {
    _staffEnabled = enabled;
    notifyListeners();
    try {
      return await preferences?.setBool(_staffKey, enabled) ?? true;
    } catch (_) {
      return false;
    }
  }

  static const _billingKey = 'billingEnabled';
  bool _billingEnabled = true;
  bool get billingEnabled => _billingEnabled;

  Future<bool> setBilling(bool enabled) async {
    _billingEnabled = enabled;
    notifyListeners();
    try {
      return await preferences?.setBool(_billingKey, enabled) ?? true;
    } catch (_) {
      return false;
    }
  }

  static const _rulesKey = 'simpleBookingRules';
  late BookingRules _rules;
  BookingRules get rules => _rules;
  int get opening => staffManagementEnabled ? SalonInfo.openMin : rules.opening;
  int get closing => staffManagementEnabled ? SalonInfo.closeMin : rules.closing;

  Future<bool> saveRules(BookingRules value) async {
    if (!value.valid) throw ArgumentError('Invalid booking settings');
    final encoded = value.encode();
    _rules = BookingRules.load(encoded);
    notifyListeners();
    try {
      return await preferences?.setString(_rulesKey, encoded) ?? true;
    } catch (_) {
      return false;
    }
  }

  SalonProfile? profile;

  Future<bool> saveProfile(SalonProfile value) async {
    try {
      final saved = await preferences?.setString('salon.profile', value.encode());
      if (saved != true) return false;
      profile = value;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  SalonStore({this.preferences}) {
    profile = SalonProfile.decode(preferences?.getString('salon.profile'));
    _rules = BookingRules.load(preferences?.getString(_rulesKey));
    _billingEnabled = preferences?.getBool(_billingKey) ?? true;
    _staffEnabled = preferences?.getBool(_staffKey) ?? false;
    _roles.addAll(rolePresets);
    final storedOffers = preferences?.getString('offers.v1');
    if (offers.restore(storedOffers)) _saveOffers();
    offers.addListener(_saveOffers);
    _restoreDesk();
  }

  static const _deskKey = 'desk.v1';

  void _restoreDesk() {
    final source = preferences?.getString(_deskKey);
    if (source == null) return;
    try {
      final data = DeskData.decode(source);
      services.addAll(data.services);
      clients.addAll(data.clients);
      visits.addAll(data.visits);
      bills.addAll(data.bills);
      _billSeq = data.billSeq;
    } catch (error) {
      // Keep the unreadable copy so the next save cannot destroy it.
      preferences?.setString('$_deskKey.unreadable', source);
      debugPrint('Unable to read saved desk data: $error');
    }
  }

  /// Every change to the desk is written to this device.
  @override
  void notifyListeners() {
    super.notifyListeners();
    preferences?.setString(
      _deskKey,
      DeskData(services, clients, visits, bills, _billSeq).encode(),
    );
  }

  Future<void> _saveOffers() async {
    try {
      await preferences?.setString('offers.v1', offers.encode());
    } catch (error) {
      debugPrint('Unable to save promotions: $error');
    }
  }

  @override
  void dispose() {
    offers.dispose();
    super.dispose();
  }

  String _uid(String prefix) => '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_idSeq++}';

  // ------------------------------------------------------------------ Auth & Prefs
  void login({required String username, required String role}) {
    isLoggedIn = true;
    loggedInUser = username.trim().isEmpty ? 'Partner' : username.trim();
    loggedInRole = role;
    notifyListeners();
  }

  static const _sessionKey = 'session.user';

  /// The name kept by "Keep me signed in", if any.
  String? get rememberedUser => preferences?.getString(_sessionKey);

  void rememberUser(String? name) {
    if (name == null) {
      preferences?.remove(_sessionKey);
    } else {
      preferences?.setString(_sessionKey, name);
    }
  }

  void logout() {
    isLoggedIn = false;
    rememberUser(null);
    notifyListeners();
  }

  void setShowGuide(bool value) {
    showGuideOnHome = value;
    notifyListeners();
  }

  void setNotifyWalkIns(bool value) {
    notifyWalkIns = value;
    notifyListeners();
  }

  void setShowGstOnReceipt(bool value) {
    showGstOnReceipt = value;
    notifyListeners();
  }

  // ------------------------------------------------------------------ Lookups
  bool get isSalonOpen {
    final n = Fmt.nowMin();
    return n >= opening && n < closing;
  }

  ServiceItem? serviceById(String id) {
    if (offers.entries.containsKey(id)) return offers.entries[id]!.item;
    for (final s in services) {
      if (s.id == id) return s;
    }
    return null;
  }

  StaffMember? staffById(String? id) {
    if (id == null) return null;
    for (final s in staff) {
      if (s.id == id) return s;
    }
    return null;
  }

  Client? clientById(String id) {
    for (final c in clients) {
      if (c.id == id) return c;
    }
    return null;
  }

  Visit? visitById(String id) {
    for (final v in visits) {
      if (v.id == id) return v;
    }
    return null;
  }

  Bill? billById(String? id) {
    if (id == null) return null;
    for (final b in bills) {
      if (b.id == id) return b;
    }
    return null;
  }

  String clientName(Visit v) => clientById(v.clientId)?.name ?? 'Walk-in client';

  String staffName(String? id) => staffById(id)?.name ?? 'Any stylist';

  int durationOf(List<String> ids) =>
      ids.fold(0, (sum, id) => sum + (serviceById(id)?.durationMin ?? 30));

  int priceOf(List<String> ids) =>
      ids.fold(0, (sum, id) => sum + (serviceById(id)?.effectivePrice ?? 0));

  List<String> get allCategories {
    final cats = <String>[...serviceCategories];
    for (final s in services) {
      if (!cats.contains(s.category) && s.category.trim().isNotEmpty) {
        cats.add(s.category.trim());
      }
    }
    return cats;
  }

  int visitDuration(Visit v) =>
      v.endMin != null ? (v.endMin! - v.startMin).clamp(10, 480) : durationOf(v.serviceIds);

  int visitEnd(Visit v) => v.endMin ?? (v.startMin + durationOf(v.serviceIds));

  String servicesText(List<String> ids) {
    if (ids.isEmpty) return 'Service';
    return ids.map((id) => serviceById(id)?.name ?? 'Service').join(' + ');
  }

  bool isOff(StaffMember s, String key) => s.leaveDays.contains(key);

  // ------------------------------------------------------------------ Queries
  List<Visit> visitsOn(String key) {
    final list = visits.where((v) => v.dateKey == key).toList()
      ..sort((a, b) => a.startMin.compareTo(b.startMin));
    return list;
  }

  List<Visit> waitingQueue() {
    final t = Fmt.todayKey();
    final list = visits
        .where((v) => v.dateKey == t && v.status == VisitStatus.waiting)
        .toList()
      ..sort((a, b) => (a.checkedInAt ?? a.createdAt).compareTo(b.checkedInAt ?? b.createdAt));
    return list;
  }

  List<Bill> paidOn(String key) => bills
      .where((b) => b.isPaid && b.paidAt != null && Fmt.dateKey(b.paidAt!) == key)
      .toList();

  List<Bill> paidSince(String fromKey) => bills
      .where((b) => b.isPaid && b.paidAt != null && Fmt.dateKey(b.paidAt!).compareTo(fromKey) >= 0)
      .toList()
    ..sort((a, b) => (b.paidAt ?? b.createdAt).compareTo(a.paidAt ?? a.createdAt));

  List<Bill> unpaidBills() =>
      bills.where((b) => !b.isPaid).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  int sumTotal(Iterable<Bill> list) => list.fold(0, (a, b) => a + b.total);

  int sumByMethod(Iterable<Bill> list, PaymentMethod m) =>
      sumTotal(list.where((b) => b.method == m));

  StaffNowInfo staffNow(StaffMember s) {
    final t = Fmt.todayKey();
    if (isOff(s, t)) {
      return const StaffNowInfo(
        state: StaffAvailability.off,
        label: 'Off today',
        short: 'Off',
        detail: 'Marked off duty today',
      );
    }
    final active = visitsOn(t).where((v) => v.staffId == s.id && v.status == VisitStatus.inService).toList();
    if (active.isNotEmpty) {
      final cur = active.first;
      final end = visitEnd(cur);
      final left = end - Fmt.nowMin();
      final detail = '${clientName(cur)} · ${servicesText(cur.serviceIds)}';
      return StaffNowInfo(
        state: StaffAvailability.busy,
        label: 'In service',
        short: left > 0 ? '${left}m left' : 'Overtime',
        detail: detail,
        currentVisit: cur,
        freeAtMin: end,
      );
    }
    final upcoming = visitsOn(t)
        .where((v) =>
            v.staffId == s.id &&
            (v.status == VisitStatus.booked || v.status == VisitStatus.waiting))
        .toList();
    final nextText = upcoming.isEmpty
        ? 'Open for walk-ins & bookings'
        : 'Next: ${clientName(upcoming.first)} at ${Fmt.time(upcoming.first.startMin)}';
    return StaffNowInfo(
      state: StaffAvailability.free,
      label: 'Available',
      short: 'Free',
      detail: nextText,
    );
  }

  double staffLoad(String staffId, String key) {
    final span = (SalonInfo.closeMin - SalonInfo.openMin).toDouble();
    final busy = visitsOn(key)
        .where((v) =>
            v.staffId == staffId &&
            v.status != VisitStatus.cancelled &&
            v.status != VisitStatus.noShow)
        .fold(0, (sum, v) => sum + visitDuration(v));
    return (busy / span).clamp(0.0, 1.0);
  }

  bool _reservesTime(Visit visit, String? staffId) {
    if (!visit.isActive) return false;
    if (staffManagementEnabled) return staffId != null && visit.staffId == staffId;
    return visit.kind != VisitKind.walkIn || visit.status != VisitStatus.waiting;
  }

  /// Chairs that are empty right now. A service running past its time still
  /// occupies its chair until the desk finishes it.
  int get freeChairs {
    final busy = visits.where((v) => v.status == VisitStatus.inService).length;
    final free = rules.forDate(Fmt.todayKey()) - busy;
    return free < 0 ? 0 : free;
  }

  DailyCapacity capacityFor(String date, {String? ignoreVisitId}) {
    final reservations = <({int start, int end, Visit visit})>[];
    for (final visit in visits) {
      if (visit.dateKey != date || visit.id == ignoreVisitId) continue;
      if (visit.status == VisitStatus.completed && rules.buffer > 0) {
        final end = visitEnd(visit);
        reservations.add((start: end, end: end + rules.buffer, visit: visit));
      } else if (_reservesTime(visit, null)) {
        reservations.add((start: visit.startMin, end: visitEnd(visit) + rules.buffer, visit: visit));
      }
    }
    return DailyCapacity(rules.forDate(date), rules.buffer, reservations);
  }

  bool canBook(String day, int start, int duration) =>
      (day.compareTo(Fmt.todayKey()) > 0 ||
          (day == Fmt.todayKey() && start >= Fmt.nowMin())) &&
      duration > 0 && start >= opening && start + duration <= closing &&
      capacityFor(day).check(start, duration).free > 0;

  Visit? findClash({
    required String? staffId,
    required String dateKey,
    required int startMin,
    required int durationMin,
    String? ignoreVisitId,
  }) {
    if (!staffManagementEnabled) {
      return capacityFor(dateKey, ignoreVisitId: ignoreVisitId)
          .check(startMin, durationMin).conflict;
    }
    final endMin = startMin + durationMin;
    for (final v in visitsOn(dateKey)) {
      if (v.id == ignoreVisitId) continue;
      if (!_reservesTime(v, staffId)) continue;
      final vEnd = visitEnd(v);
      if (startMin < vEnd && endMin > v.startMin) return v;
    }
    return null;
  }

  /// Include exact release times as well as the regular booking grid.
  List<int> bookingSlotsFor({
    String? staffId,
    required String dateKey,
    required int durMin,
  }) {
    final step = staffManagementEnabled ? 30 : rules.interval;
    final set = <int>{
      for (var m = opening; m + durMin <= closing; m += step) m,
    };
    final ends = staffManagementEnabled
        ? visitsOn(dateKey).where((v) => _reservesTime(v, staffId)).map(visitEnd)
        : capacityFor(dateKey).reservations.map((r) => r.end);
    set.addAll(ends.where((end) => end >= opening && end + durMin <= closing));
    return set.toList()..sort();
  }

  OpenSlot? nextAvailable(String? staffId, String fromKey, int durMin) {
    if (!staffManagementEnabled) {
      final today = Fmt.todayKey();
      for (var offset = 0; offset < 5; offset++) {
        final day = Fmt.addDays(fromKey, offset);
        if (day.compareTo(today) < 0) continue;
        final schedule = capacityFor(day);
        for (final time in bookingSlotsFor(dateKey: day, durMin: durMin)) {
          if (day == today && time < Fmt.nowMin()) continue;
          if (schedule.check(time, durMin).free > 0) {
            return OpenSlot(dateKey: day, startMin: time);
          }
        }
      }
      return null;
    }
    final s = staffById(staffId);
    if (staffManagementEnabled && s == null) return null;
    final t = Fmt.todayKey();
    for (var dayOffset = 0; dayOffset < 5; dayOffset++) {
      final k = Fmt.addDays(fromKey, dayOffset);
      if (staffManagementEnabled && isOff(s!, k)) continue;
      var cursor = k == t
          ? Fmt.ceilTo(Fmt.nowMin().clamp(SalonInfo.openMin, SalonInfo.closeMin), SalonInfo.slotStep)
          : SalonInfo.openMin;
      while (cursor + durMin <= SalonInfo.closeMin) {
        if (findClash(staffId: staffId, dateKey: k, startMin: cursor, durationMin: durMin) == null) {
          return OpenSlot(dateKey: k, startMin: cursor);
        }
        cursor += SalonInfo.slotStep;
      }
    }
    return null;
  }

  ClientStats clientStats(Client c) {
    final cVisits = visits.where((v) => v.clientId == c.id).toList();
    final cBills = bills.where((b) => b.clientId == c.id).toList();
    final paid = cBills.where((b) => b.isPaid).toList();
    final unpaid = cBills.where((b) => !b.isPaid).toList();
    final upcoming = cVisits.where((v) => v.isActive).toList()
      ..sort((a, b) => '${a.dateKey}-${a.startMin}'.compareTo('${b.dateKey}-${b.startMin}'));
    final completed = cVisits.where((v) => v.status == VisitStatus.completed).toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));

    final freq = <String, int>{};
    for (final v in cVisits) {
      for (final sid in v.serviceIds) {
        freq[sid] = (freq[sid] ?? 0) + 1;
      }
    }
    String? favId;
    var best = 0;
    freq.forEach((k, count) {
      if (count > best) {
        best = count;
        favId = k;
      }
    });

    return ClientStats(
      visitCount: cVisits.where((v) => v.status != VisitStatus.cancelled).length,
      totalSpent: sumTotal(paid),
      dueAmount: sumTotal(unpaid),
      lastDateKey: completed.isEmpty ? null : completed.first.dateKey,
      favoriteServiceId: favId,
      upcomingVisits: upcoming,
    );
  }

  StatusBadgeInfo statusOf(Visit v) {
    final isToday = v.dateKey == Fmt.todayKey();
    final late = isToday &&
        v.status == VisitStatus.booked &&
        Fmt.nowMin() > v.startMin + 10;

    if (v.isPending) {
      return const StatusBadgeInfo(
        label: 'New',
        fg: AppColors.gold,
        bg: AppColors.goldSoft,
        border: AppColors.goldBorder,
      );
    }
    if (late) {
      return const StatusBadgeInfo(
        label: 'Late',
        fg: AppColors.danger,
        bg: AppColors.dangerSoft,
        border: AppColors.dangerBorder,
        isLate: true,
      );
    }
    return switch (v.status) {
      VisitStatus.booked => const StatusBadgeInfo(
          label: 'Booked',
          fg: AppColors.primaryDark,
          bg: AppColors.primarySoft,
          border: AppColors.primaryBorder,
        ),
      VisitStatus.waiting => const StatusBadgeInfo(
          label: 'Waiting',
          fg: AppColors.gold,
          bg: AppColors.goldSoft,
          border: AppColors.goldBorder,
        ),
      VisitStatus.inService => const StatusBadgeInfo(
          label: 'In service',
          fg: AppColors.teal,
          bg: AppColors.tealSoft,
          border: Color(0xFFBDE0E6),
        ),
      VisitStatus.completed => const StatusBadgeInfo(
          label: 'Done',
          fg: AppColors.ok,
          bg: AppColors.okSoft,
          border: AppColors.okBorder,
        ),
      VisitStatus.cancelled => const StatusBadgeInfo(
          label: 'Cancelled',
          fg: AppColors.muted,
          bg: AppColors.field,
          border: AppColors.line,
        ),
      VisitStatus.noShow => const StatusBadgeInfo(
          label: 'No show',
          fg: AppColors.danger,
          bg: AppColors.dangerSoft,
          border: AppColors.dangerBorder,
        ),
    };
  }

  // ------------------------------------------------------------------ Mutations
  Client addClient({required String name, required String phone, String note = ''}) {
    final c = Client(
      id: _uid('c'),
      name: name.trim(),
      phone: phone.trim(),
      note: note.trim(),
      createdAt: DateTime.now(),
    );
    clients.insert(0, c);
    notifyListeners();
    return c;
  }

  void updateClient(String id, {required String name, required String phone, String note = ''}) {
    final c = clientById(id);
    if (c == null) return;
    c.name = name.trim();
    c.phone = phone.trim();
    c.note = note.trim();
    notifyListeners();
  }

  Visit addWalkIn({
    required String clientId,
    required List<String> serviceIds,
    String? staffId,
    required bool startImmediately,
    String note = '',
  }) {
    final now = DateTime.now();
    final nMin = Fmt.nowMin();
    if (!staffManagementEnabled && startImmediately &&
        (freeChairs == 0 ||
            capacityFor(Fmt.todayKey()).check(nMin, durationOf(serviceIds)).free == 0)) {
      startImmediately = false;
    }
    final v = Visit(
      id: _uid('v'),
      kind: VisitKind.walkIn,
      clientId: clientId,
      staffId: staffManagementEnabled ? staffId : null,
      dateKey: Fmt.todayKey(),
      startMin: nMin,
      endMin: nMin + durationOf(serviceIds),
      serviceIds: List<String>.from(serviceIds),
      status: startImmediately ? VisitStatus.inService : VisitStatus.waiting,
      note: note.trim(),
      createdAt: now,
      checkedInAt: now,
      startedAt: startImmediately ? now : null,
    );
    visits.add(v);
    notifyListeners();
    return v;
  }

  List<Visit> onlineBookings() {
    final list = visits
        .where((v) => v.kind == VisitKind.online && v.status != VisitStatus.cancelled)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<Visit> pendingOnline() => visits.where((v) => v.isPending).toList()
    ..sort((a, b) => '${a.dateKey}${a.startMin.toString().padLeft(4, '0')}'
        .compareTo('${b.dateKey}${b.startMin.toString().padLeft(4, '0')}'));

  void confirmBooking(String visitId) {
    final v = visitById(visitId);
    if (v == null || !v.isPending) return;
    v.confirmed = true;
    notifyListeners();
  }

  Visit addBooking({
    required String clientId,
    required String dateKey,
    required int startMin,
    required List<String> serviceIds,
    String? staffId,
    String note = '',
    bool online = false,
  }) {
    if (!staffManagementEnabled && !canBook(dateKey, startMin, durationOf(serviceIds))) {
      throw StateError('This salon slot is already booked.');
    }
    final v = Visit(
      id: _uid('v'),
      kind: online ? VisitKind.online : VisitKind.booking,
      // Entered by the desk itself, so there is nothing left to accept.
      confirmed: true,
      clientId: clientId,
      staffId: staffManagementEnabled ? staffId : null,
      dateKey: dateKey,
      startMin: startMin,
      endMin: startMin + durationOf(serviceIds),
      serviceIds: List<String>.from(serviceIds),
      status: VisitStatus.booked,
      note: note.trim(),
      createdAt: DateTime.now(),
    );
    visits.add(v);
    notifyListeners();
    return v;
  }

  void checkIn(String visitId) {
    final v = visitById(visitId);
    if (v == null || v.status != VisitStatus.booked) return;
    v.confirmed = true;
    v.status = VisitStatus.waiting;
    v.checkedInAt = DateTime.now();
    notifyListeners();
  }

  bool startService(String visitId, {String? staffId}) {
    final v = visitById(visitId);
    final now = DateTime.now();
    final day = Fmt.dateKey(now);
    if (v == null || v.dateKey != day ||
        (v.status != VisitStatus.booked && v.status != VisitStatus.waiting)) {
      return false;
    }
    final start = now.hour * 60 + now.minute;
    final duration = durationOf(v.serviceIds);
    bool available(String? id) => findClash(
      staffId: id, dateKey: day, startMin: start, durationMin: duration,
      ignoreVisitId: v.id,
    ) == null;

    if (staffManagementEnabled) {
      final requested = staffId ?? v.staffId;
      final member = staff.where((s) =>
          (requested == null || requested == s.id) &&
          !isOff(s, day) && available(s.id) &&
          !visits.any((other) => other.id != v.id && other.dateKey == day &&
              other.staffId == s.id && other.status == VisitStatus.inService)).firstOrNull;
      if (member == null) {
        checkIn(visitId);
        return false;
      }
      v.staffId = member.id;
    } else if (freeChairs == 0 || !available(null)) {
      checkIn(visitId);
      return false;
    }
    v.confirmed = true;
    v.checkedInAt ??= now;
    v.startedAt = now;
    v.startMin = start;
    v.endMin = start + duration;
    v.status = VisitStatus.inService;
    notifyListeners();
    return true;
  }

  bool canExtendTime(Visit visit, int minutes) {
    final end = visitEnd(visit);
    return visit.status == VisitStatus.inService && minutes > 0 &&
        end + minutes <= closing &&
        findClash(staffId: visit.staffId, dateKey: visit.dateKey,
          startMin: end, durationMin: minutes, ignoreVisitId: visit.id) == null;
  }

  bool extendTime(String visitId, int minutes) {
    final visit = visitById(visitId);
    if (visit == null || !canExtendTime(visit, minutes)) return false;
    visit.endMin = visitEnd(visit) + minutes;
    notifyListeners();
    return true;
  }

  void assignStaff(String visitId, String? staffId) {
    if (!staffManagementEnabled) return;
    final v = visitById(visitId);
    if (v == null) return;
    v.staffId = staffId;
    notifyListeners();
  }

  Visit? checkExtendClash(String visitId, List<String> extraServiceIds) {
    final v = visitById(visitId);
    if (v == null || (staffManagementEnabled && v.staffId == null) || extraServiceIds.isEmpty) return null;
    final extraDur = durationOf(extraServiceIds);
    final curEnd = visitEnd(v);
    return findClash(
      staffId: v.staffId,
      dateKey: v.dateKey,
      startMin: curEnd,
      durationMin: extraDur,
      ignoreVisitId: v.id,
    );
  }

  List<StaffMember> findFreeStaffForWindow({
    required String dateKey,
    required int startMin,
    required int durationMin,
    String? excludeStaffId,
  }) {
    return staff.where((s) {
      if (s.id == excludeStaffId) return false;
      if (isOff(s, dateKey)) return false;
      return findClash(
            staffId: s.id,
            dateKey: dateKey,
            startMin: startMin,
            durationMin: durationMin,
          ) ==
          null;
    }).toList();
  }

  void extendVisit(String visitId, List<String> extraServiceIds) {
    final v = visitById(visitId);
    if (v == null || extraServiceIds.isEmpty) return;
    if (!staffManagementEnabled && checkExtendClash(visitId, extraServiceIds) != null) return;
    v.endMin = visitEnd(v) + durationOf(extraServiceIds);
    v.serviceIds.addAll(extraServiceIds);
    notifyListeners();
  }

  int extendAndShiftClashes(String visitId, List<String> extraServiceIds) {
    final v = visitById(visitId);
    if (!staffManagementEnabled || v == null || extraServiceIds.isEmpty) return 0;
    v.endMin = visitEnd(v) + durationOf(extraServiceIds);
    v.serviceIds.addAll(extraServiceIds);

    var shiftedCount = 0;
    if (!staffManagementEnabled || v.staffId != null) {
      final sameDay = visitsOn(v.dateKey)
          .where((o) => o.id != v.id && _reservesTime(o, v.staffId))
          .toList()
        ..sort((a, b) => a.startMin.compareTo(b.startMin));

      var minAllowedStart = visitEnd(v);
      for (final other in sameDay) {
        if (other.startMin >= v.startMin && other.startMin < minAllowedStart) {
          final dur = visitDuration(other);
          other.startMin = minAllowedStart;
          other.endMin = minAllowedStart + dur;
          minAllowedStart = other.endMin!;
          shiftedCount++;
        } else if (other.startMin >= minAllowedStart) {
          minAllowedStart = visitEnd(other);
        }
      }
    }
    notifyListeners();
    return shiftedCount;
  }

  Visit? splitExtendToStaff({
    required String visitId,
    required List<String> extraServiceIds,
    required String newStaffId,
  }) {
    final v = visitById(visitId);
    if (v == null || extraServiceIds.isEmpty) return null;
    final start = visitEnd(v);
    final created = Visit(
      id: _uid('v'),
      kind: v.kind,
      clientId: v.clientId,
      staffId: newStaffId,
      dateKey: v.dateKey,
      startMin: start,
      endMin: start + durationOf(extraServiceIds),
      serviceIds: List<String>.from(extraServiceIds),
      status: VisitStatus.booked,
      note: 'Added from ${Fmt.time(v.startMin)} visit',
      createdAt: DateTime.now(),
    );
    visits.add(created);
    notifyListeners();
    return created;
  }

  void cancelVisit(String visitId, {bool noShow = false}) {
    final v = visitById(visitId);
    if (v == null) return;
    v.status = noShow ? VisitStatus.noShow : VisitStatus.cancelled;
    notifyListeners();
  }

  Bill finishAndCreateBill({
    required String visitId,
    required List<BillItem> items,
    required bool isPaid,
    PaymentMethod? method,
  }) {
    final v = visitById(visitId)!;
    final now = DateTime.now();
    final total = items.fold<int>(0, (a, x) => a + x.price);
    final bill = Bill(
      id: _uid('b'),
      no: ++_billSeq,
      visitId: v.id,
      clientId: v.clientId,
      staffId: v.staffId,
      items: items,
      total: total,
      isPaid: isPaid,
      method: isPaid ? method : null,
      createdAt: now,
      paidAt: isPaid ? now : null,
    );
    bills.insert(0, bill);
    v.billId = bill.id;
    // History should show what was really done, extras included.
    v.serviceIds = [for (final item in items) item.serviceId];
    _completeVisit(v, now);
    return bill;
  }

  void finishWithoutBill(Visit visit) {
    if (billingEnabled || visit.status != VisitStatus.inService) return;
    _completeVisit(visit, DateTime.now());
  }

  void _completeVisit(Visit v, DateTime now) {
    v.status = VisitStatus.completed;
    v.finishedAt = now;
    v.endMin = Fmt.nowMin().clamp(v.startMin, 1440);
    notifyListeners();
  }

  void collectPayment(String billId, PaymentMethod method) {
    final b = billById(billId);
    if (b == null) return;
    b.isPaid = true;
    b.method = method;
    b.paidAt = DateTime.now();
    notifyListeners();
  }

  void toggleStaffDuty(String staffId) {
    final s = staffById(staffId);
    if (s == null) return;
    final t = Fmt.todayKey();
    if (s.leaveDays.contains(t)) {
      s.leaveDays.remove(t);
    } else {
      s.leaveDays.add(t);
    }
    notifyListeners();
  }

  final _roles = <String>[];
  List<String> get staffRoles => List.unmodifiable(_roles);

  String? saveRole(String value, {String? previous}) {
    final name = value.trim();
    if (name.isEmpty) return 'Enter a role name';
    if (_roles.any((r) => r != previous && r.toLowerCase() == name.toLowerCase())) {
      return 'This role already exists';
    }
    if (previous == null) {
      _roles.add(name);
    } else {
      final index = _roles.indexOf(previous);
      if (index < 0) return 'Role no longer exists';
      _roles[index] = name;
      for (final member in staff.where((s) => s.roles.contains(previous))) {
        member.roles = Set.unmodifiable(
          member.roles.map((r) => r == previous ? name : r),
        );
      }
    }
    notifyListeners();
    return null;
  }

  void setExtraOvertime(StaffMember member, String day, int minutes) {
    if (minutes < 0 || minutes + (member.workLog[day]?.worked ?? 0) > 1440) {
      throw ArgumentError('Invalid overtime');
    }
    if (minutes == 0) {
      member.extraOvertime.remove(day);
    } else {
      member.extraOvertime[day] = minutes;
    }
    notifyListeners();
  }

  void recordHours(StaffMember member, String day, WorkShift? hours) {
    if (hours == null) {
      member.workLog.remove(day);
    } else {
      if (!hours.valid || hours.worked + (member.extraOvertime[day] ?? 0) > 1440) {
        throw ArgumentError('Invalid work hours');
      }
      member.workLog[day] = hours;
    }
    notifyListeners();
  }

  StaffMember addStaff({
    WorkShift? shift,
    required String name,
    required Set<String> roles,
    required Set<String> taskIds,
    required Uint8List? photo,
    String phone = '',
    required Color hue,
  }) {
    final s = StaffMember(
      id: _uid('st'),
      shift: shift,
      name: name.trim(),
      roles: roles,
      taskIds: taskIds,
      photo: photo,
      phone: phone.trim(),
      hue: hue,
    );
    staff.add(s);
    notifyListeners();
    return s;
  }

  void updateStaff(
    String id, {
    required WorkShift? shift,
    required String name,
    required Set<String> roles,
    required Set<String> taskIds,
    required Uint8List? photo,
    String phone = '',
    required Color hue,
  }) {
    final s = staffById(id);
    if (s == null) return;
    s.name = name.trim();
    s.roles = Set.unmodifiable(roles);
    s.taskIds = Set.of(taskIds);
    s.photo = photo;
    s.shift = shift;
    s.phone = phone.trim();
    s.hue = hue;
    notifyListeners();
  }

  ServiceItem addService({
    required String name,
    required String category,
    required int durationMin,
    required int price,
    int? offerPercent,
    String note = '',
    String offerValidUntil = '',
  }) {
    final s = ServiceItem(
      id: _uid('sv'),
      name: name.trim(),
      category: category.trim(),
      durationMin: durationMin,
      price: price,
      offerPercent: offerPercent,
      note: note.trim(),
      offerValidUntil: offerValidUntil.trim(),
    );
    services.add(s);
    notifyListeners();
    return s;
  }

  void updateService(
    String id, {
    required String name,
    required String category,
    required int durationMin,
    required int price,
    int? offerPercent,
    String note = '',
    String offerValidUntil = '',
  }) {
    final s = serviceById(id);
    if (s == null) return;
    s.name = name.trim();
    s.category = category.trim();
    s.durationMin = durationMin;
    s.price = price;
    s.offerPercent = offerPercent;
    s.note = note.trim();
    s.offerValidUntil = offerValidUntil.trim();
    notifyListeners();
  }

  /// Refused while a visit still to be billed uses the service.
  bool deleteService(String id) {
    if (visits.any((v) => v.isActive && v.serviceIds.contains(id))) return false;
    services.removeWhere((s) => s.id == id);
    for (final member in staff) {
      member.taskIds.remove(id);
    }
    notifyListeners();
    return true;
  }
}
