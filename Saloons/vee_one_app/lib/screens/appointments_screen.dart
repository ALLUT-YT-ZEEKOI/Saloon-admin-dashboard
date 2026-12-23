import '../widgets/visit_actions.dart';
import '../widgets/capacity_panel.dart';
import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../sheets/billing_sheets.dart';
import '../sheets/book_appointment_sheet.dart';
import '../sheets/detail_sheets.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AppointmentsScreen extends StatefulWidget {
  final SalonStore store;

  const AppointmentsScreen({super.key, required this.store});

  @override
  State<AppointmentsScreen> createState() => AppointmentsScreenState();
}

class AppointmentsScreenState extends State<AppointmentsScreen> {
  late String _selectedDate;
  String _viewMode = 'schedule'; // schedule | stylists
  String _statusFilter = 'all'; // all | online | upcoming | active | done
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedDate = Fmt.todayKey();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCalendar() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: Fmt.parseKey(_selectedDate),
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _selectedDate = Fmt.dateKey(picked));
    }
  }

  String _dayPeriod(int startMin) {
    if (startMin < 12 * 60) return 'Morning';
    if (startMin < 17 * 60) return 'Afternoon';
    return 'Evening';
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final todayKey = Fmt.todayKey();
    final isToday = _selectedDate == todayKey;

    // 14-day rolling strip centered slightly around today (yesterday + next 12 days)
    final baseStart = Fmt.addDays(todayKey, -1);
    final stripDays = List.generate(14, (i) => Fmt.addDays(baseStart, i));
    if (!stripDays.contains(_selectedDate)) {
      stripDays.insert(0, _selectedDate);
    }

    final allDayVisits = store.visitsOn(_selectedDate);
    final nonCancelled = allDayVisits.where((v) => v.status != VisitStatus.cancelled).toList();
    final activeCount = allDayVisits.where((v) => v.isActive).length;
    final inChairCount = allDayVisits.where((v) => v.status == VisitStatus.inService).length;
    final waitingCount = allDayVisits.where((v) => v.status == VisitStatus.waiting).length;
    final onlineCount = allDayVisits.where((v) => v.kind == VisitKind.online && v.status != VisitStatus.cancelled).length;
    final doneCount = allDayVisits.where((v) => v.status == VisitStatus.completed).length;

    final q = _searchCtrl.text.trim().toLowerCase();
    final filteredVisits = allDayVisits.where((v) {
      switch (_statusFilter) {
        case 'online':
          if (v.kind != VisitKind.online) return false;
          break;
        case 'upcoming':
          if (v.status != VisitStatus.booked && v.status != VisitStatus.waiting) return false;
          break;
        case 'active':
          if (v.status != VisitStatus.inService) return false;
          break;
        case 'done':
          if (v.status != VisitStatus.completed &&
              v.status != VisitStatus.cancelled &&
              v.status != VisitStatus.noShow) {
            return false;
          }
          break;
      }
      if (q.isNotEmpty) {
        final hay =
            '${store.clientName(v)} ${store.staffManagementEnabled ? store.staffName(v.staffId) : ''} ${store.servicesText(v.serviceIds)}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    // Group visits into Morning / Afternoon / Evening
    final groups = <String, List<Visit>>{
      'Morning': [],
      'Afternoon': [],
      'Evening': [],
    };
    for (final v in filteredVisits) {
      groups[_dayPeriod(v.startMin)]!.add(v);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        // 1. Clear Header with Month, Today Jump & Primary Book Button
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bookings',
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    '${Fmt.relDay(_selectedDate)} · ${Fmt.dateLong(_selectedDate)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (!isToday) ...[
              TextButton(
                onPressed: () => setState(() => _selectedDate = todayKey),
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.goldSoft,
                  foregroundColor: AppColors.gold,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  shape: const StadiumBorder(),
                ),
                child: const Text('Today', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 6),
            ],
            IconButton(
              onPressed: _openCalendar,
              tooltip: 'Open calendar',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.line),
                minimumSize: const Size(40, 40),
              ),
              icon: const Icon(Icons.calendar_month_outlined, size: 19, color: AppColors.primary),
            ),
            ...[
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => showBookAppointmentSheet(
                  context,
                  store,
                  preselectedDateKey: _selectedDate,
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Book', style: TextStyle(fontSize: 13)),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),

        // 2. Clean 14-Day Horizontal Date Picker Strip
        Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Row(
                  children: [
                    const Text(
                      'Pick a day',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink2,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.gold,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'Has bookings',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 70,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: stripDays.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 7),
                  itemBuilder: (_, i) {
                    final dk = stripDays[i];
                    final d = Fmt.parseKey(dk);
                    final selected = dk == _selectedDate;
                    final dayIsToday = dk == todayKey;
                    final count = store
                        .visitsOn(dk)
                        .where((v) => v.status != VisitStatus.cancelled)
                        .length;
                    return InkWell(
                      onTap: () => setState(() => _selectedDate = dk),
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 52,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : dayIsToday
                                  ? AppColors.primarySoft
                                  : AppColors.bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : dayIsToday
                                    ? AppColors.primaryBorder
                                    : Colors.transparent,
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              Fmt.weekdayShort(dk).toUpperCase(),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? AppColors.cream.withValues(alpha: 0.78)
                                    : AppColors.muted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${d.day}',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? Colors.white
                                    : dayIsToday
                                        ? AppColors.primary
                                        : AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (count > 0)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  count.clamp(1, 3),
                                  (_) => Container(
                                    width: 4.5,
                                    height: 4.5,
                                    margin: const EdgeInsets.symmetric(horizontal: 1.2),
                                    decoration: BoxDecoration(
                                      color: selected ? AppColors.goldLight : AppColors.gold,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              )
                            else
                              const SizedBox(height: 4.5),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3. Clear 3-Column Day Summary
        Row(
          children: [
            _DaySummaryPill(
              label: 'Total',
              value: '${nonCancelled.length}',
              color: AppColors.primary,
              bg: AppColors.primarySoft,
            ),
            const SizedBox(width: 8),
            _DaySummaryPill(
              label: 'Active',
              value: '$activeCount',
              color: AppColors.gold,
              bg: AppColors.goldSoft,
            ),
            const SizedBox(width: 8),
            _DaySummaryPill(
              label: 'Done',
              value: '$doneCount',
              color: AppColors.ok,
              bg: AppColors.okSoft,
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (!store.staffManagementEnabled && _selectedDate.compareTo(todayKey) >= 0)
          CapacityPanel(store: store, day: _selectedDate),
        if (store.staffManagementEnabled) ...[
          // 4. Full-Width View Switcher (Schedule vs By Stylist)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                _ViewSwitchTab(
                  icon: Icons.view_agenda_rounded,
                  label: 'Schedule',
                  active: _viewMode == 'schedule',
                  onTap: () => setState(() => _viewMode = 'schedule'),
                ),
                _ViewSwitchTab(
                  icon: Icons.groups_rounded,
                  label: 'By Stylist',
                  active: _viewMode == 'stylists',
                  onTap: () => setState(() => _viewMode = 'stylists'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

        ],
        // 5. Schedule View (Grouped Morning / Afternoon / Evening + Status Filters + Search)
        if (!store.staffManagementEnabled || _viewMode == 'schedule') ...[
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: store.staffManagementEnabled ? 'Search client, stylist or service...' : 'Search client or service...',
              prefixIcon: const Icon(Icons.search_rounded, size: 19, color: AppColors.primary),
              suffixIcon: q.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.line),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChipPill(
                  label: 'All (${allDayVisits.length})',
                  active: _statusFilter == 'all',
                  onTap: () => setState(() => _statusFilter = 'all'),
                ),
                ...[
                  const SizedBox(width: 7),
                  _FilterChipPill(
                    label: 'Online ($onlineCount)',
                    active: _statusFilter == 'online',
                    onTap: () => setState(() => _statusFilter = 'online'),
                  ),
                ],
                const SizedBox(width: 7),
                _FilterChipPill(
                  label: 'Upcoming (${allDayVisits.where((v) => v.status == VisitStatus.booked).length + waitingCount})',
                  active: _statusFilter == 'upcoming',
                  onTap: () => setState(() => _statusFilter = 'upcoming'),
                ),
                const SizedBox(width: 7),
                _FilterChipPill(
                  label: 'In chair ($inChairCount)',
                  active: _statusFilter == 'active',
                  onTap: () => setState(() => _statusFilter = 'active'),
                ),
                const SizedBox(width: 7),
                _FilterChipPill(
                  label: 'Done ($doneCount)',
                  active: _statusFilter == 'done',
                  onTap: () => setState(() => _statusFilter = 'done'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (filteredVisits.isEmpty)
            EmptyStateCard(
              icon: Icons.event_available_rounded,
              title: allDayVisits.isEmpty
                  ? 'No bookings on ${Fmt.relDay(_selectedDate)}'
                  : 'No matching bookings',
              message: allDayVisits.isEmpty
                  ? 'Tap Book to choose a date, service and time.'
                  : 'Try switching the status filter or clearing your search.',
              actionLabel: 'Book appointment',
              onAction: () => showBookAppointmentSheet(
                context,
                store,
                preselectedDateKey: _selectedDate,
              ),
            )
          else
            ...groups.entries.where((e) => e.value.isNotEmpty).map((entry) {
              final period = entry.key;
              final list = entry.value;
              final (icon, rangeText) = switch (period) {
                'Morning' => (Icons.wb_sunny_outlined, '9 AM – 12 PM'),
                'Afternoon' => (Icons.light_mode_outlined, '12 PM – 5 PM'),
                _ => (Icons.nights_stay_outlined, '5 PM – 9 PM'),
              };
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
                    child: Row(
                      children: [
                        Icon(icon, size: 15, color: AppColors.gold),
                        const SizedBox(width: 6),
                        Text(
                          period,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          store.staffManagementEnabled ? rangeText : '',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.muted,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.field,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${list.length}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...list.map((v) => Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: _CalendarBookingCard(store: store, visit: v),
                      )),
                  const SizedBox(height: 6),
                ],
              );
            }),
        ] else ...[
          // 6. By-Stylist Chronological Slot Lanes with Exact End Time & "Next Free" Booking
          ...store.staff.map((s) {
            final off = store.isOff(s, _selectedDate);
            final mine = nonCancelled.where((v) => v.staffId == s.id).toList();
            final nextFree = off ? null : store.nextAvailable(s.id, _selectedDate, 30);
            final nextFreeToday = nextFree != null && nextFree.dateKey == _selectedDate;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Stylist Header + Next Free Badge
                      Row(
                        children: [
                          PersonAvatar(
                            photo: s.photo,
                            name: s.name,
                            color: s.hue,
                            size: 40,
                            status: off ? StaffAvailability.off : store.staffNow(s).state,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.name,
                                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  off ? 'Off duty' : '${s.role} · ${Fmt.plural(mine.length, 'booking')}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          if (off)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.field,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                'Off duty',
                                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.muted),
                              ),
                            )
                          else if (nextFreeToday)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.okSoft,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: AppColors.okBorder),
                              ),
                              child: Text(
                                'Free ${Fmt.time(nextFree.startMin)}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ok,
                                ),
                              ),
                            ),
                        ],
                      ),

                      if (!off) ...[
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        if (mine.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_outline_rounded, size: 16, color: AppColors.ok),
                                const SizedBox(width: 6),
                                Text(
                                  'All slots open on ${Fmt.relDay(_selectedDate)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ok,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...mine.map((v) {
                            final st = store.statusOf(v);
                            final endMin = store.visitEnd(v);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => showVisitDetailSheet(context, store, v.id),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: st.bg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: st.border),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 68,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              Fmt.time(v.startMin),
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: st.fg,
                                              ),
                                            ),
                                            Text(
                                              'to ${Fmt.time(endMin)}',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: 1,
                                        height: 26,
                                        color: st.border,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              store.clientName(v),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.ink,
                                              ),
                                            ),
                                            Text(
                                              '${store.servicesText(v.serviceIds)} · ${Fmt.duration(store.visitDuration(v))}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      StatusPill(status: st, compact: true),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),

                        // One-tap button to book this stylist's next free slot!
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => showBookAppointmentSheet(
                            context,
                            store,
                            preselectedStaffId: s.id,
                            preselectedDateKey: _selectedDate,
                            preselectedTimeMin: nextFreeToday ? nextFree.startMin : null,
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.primaryBorder),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.add_circle_outline_rounded, size: 16, color: AppColors.primary),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    nextFreeToday
                                        ? 'Book next free slot (${Fmt.time(nextFree.startMin)})'
                                        : 'Book a slot with ${s.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _DaySummaryPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bg;

  const _DaySummaryPill({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
              child: Text(
                value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewSwitchTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ViewSwitchTab({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? Colors.white : AppColors.muted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : AppColors.ink2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterChipPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.line,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.primary : AppColors.ink2,
          ),
        ),
      ),
    );
  }
}

/// Crystal-clear calendar booking card showing exact Start → End time range,
/// vertical status indicator bar, stylist, duration, price, and next action.
class _CalendarBookingCard extends StatelessWidget {
  final SalonStore store;
  final Visit visit;

  const _CalendarBookingCard({required this.store, required this.visit});

  @override
  Widget build(BuildContext context) {
    final st = store.statusOf(visit);
    final bill = store.billById(visit.billId);
    final price = bill?.total ?? store.priceOf(visit.serviceIds);
    final dur = store.visitDuration(visit);
    final endMin = store.visitEnd(visit);
    final staff = store.staffById(visit.staffId);

    Widget actionButton() {
      switch (visit.status) {
        case VisitStatus.booked:
        case VisitStatus.waiting:
        case VisitStatus.inService:
          return VisitActions(store: store, visit: visit);
        case VisitStatus.completed:
          if (!store.billingEnabled || bill == null) return const SizedBox.shrink();
          if (!bill.isPaid) {
            return FilledButton(
              onPressed: () => showCollectPaymentSheet(context, store, bill),
              style: _btnStyle(AppColors.danger, Colors.white),
              child: const Text('Collect'),
            );
          }
          return OutlinedButton(
            onPressed: () => showReceiptSheet(context, store, bill),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 30),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              textStyle: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Receipt'),
          );
        case VisitStatus.cancelled:
        case VisitStatus.noShow:
          return const SizedBox.shrink();
      }
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showVisitDetailSheet(context, store, visit.id),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(width: 4.5, color: st.fg)),
          ),
          child: Row(
            children: [
              const SizedBox(width: 4.5),

              // Dedicated Start → End time column
              Container(
                width: 76,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                color: AppColors.bg.withValues(alpha: 0.7),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      Fmt.time(visit.startMin),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'to',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.faint,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Fmt.time(endMin),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),

              Container(width: 1, height: 60, color: AppColors.lineSoft),

              // Main booking info + action
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    store.clientName(visit),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                if (visit.kind == VisitKind.online) ...[
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(color: AppColors.primaryBorder),
                                    ),
                                    child: const Text(
                                      'ONLINE',
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ] else if (visit.kind == VisitKind.walkIn) ...[
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: AppColors.tealSoft,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: const Text(
                                      'WALK-IN',
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.teal,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusPill(status: st, compact: true),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${store.servicesText(visit.serviceIds)} · ${Fmt.duration(dur)} · ${Fmt.money(price)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.muted,
                          height: 1.3,
                        ),
                      ),
                      if (store.staffManagementEnabled) ...[
                        const SizedBox(height: 9),
                        Row(children: [
                          PersonAvatar(photo: staff?.photo, name: staff?.name ?? 'Any',
                              color: staff?.hue ?? AppColors.muted, size: 22),
                          const SizedBox(width: 6),
                          Expanded(child: Text(staff?.name ?? 'Any stylist',
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5, color: AppColors.ink2))),
                        ]),
                      ],
                      const SizedBox(height: 8),
                      actionButton(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ButtonStyle _btnStyle(Color bg, Color fg) => ButtonStyle(
        backgroundColor: WidgetStatePropertyAll(bg),
        foregroundColor: WidgetStatePropertyAll(fg),
        minimumSize: const WidgetStatePropertyAll(Size(0, 30)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
