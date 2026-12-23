import '../widgets/visit_actions.dart';
import '../widgets/chair_board.dart';
import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../sheets/billing_sheets.dart';
import '../sheets/book_appointment_sheet.dart';
import '../sheets/detail_sheets.dart';
import '../sheets/walk_in_sheet.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class TodayScreen extends StatefulWidget {
  final SalonStore store;
  final void Function(int tabIndex) onNavigateTab;
  final VoidCallback onOpenHowItWorks;

  const TodayScreen({
    super.key,
    required this.store,
    required this.onNavigateTab,
    required this.onOpenHowItWorks,
  });

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final t = Fmt.todayKey();
    final allToday = store.visitsOn(t);
    final queue = store.waitingQueue();
    final pending = store.pendingOnline();
    // Waiting and in-service clients are shown above, on the board and queue.
    final later = allToday
        .where((v) => v.status == VisitStatus.booked ||
            (store.staffManagementEnabled && v.status == VisitStatus.inService))
        .toList();
    final paidToday = store.paidOn(t);
    final unpaidBills = store.unpaidBills();
    final unpaidTotal = store.sumTotal(unpaidBills);
    final collected = store.sumTotal(paidToday);
    final doneCount = allToday.where((v) => v.status == VisitStatus.completed).length;
    final inChair = allToday.where((v) => v.status == VisitStatus.inService).length;
    final bookedWaiting = allToday.where((v) => v.status == VisitStatus.booked).length;

    final staffStates = store.staff.map((s) => (s, store.staffNow(s))).toList();
    final free = staffStates.where((e) => e.$2.state == StaffAvailability.free).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        // 1. Clean Manager Header
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Fmt.dateLong(t).toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: AppColors.gold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Today at the desk',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      letterSpacing: -0.5,
                      height: 1.18,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // The two things the desk does all day.
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                onPressed: () => showWalkInSheet(context, store),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
                label: const Text('Walk-in'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  backgroundColor: Colors.white,
                ),
                onPressed: () => showBookAppointmentSheet(context, store),
                icon: const Icon(Icons.calendar_month_rounded, size: 20),
                label: const Text('Book slot'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (store.services.isEmpty)
          Card(
            child: ListTile(
              leading: const Icon(Icons.content_cut_rounded),
              title: const Text('Add your first service'),
              subtitle: const Text('Set a price and duration to start taking bookings.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showServiceFormSheet(context, store),
            ),
          ),
        if (pending.isNotEmpty) ...[
          Card(
            color: AppColors.goldSoft,
            child: ListTile(
              leading: const Icon(Icons.language_rounded, color: AppColors.gold),
              title: Text(
                Fmt.plural(pending.length, 'new online booking'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: const Text('Tap to confirm or decline'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => widget.onNavigateTab(5),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (!store.staffManagementEnabled) ...[
          ChairBoard(store: store),
          const SizedBox(height: 18),
        ],

        // 5. Optional 4-Step Visit Flow Guide (toggleable in Settings)
        if (store.showGuideOnHome) ...[
          _CompactGuideCard(
            bookedCount: bookedWaiting,
            waitingCount: queue.length,
            inChairCount: inChair,
            paidCount: store.billingEnabled ? paidToday.length : doneCount,
            billing: store.billingEnabled,
            onDismiss: () => store.setShowGuide(false),
            onMore: widget.onOpenHowItWorks,
          ),
          const SizedBox(height: 16),
        ],

        // 7. Waiting Queue Card (only when clients are waiting)
        if (queue.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.goldBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(Icons.queue_rounded, size: 16, color: AppColors.gold),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Waiting queue',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${queue.length} waiting',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.gold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...queue.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final v = entry.value;
                  final waitMin = Fmt.minsAgo(v.checkedInAt);
                  return Padding(
                    padding: EdgeInsets.only(bottom: idx == queue.length - 1 ? 0 : 8),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.lineSoft),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: AppColors.goldSoft,
                            child: Text(
                              '${idx + 1}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: InkWell(
                              onTap: () => showVisitDetailSheet(context, store, v.id),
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
                                    '${store.servicesText(v.serviceIds)} · ${waitMin < 1 ? "Just arrived" : "Waiting ${waitMin}m"}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11, color: AppColors.muted),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () => startVisitWithFeedback(context, store, v),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                            ),
                            child: const Text('Start', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],

        if (store.staffManagementEnabled) ...[
          // 8. Live Staff Availability Strip
          SectionHeader(
            title: free.isNotEmpty
                ? 'Team availability (${free.length} free)'
                : 'Team availability',
            actionLabel: 'Manage Staff',
            onAction: () => widget.onNavigateTab(3),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: staffStates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final (s, sn) = staffStates[i];
                final statusColor = switch (sn.state) {
                  StaffAvailability.free => AppColors.ok,
                  StaffAvailability.busy => AppColors.gold,
                  StaffAvailability.off => AppColors.faint,
                };
                return InkWell(
                  onTap: () => widget.onNavigateTab(3),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(6, 6, 13, 6),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: sn.state == StaffAvailability.free
                            ? AppColors.okBorder
                            : AppColors.line,
                      ),
                    ),
                    child: Row(
                      children: [
                        PersonAvatar(photo: s.photo, name: s.name, color: s.hue, size: 38, status: sn.state),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.name,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              sn.short,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

        ],
        // With the chair board on top, this list only needs who is still to come.
        SectionHeader(
          title: "Today's schedule",
          subtitle: '${Fmt.plural(later.length, 'client')} still to come',
          actionLabel: 'Calendar',
          onAction: () => widget.onNavigateTab(1),
        ),
        const SizedBox(height: 10),
        if (later.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'No more appointments today.',
              style: TextStyle(color: AppColors.muted),
            ),
          )
        else
          ...later.map((v) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: VisitRowCard(store: store, visit: v),
              )),
        if (store.billingEnabled) ...[
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.receipt_long_rounded, color: AppColors.primary),
              title: Text(
                'Collected today  ${Fmt.money(collected)}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                unpaidBills.isEmpty
                    ? Fmt.plural(paidToday.length, 'paid bill')
                    : '${Fmt.money(unpaidTotal)} still to collect',
                style: TextStyle(
                  color: unpaidBills.isEmpty ? AppColors.muted : AppColors.danger,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => widget.onNavigateTab(4),
            ),
          ),
        ],
      ],
    );
  }
}

class _CompactGuideCard extends StatelessWidget {
  final bool billing;
  final int bookedCount;
  final int waitingCount;
  final int inChairCount;
  final int paidCount;
  final VoidCallback onDismiss;
  final VoidCallback onMore;

  const _CompactGuideCard({
    required this.bookedCount,
    required this.waitingCount,
    required this.inChairCount,
    required this.paidCount,
    required this.billing,
    required this.onDismiss,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('1', 'Booked', '$bookedCount', Icons.calendar_today_rounded),
      ('2', 'Waiting', '$waitingCount', Icons.hourglass_top_rounded),
      ('3', 'In chair', '$inChairCount', Icons.event_seat_rounded),
      ('4', billing ? 'Paid' : 'Done', '$paidCount', billing ? Icons.receipt_long_rounded : Icons.check),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primarySoft, Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'How a visit flows',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.ink),
                ),
              ),
              TextButton(
                onPressed: onMore,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: const Text('Details', style: TextStyle(fontSize: 11.5)),
              ),
              TextButton(
                onPressed: onDismiss,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  foregroundColor: AppColors.muted,
                ),
                child: const Text('Hide', style: TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: steps.map((s) {
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.lineSoft),
                  ),
                  child: Column(
                    children: [
                      Icon(s.$4, size: 16, color: AppColors.primary),
                      const SizedBox(height: 4),
                      Text(
                        s.$3,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        s.$2,
                        style: const TextStyle(fontSize: 10, color: AppColors.muted, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Reusable schedule row card with clear next-step button.
class VisitRowCard extends StatelessWidget {
  final SalonStore store;
  final Visit visit;

  const VisitRowCard({super.key, required this.store, required this.visit});

  @override
  Widget build(BuildContext context) {
    final st = store.statusOf(visit);
    final bill = store.billById(visit.billId);
    final price = bill?.total ?? store.priceOf(visit.serviceIds);
    final dur = store.visitDuration(visit);
    final staff = store.staffById(visit.staffId);

    Widget actionButton() {
      switch (visit.status) {
        case VisitStatus.booked:
        case VisitStatus.waiting:
        case VisitStatus.inService:
          return VisitActions(store: store, visit: visit);
        case VisitStatus.completed:
          if (!store.billingEnabled || bill == null) {
            return const SizedBox.shrink();
          }
          if (!bill.isPaid) {
            return FilledButton(
              onPressed: () => showCollectPaymentSheet(context, store, bill),
              style: _rowBtnStyle(AppColors.danger, Colors.white),
              child: const Text('Collect'),
            );
          }
          return OutlinedButton(
            onPressed: () => showReceiptSheet(context, store, bill),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 32),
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

    final (source, sourceIcon) = switch (visit.kind) {
      VisitKind.online => ('Online', Icons.language_rounded),
      VisitKind.walkIn => ('Walk-in', Icons.directions_walk_rounded),
      VisitKind.booking => ('Appointment', Icons.event_available_rounded),
    };
    final hasAction =
        visit.isActive ||
        (store.billingEnabled &&
            bill != null &&
            visit.status == VisitStatus.completed);
    final active = visit.status == VisitStatus.inService;
    final accent = active ? AppColors.primary : st.fg;
    final time = Fmt.time(visit.startMin).split(' ');
    final timeTile = Container(
      width: 62,
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      decoration: BoxDecoration(
        gradient: active
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, Color(0xff793960)],
              )
            : null,
        color: active ? null : st.bg,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            child: Text(
              time.first,
              style: TextStyle(
                color: active ? Colors.white : AppColors.ink,
                fontSize: 17,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            time.last,
            style: TextStyle(
              color: active ? AppColors.darkMuted : accent,
              fontSize: 11,
              letterSpacing: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      shadowColor: AppColors.primary.withValues(alpha: .12),
      elevation: active ? 3 : 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: active ? AppColors.primaryBorder : AppColors.line,
        ),
      ),
      child: InkWell(
        onTap: () => showVisitDetailSheet(context, store, visit.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  timeTile,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LayoutBuilder(
                          builder: (context, bounds) {
                            final name = Text(
                              store.clientName(visit),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                height: 1.3,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            );
                            final status = StatusPill(status: st);
                            if (bounds.maxWidth < 200 ||
                                MediaQuery.textScalerOf(context).scale(16) >
                                    20) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  name,
                                  const SizedBox(height: 5),
                                  status,
                                ],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(child: name),
                                const SizedBox(width: 6),
                                status,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 4),
                        Text(
                          store.servicesText(visit.serviceIds),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: AppColors.ink2,
                          ),
                        ),
                        if (store.staffManagementEnabled) ...[
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              PersonAvatar(
                                photo: staff?.photo,
                                name: staff?.name ?? 'Any',
                                color: staff?.hue ?? AppColors.muted,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  staff?.name ?? 'Any stylist',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              const Divider(height: 1, color: AppColors.lineSoft),
              const SizedBox(height: 6),
              LayoutBuilder(
                builder: (context, bounds) {
                  final info = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(sourceIcon, size: 14, color: AppColors.muted),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              source,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            Fmt.money(price),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            Fmt.duration(dur),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                  if (hasAction &&
                      (visit.status == VisitStatus.booked ||
                          visit.status == VisitStatus.inService ||
                          bounds.maxWidth < 260 ||
                          MediaQuery.textScalerOf(context).scale(12) > 16)) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        info,
                        const SizedBox(height: 8),
                        actionButton(),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: info),
                      const SizedBox(width: 8),
                      if (hasAction)
                        actionButton()
                      else
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.muted,
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  ButtonStyle _rowBtnStyle(Color bg, Color fg) => ButtonStyle(
    backgroundColor: WidgetStatePropertyAll(bg),
    foregroundColor: WidgetStatePropertyAll(fg),
    minimumSize: const WidgetStatePropertyAll(Size(94, 40)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    ),
    textStyle: const WidgetStatePropertyAll(
      TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
