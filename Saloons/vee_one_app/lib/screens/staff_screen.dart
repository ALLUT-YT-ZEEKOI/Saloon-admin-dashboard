import '../widgets/staff_hours.dart';
import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../sheets/book_appointment_sheet.dart';
import '../sheets/detail_sheets.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class StaffScreen extends StatefulWidget {
  final SalonStore store;
  final VoidCallback onOpenServices;

  const StaffScreen({
    super.key,
    required this.store,
    required this.onOpenServices,
  });

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  String _filter = 'all'; // all | free | busy | off
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final t = Fmt.todayKey();
    final states = store.staff.map((s) => (s, store.staffNow(s))).toList();
    final freeCount = states.where((e) => e.$2.state == StaffAvailability.free).length;
    final busyCount = states.where((e) => e.$2.state == StaffAvailability.busy).length;
    final offCount = states.where((e) => e.$2.state == StaffAvailability.off).length;
    final teamSales = store.sumTotal(store.paidOn(t));

    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = states.where((e) {
      final (s, info) = e;
      if (_filter == 'free' && info.state != StaffAvailability.free) return false;
      if (_filter == 'busy' && info.state != StaffAvailability.busy) return false;
      if (_filter == 'off' && info.state != StaffAvailability.off) return false;
      if (q.isNotEmpty) {
        final tasks = s.taskIds.map((id) => store.serviceById(id)?.name).join(' ');
        final hay = '${s.name} ${s.role} ${s.phone} $tasks'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        // 1. Clean Header
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Staff',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    '${store.staff.length} team members · $freeCount free right now',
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
            IconButton(
              onPressed: widget.onOpenServices,
              tooltip: 'Services & prices',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.line),
                minimumSize: const Size(40, 40),
              ),
              icon: const Icon(Icons.sell_outlined, size: 19, color: AppColors.primary),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => showStaffFormSheet(context, store),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
              label: const Text('Add', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 14),

        OutlinedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => TeamHoursScreen(store: store),
          )),
          icon: const Icon(Icons.more_time),
          label: const Text('Staff hours & overtime'),
        ),
        const SizedBox(height: 12),
        // 2. Executive Team Status & Sales Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF4C2860),
                AppColors.primary,
                Color(0xFF2B1437),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.22),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              _TeamDotStat(const Color(0xFF4ADE80), '$freeCount', 'Free'),
              _TeamDotStat(AppColors.goldLight, '$busyCount', 'Busy'),
              _TeamDotStat(AppColors.darkMuted, '$offCount', 'Off'),
              if (store.billingEnabled) ...[
                Container(width: 1, height: 34, color: Colors.white.withValues(alpha: 0.16)),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'TEAM SALES TODAY',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: AppColors.cream.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Fmt.money(teamSales),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Search + Quick Availability Filter Pills
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search staff by name or role...',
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
              _StaffFilterPill(
                label: 'All (${states.length})',
                active: _filter == 'all',
                onTap: () => setState(() => _filter = 'all'),
              ),
              const SizedBox(width: 7),
              _StaffFilterPill(
                label: 'Free ($freeCount)',
                active: _filter == 'free',
                dotColor: AppColors.ok,
                onTap: () => setState(() => _filter = 'free'),
              ),
              const SizedBox(width: 7),
              _StaffFilterPill(
                label: 'Busy ($busyCount)',
                active: _filter == 'busy',
                dotColor: AppColors.gold,
                onTap: () => setState(() => _filter = 'busy'),
              ),
              const SizedBox(width: 7),
              _StaffFilterPill(
                label: 'Off ($offCount)',
                active: _filter == 'off',
                dotColor: AppColors.faint,
                onTap: () => setState(() => _filter = 'off'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Clean, Compact Staff List Cards
        if (filtered.isEmpty)
          EmptyStateCard(
            icon: Icons.groups_outlined,
            title: 'No matching staff',
            message: 'Try clearing the filter or add a new team member.',
            actionLabel: 'Add staff member',
            onAction: () => showStaffFormSheet(context, store),
          )
        else
          ...filtered.map((entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CompactStaffCard(
                  store: store,
                  member: entry.$1,
                  info: entry.$2,
                ),
              )),

        const SizedBox(height: 4),
        // Add staff quick footer button
        InkWell(
          onTap: () => showStaffFormSheet(context, store),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.primarySoft.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.primaryBorder),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.person_add_alt_1_rounded, color: AppColors.primary, size: 19),
                SizedBox(width: 8),
                Text(
                  'Add new staff member',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TeamDotStat extends StatelessWidget {
  final Color color;
  final String value;
  final String label;
  const _TeamDotStat(this.color, this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7.5,
                height: 7.5,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.cream.withValues(alpha: 0.68),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffFilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final Color? dotColor;
  final VoidCallback onTap;

  const _StaffFilterPill({
    required this.label,
    required this.active,
    this.dotColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.line,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: active ? AppColors.goldLight : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppColors.ink2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean, compact, admin-friendly staff card showing status, quick duty toggle,
/// key daily numbers, and one-tap actions. Tap card for full details sheet.
class _CompactStaffCard extends StatelessWidget {
  final SalonStore store;
  final StaffMember member;
  final StaffNowInfo info;

  const _CompactStaffCard({
    required this.store,
    required this.member,
    required this.info,
  });

  @override
  Widget build(BuildContext context) {
    final t = Fmt.todayKey();
    final onDuty = !store.isOff(member, t);
    final mine = store
        .visitsOn(t)
        .where((v) =>
            v.staffId == member.id &&
            v.status != VisitStatus.cancelled &&
            v.status != VisitStatus.noShow)
        .toList();
    final served = mine.where((v) => v.status == VisitStatus.completed).length;
    final upcomingCount = mine.where((v) => v.status == VisitStatus.booked || v.status == VisitStatus.waiting).length;
    final sales = store.sumTotal(store.paidOn(t).where((b) => b.staffId == member.id));
    final nx = onDuty ? store.nextAvailable(member.id, t, 30) : null;
    final cur = info.currentVisit;
    final curDur = cur == null ? 0 : store.visitDuration(cur);
    final curEnd = cur == null ? 0 : store.visitEnd(cur);
    final curPct = cur == null
        ? 0.0
        : ((Fmt.nowMin() - cur.startMin) / curDur.clamp(1, 300)).clamp(0.0, 1.0);

    final (badgeText, badgeFg, badgeBg) = switch (info.state) {
      StaffAvailability.free => ('Free now', AppColors.ok, AppColors.okSoft),
      StaffAvailability.busy => (info.short, AppColors.gold, AppColors.goldSoft),
      StaffAvailability.off => ('Off today', AppColors.muted, AppColors.field),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showStaffDetailSheet(context, store, member.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Avatar + Name/Role + Duty Switch
              Row(
                children: [
                  PersonAvatar(
                    photo: member.photo,
                    name: member.name,
                    color: onDuty ? member.hue : AppColors.faint,
                    size: 46,
                    status: info.state,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                member.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: badgeFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          member.phone.isEmpty ? member.role : '${member.role} · ${member.phone}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 28,
                        child: Switch(
                          value: onDuty,
                          activeThumbColor: Colors.white,
                          activeTrackColor: AppColors.ok,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onChanged: (_) => store.toggleStaffDuty(member.id),
                        ),
                      ),
                      Text(
                        onDuty ? 'On duty' : 'Off',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: onDuty ? AppColors.ok : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              if (member.shift case final shift?)
                Text('Shift ? ${Fmt.time(shift.start)} ? ${Fmt.time(shift.end)} ? ${Fmt.duration(shift.worked)}'),
              // Compact live progress bar when busy
              if (info.state == StaffAvailability.busy && cur != null) ...[
                const SizedBox(height: 11),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.goldSoft.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: AppColors.goldBorder.withValues(alpha: 0.7)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'With ${store.clientName(cur)} · ${store.servicesText(cur.serviceIds)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'till ${Fmt.time(curEnd)}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.gold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          minHeight: 4.5,
                          value: curPct,
                          backgroundColor: Colors.white,
                          valueColor: AlwaysStoppedAnimation<Color>(member.hue),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 11),
              // Single clean metrics line
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  children: [
                    _InlineMetric(label: 'Served', value: '$served'),
                    _InlineDivider(),
                    _InlineMetric(label: 'Upcoming', value: '$upcomingCount'),
                    if (store.billingEnabled) ...[
                      _InlineDivider(),
                      _InlineMetric(label: 'Sales', value: Fmt.money(sales), boldColor: AppColors.primary),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 10),
              // Clean footer action row
              Row(
                children: [
                  Icon(
                    nx != null ? Icons.schedule_rounded : Icons.event_busy_outlined,
                    size: 14,
                    color: nx != null ? AppColors.ok : AppColors.muted,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      nx != null
                          ? 'Next free: ${Fmt.relDay(nx.dateKey)} ${Fmt.time(nx.startMin)}'
                          : 'Off duty today',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: nx != null ? AppColors.ink2 : AppColors.muted,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showStaffDetailSheet(context, store, member.id),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.muted,
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 4),
                  FilledButton.tonal(
                    onPressed: !onDuty
                        ? null
                        : () => showBookAppointmentSheet(
                              context,
                              store,
                              preselectedStaffId: member.id,
                              preselectedDateKey: nx?.dateKey,
                              preselectedTimeMin: nx?.startMin,
                            ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primarySoft,
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Book', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? boldColor;

  const _InlineMetric({required this.label, required this.value, this.boldColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: boldColor ?? AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 14, color: AppColors.line);
  }
}

/// Full staff profile & day schedule sheet — keeps the main list super clean
/// while giving admins complete control in one tap.
Future<void> _showStaffDetailSheet(
  BuildContext context,
  SalonStore store,
  String staffId,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final member = store.staffById(staffId);
        if (member == null) return const SizedBox.shrink();
        final t = Fmt.todayKey();
        final onDuty = !store.isOff(member, t);
        final info = store.staffNow(member);
        final mine = store
            .visitsOn(t)
            .where((v) =>
                v.staffId == member.id &&
                v.status != VisitStatus.cancelled &&
                v.status != VisitStatus.noShow)
            .toList();
        final served = mine.where((v) => v.status == VisitStatus.completed).length;
        final upcoming = mine.where((v) => v.isActive).toList();
        final sales = store.sumTotal(store.paidOn(t).where((b) => b.staffId == member.id));
        final load = store.staffLoad(member.id, t);
        final nx = onDuty ? store.nextAvailable(member.id, t, 30) : null;

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.85),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                Row(
                  children: [
                    PersonAvatar(
                      photo: member.photo,
                      name: member.name,
                      color: onDuty ? member.hue : AppColors.faint,
                      size: 56,
                      status: info.state,
                      ring: true,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.name,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            member.role,
                            style: const TextStyle(fontSize: 13, color: AppColors.muted, fontWeight: FontWeight.w600),
                          ),
                          if (member.taskIds.isNotEmpty)
                            Text('Tasks: ${store.servicesText(member.taskIds.toList())}'),
                          if (member.phone.isNotEmpty)
                            Text(
                              member.phone,
                              style: const TextStyle(fontSize: 12, color: AppColors.ink2),
                            ),
                        ],
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: 'Edit profile',
                      onPressed: () {
                        Navigator.pop(ctx);
                        showStaffFormSheet(context, store, existing: member);
                      },
                      icon: const Icon(Icons.edit_outlined, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                StaffHours(member: member, store: store),
                // Duty toggle card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: onDuty ? AppColors.okSoft : AppColors.field,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: onDuty ? AppColors.okBorder : AppColors.line,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        onDuty ? Icons.check_circle_rounded : Icons.event_busy_rounded,
                        size: 20,
                        color: onDuty ? AppColors.ok : AppColors.muted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          onDuty ? 'On duty today · Accepting bookings' : 'Off duty today',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: onDuty ? AppColors.ok : AppColors.ink2,
                          ),
                        ),
                      ),
                      Switch(
                        value: onDuty,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.ok,
                        onChanged: (_) => store.toggleStaffDuty(member.id),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Metrics strip
                Row(
                  children: [
                    _DetailStatBox('Served', '$served', AppColors.primary, AppColors.primarySoft),
                    const SizedBox(width: 8),
                    _DetailStatBox('Active', '${upcoming.length}', AppColors.gold, AppColors.goldSoft),
                    const SizedBox(width: 8),
                    _DetailStatBox('Load', '${(load * 100).round()}%', AppColors.teal, AppColors.tealSoft),
                    if (store.billingEnabled) ...[
                      const SizedBox(width: 8),
                      _DetailStatBox('Sales', Fmt.money(sales), AppColors.ok, AppColors.okSoft),
                    ],
                  ],
                ),
                const SizedBox(height: 18),

                // Today's schedule for this staff member
                const Text(
                  "TODAY'S SCHEDULE",
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                if (mine.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'No bookings assigned today.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                  )
                else
                  ...mine.map((v) {
                    final st = store.statusOf(v);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: () {
                          Navigator.pop(ctx);
                          showVisitDetailSheet(context, store, v.id);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: AppColors.bg,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: AppColors.lineSoft),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 68,
                                child: Text(
                                  '${Fmt.time(v.startMin)}\n${Fmt.time(store.visitEnd(v))}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink2,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      store.clientName(v),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      store.servicesText(v.serviceIds),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11, color: AppColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                              StatusPill(status: st, compact: true),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 16),

                FilledButton.icon(
                  onPressed: !onDuty
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          showBookAppointmentSheet(
                            context,
                            store,
                            preselectedStaffId: member.id,
                            preselectedDateKey: nx?.dateKey,
                            preselectedTimeMin: nx?.startMin,
                          );
                        },
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: Text(
                    nx != null
                        ? 'Book next free slot (${Fmt.time(nx.startMin)})'
                        : 'Book appointment',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _DetailStatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color fg;
  final Color bg;

  const _DetailStatBox(this.label, this.value, this.fg, this.bg);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: fg),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
