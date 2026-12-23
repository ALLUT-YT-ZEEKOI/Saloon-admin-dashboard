import '../widgets/visit_actions.dart';
import '../screens/feedback_screen.dart';
import '../widgets/staff_hours.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dropdown.dart';
import '../widgets/common_widgets.dart';
import '../widgets/service_selector.dart';
import '../widgets/client_match.dart';
import 'billing_sheets.dart';
import 'book_appointment_sheet.dart';
import 'walk_in_sheet.dart';

// ------------------------------------------------------------------ Quick Add "+"
Future<void> showQuickAddSheet(BuildContext context, SalonStore store, VoidCallback onGoBilling) {
  final due = store.unpaidBills().length;
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          const Text('Add new', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          const Text('What would you like to do?', style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
          const SizedBox(height: 16),
          _QuickRow(
            icon: Icons.person_add_alt_1_rounded,
            color: AppColors.primary,
            bg: AppColors.primarySoft,
            title: 'Add walk-in',
            subtitle: 'Someone at the door right now',
            onTap: () {
              Navigator.pop(ctx);
              showWalkInSheet(context, store);
            },
          ),
          _QuickRow(
            icon: Icons.calendar_month_rounded,
            color: AppColors.gold,
            bg: AppColors.goldSoft,
            title: 'Book appointment',
            subtitle: 'Choose services, date and time',
            onTap: () {
              Navigator.pop(ctx);
              showBookAppointmentSheet(context, store);
            },
          ),
          _QuickRow(
            icon: Icons.group_add_rounded,
            color: AppColors.teal,
            bg: AppColors.tealSoft,
            title: 'Add client',
            subtitle: 'Save a name, phone number & note',
            onTap: () {
              Navigator.pop(ctx);
              showClientFormSheet(context, store);
            },
          ),
          if (store.staffManagementEnabled)
            _QuickRow(
              icon: Icons.badge_outlined,
              color: AppColors.violet,
              bg: AppColors.violetSoft,
              title: 'Add staff member',
              subtitle: 'Add a stylist to your team',
              onTap: () {
                Navigator.pop(ctx);
                showStaffFormSheet(context, store);
              },
            ),
          if (store.billingEnabled && due > 0)
            _QuickRow(
              icon: Icons.receipt_long_rounded,
              color: AppColors.danger,
              bg: AppColors.dangerSoft,
              title: 'Collect payment',
              subtitle: '${Fmt.plural(due, 'unpaid bill')} waiting',
              onTap: () {
                Navigator.pop(ctx);
                onGoBilling();
              },
            ),
        ],
      ),
    ),
  );
}

class _QuickRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickRow({
    required this.icon,
    required this.color,
    required this.bg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ Visit Detail
Future<void> showVisitDetailSheet(BuildContext context, SalonStore store, String visitId) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final v = store.visitById(visitId);
        if (v == null) return const SizedBox.shrink();
        final c = store.clientById(v.clientId);
        final st = store.statusOf(v);
        final bill = store.billById(v.billId);
        final price = store.priceOf(v.serviceIds);
        final dur = store.visitDuration(v);
        final endMin = store.visitEnd(v);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              Row(
                children: [
                  PersonAvatar(name: c?.name ?? 'Client', size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c?.name ?? 'Client',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${v.kind == VisitKind.walkIn ? "Walk-in" : "Booking"} · ${c?.phone.isNotEmpty == true ? c!.phone : "No phone"}',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  StatusPill(status: st),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.lineSoft),
                ),
                child: Column(
                  children: [
                    _InfoLine(
                      Icons.schedule_rounded,
                      'When',
                      '${Fmt.relDay(v.dateKey)}, ${Fmt.time(v.startMin)} → ${Fmt.time(endMin)} (${Fmt.duration(dur)})',
                    ),
                    if (v.checkedInAt case final arrival?)
                      _InfoLine(Icons.login_rounded, 'Checked in', Fmt.time(arrival.hour * 60 + arrival.minute)),
                    if (v.startedAt case final start?)
                      _InfoLine(Icons.play_circle_outline, 'Started', Fmt.time(start.hour * 60 + start.minute)),
                    if (v.finishedAt case final finish?)
                      _InfoLine(Icons.check_circle_outline, 'Finished', Fmt.time(finish.hour * 60 + finish.minute)),
                    _InfoLine(Icons.auto_awesome_rounded, 'Services', store.servicesText(v.serviceIds)),
                    if (store.staffManagementEnabled) _InfoLine(Icons.content_cut_rounded, 'Stylist', store.staffName(v.staffId)),
                    _InfoLine(Icons.currency_rupee_rounded, 'Estimate', Fmt.money(bill?.total ?? price)),
                    if (v.note.isNotEmpty) _InfoLine(Icons.note_outlined, 'Note', v.note),
                  ],
                ),
              ),
              if (v.isActive) ...[
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => showExtendVisitSheet(context, store, v.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: AppColors.goldSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.goldBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.more_time_rounded, size: 19, color: AppColors.gold),
                        ),
                        const SizedBox(width: 11),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Add service / Extend slot',
                                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                              ),
                              Text(
                                'Add beard, d-tan or facial & auto-check clashes',
                                style: TextStyle(fontSize: 11, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.gold, size: 20),
                      ],
                    ),
                  ),
                ),
                if (store.staffManagementEnabled) ...[
                  const SizedBox(height: 14),
                  PremiumDropdownField<String?>(
                    label: 'Assign / change stylist',
                    hint: 'Any stylist',
                    sheetTitle: 'Assign stylist',
                    sheetSubtitle: 'Live team availability',
                    value: v.staffId,
                    leadingIcon: Icons.swap_horiz_rounded,
                    options: [
                      PremiumPickerOption<String?>(
                        value: null,
                        label: 'Any stylist',
                        subtitle: 'Leave unassigned',
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, size: 19, color: AppColors.primary),
                        ),
                      ),
                      ...store.staff.map((s) {
                        final sn = store.staffNow(s);
                        return PremiumPickerOption<String?>(
                          value: s.id,
                          label: s.name,
                          subtitle: s.role,
                          badgeText: sn.short,
                          badgeFg: sn.state == StaffAvailability.free
                              ? AppColors.ok
                              : sn.state == StaffAvailability.busy
                                  ? AppColors.gold
                                  : AppColors.muted,
                          badgeBg: sn.state == StaffAvailability.free
                              ? AppColors.okSoft
                              : sn.state == StaffAvailability.busy
                                  ? AppColors.goldSoft
                                  : AppColors.field,
                          leading: PersonAvatar(
                            photo: s.photo,
                            name: s.name,
                            color: s.hue,
                            size: 38,
                            status: sn.state,
                          ),
                        );
                      }),
                    ],
                    onChanged: (newId) => store.assignStaff(v.id, newId),
                  ),
                ],
              ],
              const SizedBox(height: 18),
              if (v.isActive)
                VisitActions(store: store, visit: v, onFinish: () {
                  Navigator.pop(ctx);
                  if (store.billingEnabled) {
                    showFinishAndBillSheet(context, store, v);
                  } else {
                    store.finishWithoutBill(v);
                  }
                })
              else if (store.billingEnabled && bill != null && !bill.isPaid)
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showCollectPaymentSheet(context, store, bill);
                  },
                  icon: const Icon(Icons.payments_rounded, size: 18),
                  label: Text('Collect ${Fmt.money(bill.total)}'),
                )
              else if (store.billingEnabled && bill != null)
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showReceiptSheet(context, store, bill);
                  },
                  icon: const Icon(Icons.receipt_rounded, size: 18),
                  label: Text('View Receipt #${bill.no}'),
                ),
              if (v.status == VisitStatus.completed) ReviewButton(store: store, visit: v),
              if (v.isActive) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final ok = await confirmAction(ctx,
                              title: 'Mark as no show?',
                              message: '${store.clientName(v)} did not come.',
                              yes: 'Yes, no show');
                          if (!ok || !ctx.mounted) return;
                          store.cancelVisit(v.id, noShow: true);
                          Navigator.pop(ctx);
                        },
                        child: const Text('No show'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final ok = await confirmAction(ctx,
                              title: 'Cancel this visit?',
                              message: '${store.clientName(v)} · ${store.servicesText(v.serviceIds)}',
                              yes: 'Yes, cancel');
                          if (!ok || !ctx.mounted) return;
                          store.cancelVisit(v.id);
                          Navigator.pop(ctx);
                        },
                        style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoLine(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          SizedBox(
            width: 68,
            child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ Extend Visit / Add Extra Service
Future<void> showExtendVisitSheet(
  BuildContext context,
  SalonStore store,
  String visitId,
) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _ExtendVisitSheet(store: store, visitId: visitId),
  );
}

class _ExtendVisitSheet extends StatefulWidget {
  final SalonStore store;
  final String visitId;

  const _ExtendVisitSheet({required this.store, required this.visitId});

  @override
  State<_ExtendVisitSheet> createState() => _ExtendVisitSheetState();
}

class _ExtendVisitSheetState extends State<_ExtendVisitSheet> {
  final Set<String> _extraIds = {};

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final v = store.visitById(widget.visitId);
    if (v == null) return const SizedBox.shrink();

    final curDur = store.visitDuration(v);
    final curEnd = store.visitEnd(v);
    final curPrice = store.priceOf(v.serviceIds);
    final extraList = _extraIds.toList();
    final extraDur = store.durationOf(extraList);
    final extraPrice = store.priceOf(extraList);
    final newEnd = curEnd + extraDur;
    final newTotal = curPrice + extraPrice;
    final staffLabel = store.staffManagementEnabled ? store.staffName(v.staffId) : 'Salon';
    final clash = extraList.isEmpty ? null : store.checkExtendClash(v.id, extraList);
    final freeAlternatives = (store.staffManagementEnabled && clash != null && extraDur > 0)
        ? store.findFreeStaffForWindow(
            dateKey: v.dateKey,
            startMin: curEnd,
            durationMin: extraDur,
            excludeStaffId: v.staffId,
          )
        : <StaffMember>[];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        builder: (ctx, scrollCtrl) => Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(bottom: BorderSide(color: AppColors.lineSoft)),
              ),
              child: Column(
                children: [
                  const SheetHandle(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 10, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(Icons.more_time_rounded, color: Colors.white, size: 21),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Extend visit & add service',
                                style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800),
                              ),
                              Text(
                                '${store.clientName(v)} · ${Fmt.time(v.startMin)} → ${Fmt.time(curEnd)}',
                                style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'CURRENTLY BOOKED',
                                style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.7, color: AppColors.muted),
                              ),
                              const SizedBox(height: 3),
                              Text(store.servicesText(v.serviceIds), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                              Text(
                                '$staffLabel · ${Fmt.time(v.startMin)} → ${Fmt.time(curEnd)} (${Fmt.duration(curDur)})',
                                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        Text(Fmt.money(curPrice), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (extraList.isNotEmpty) ...[
                    if (clash == null)
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppColors.okSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.okBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_rounded, color: AppColors.ok, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Extended: ${Fmt.time(v.startMin)} → ${Fmt.time(newEnd)} (+${extraDur}m)',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ok),
                                  ),
                                  Text(
                                    '$staffLabel is free · Next slot auto-shifts to ${Fmt.time(newEnd)}',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.ink2),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.dangerBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 21),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Slot clash with ${store.clientName(clash)}',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.danger),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              !store.staffManagementEnabled
                                  ? 'The salon is full during this extension. Choose a shorter service.'
                                  : '$staffLabel already has ${store.clientName(clash)} at ${Fmt.time(clash.startMin)} → ${Fmt.time(store.visitEnd(clash))}. Choose how to handle it:',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.ink2, height: 1.35),
                            ),
                            const SizedBox(height: 10),
                            if (freeAlternatives.isNotEmpty) ...[
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: freeAlternatives.map((alt) {
                                  return FilledButton.tonalIcon(
                                    onPressed: () {
                                      store.splitExtendToStaff(
                                        visitId: v.id,
                                        extraServiceIds: extraList,
                                        newStaffId: alt.id,
                                      );
                                      Navigator.pop(ctx);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Added extra with ${alt.name} at ${Fmt.time(curEnd)}.')),
                                      );
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: AppColors.ok,
                                      minimumSize: const Size(0, 34),
                                      padding: const EdgeInsets.symmetric(horizontal: 11),
                                    ),
                                    icon: const Icon(Icons.person_outline_rounded, size: 15),
                                    label: Text('Assign ${alt.name} (${Fmt.time(curEnd)})', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 8),
                            ],
                            if (store.staffManagementEnabled) Row(
                              children: [
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () {
                                      final shifted = store.extendAndShiftClashes(v.id, extraList);
                                      Navigator.pop(ctx);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Extended to ${Fmt.time(newEnd)} & shifted $shifted booking(s).')),
                                      );
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      minimumSize: const Size(0, 38),
                                    ),
                                    child: Text(
                                      'Shift ${store.clientName(clash).split(' ').first} to ${Fmt.time(newEnd)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: () {
                                    store.extendVisit(v.id, extraList);
                                    Navigator.pop(ctx);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Extended slot to ${Fmt.time(newEnd)} (overlap).')),
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.danger,
                                    side: const BorderSide(color: AppColors.dangerBorder),
                                    minimumSize: const Size(0, 38),
                                  ),
                                  child: const Text('Extend anyway', style: TextStyle(fontSize: 11.5)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                  ],
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Extra services to add', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        ServiceSelectorField(
                          store: store,
                          selectedIds: _extraIds,
                          onChanged: (next) => setState(() {
                            _extraIds
                              ..clear()
                              ..addAll(next);
                          }),
                          pickerTitle: 'Add extra services',
                          pickerSubtitle: 'Search beard, d-tan, facial, combo & more',
                          buttonLabel: _extraIds.isEmpty ? 'Pick extra services' : 'Add / change extras',
                          emptyHint: 'Tap below to add beard, d-tan, facial or spa',
                          showPlusPrefix: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.lineSoft)),
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        extraList.isEmpty ? Fmt.money(curPrice) : Fmt.money(newTotal),
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        extraList.isEmpty ? 'No extra selected' : '+${extraDur}m · till ${Fmt.time(newEnd)}',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.muted),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: extraList.isEmpty || clash != null
                          ? null
                          : () {
                              store.extendVisit(v.id, extraList);
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Extended ${store.clientName(v)} till ${Fmt.time(newEnd)}.')),
                              );
                            },
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                      icon: const Icon(Icons.more_time_rounded, size: 18),
                      label: Text(
                        extraList.isEmpty
                            ? 'Pick extra service'
                            : clash != null
                                ? 'Resolve clash above'
                                : 'Extend to ${Fmt.time(newEnd)}',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ Client Detail & Form
Future<void> showClientDetailSheet(BuildContext context, SalonStore store, String clientId) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final c = store.clientById(clientId);
        if (c == null) return const SizedBox.shrink();
        final st = store.clientStats(c);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              Row(
                children: [
                  PersonAvatar(name: c.name, color: AppColors.clientColor(c.name), size: 50),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        Text(c.phone.isEmpty ? 'No phone number' : c.phone, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: () {
                      Navigator.pop(ctx);
                      showClientFormSheet(context, store, existing: c);
                    },
                    icon: const Icon(Icons.edit_outlined, size: 19),
                  ),
                ],
              ),
              if (c.note.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(12)),
                  child: Text(c.note, style: const TextStyle(fontSize: 12.5, color: AppColors.ink2)),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _MiniBox('Visits', '${st.visitCount}', AppColors.primary)),
                  if (store.billingEnabled) ...[
                    const SizedBox(width: 8),
                    Expanded(child: _MiniBox('Spent', Fmt.money(st.totalSpent), AppColors.ok)),
                    const SizedBox(width: 8),
                    Expanded(child: _MiniBox('Due', Fmt.money(st.dueAmount), st.dueAmount > 0 ? AppColors.danger : AppColors.muted)),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        showWalkInSheet(context, store, preselectedClientId: c.id);
                      },
                      child: const Text('Add walk-in'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        showBookAppointmentSheet(context, store, preselectedClientId: c.id);
                      },
                      child: const Text('Book slot'),
                    ),
                  ),
                ],
              ),
              ClientVisitList(store: store, clientId: c.id),
            ],
          ),
        );
      },
    ),
  );
}

class _MiniBox extends StatelessWidget {
  final String label;
  final String val;
  final Color color;
  const _MiniBox(this.label, this.val, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Text(val, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color)),
          Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
        ],
      ),
    );
  }
}

Future<void> showClientFormSheet(
  BuildContext context,
  SalonStore store, {
  Client? existing,
}) {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
  final noteCtrl = TextEditingController(text: existing?.note ?? '');

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(ctx).bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            Text(existing == null ? 'Add client' : 'Edit client', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextField(controller: nameCtrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Client full name')),
            const SizedBox(height: 12),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile number')),
            const SizedBox(height: 12),
            TextField(controller: noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Note (optional)')),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                final n = nameCtrl.text.trim();
                if (n.isEmpty) {
                  showProblem(ctx, 'Enter the client name.');
                  return;
                }
                if (existing == null) {
                  store.addClient(name: n, phone: phoneCtrl.text, note: noteCtrl.text);
                } else {
                  store.updateClient(existing.id, name: n, phone: phoneCtrl.text, note: noteCtrl.text);
                }
                Navigator.pop(ctx);
              },
              child: Text(existing == null ? 'Save client' : 'Save changes'),
            ),
          ],
        ),
      ),
    ),
  );
}

// ------------------------------------------------------------------ Add/Edit Staff
Future<void> showStaffFormSheet(
  BuildContext context,
  SalonStore store, {
  StaffMember? existing,
}) {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
  var shift = existing?.shift;
  var photo = existing?.photo;
  String? photoError;
  var picking = false;
  final roles = existing?.roles.toSet() ?? <String>{};
  var tasks = existing?.taskIds.toSet() ?? <String>{};
  Future<void> editRole(BuildContext ctx, StateSetter refresh, [String? old]) async {
    var name = old ?? '';
    String? error;
    final saved = await showDialog<String>(
      context: ctx,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, update) {
          void save() {
            final message = store.saveRole(name, previous: old);
            if (message != null) {
              update(() => error = message);
              return;
            }
            Navigator.pop(dialog, name.trim());
          }

          return AlertDialog(
            title: Text(old == null ? 'Add role' : 'Edit role'),
            content: SingleChildScrollView(
              child: TextFormField(
                autofocus: true,
                initialValue: name,
                maxLength: 40,
                decoration: InputDecoration(
                  labelText: 'Role name',
                  errorText: error,
                  helperText: old == null
                      ? 'Available to the whole team immediately'
                      : 'Renames this role for all staff immediately',
                  helperMaxLines: 3,
                ),
                onChanged: (value) => name = value,
                onFieldSubmitted: (_) => save(),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')),
              FilledButton(onPressed: save, child: const Text('Save role')),
            ],
          );
        },
      ),
    );
    if (!ctx.mounted || saved == null) return;
    refresh(() {
      if (old == null || roles.remove(old)) roles.add(saved);
    });
  }
  var hue = existing?.hue ?? AppColors.staffPalette[store.staff.length % AppColors.staffPalette.length];

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(ctx).bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              Text(existing == null ? 'Add staff member' : 'Edit staff member', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Row(
                children: [
                  PersonAvatar(name: nameCtrl.text, photo: photo, color: hue, size: 68),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(photo == null ? 'Add photo' : 'Change photo'),
                      onPressed: picking ? null : () async {
                        FocusScope.of(ctx).unfocus();
                        setState(() {
                          picking = true;
                          photoError = null;
                        });
                        try {
                          final file = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 720,
                            maxHeight: 720,
                            imageQuality: 85,
                            requestFullMetadata: false,
                          );
                          if (file == null) return;
                          if (await file.length() > 5 * 1024 * 1024) {
                            photoError = 'Choose a photo under 5 MB.';
                            return;
                          }
                          final bytes = await file.readAsBytes();
                          final preview = await decodeImageFromList(bytes);
                          preview.dispose();
                          photo = bytes;
                        } catch (_) {
                          photoError = 'Could not open this photo. Try another image.';
                        } finally {
                          if (ctx.mounted) setState(() => picking = false);
                        }
                      },
                    ),
                  ),
                  if (photo != null)
                    IconButton(
                      tooltip: 'Remove photo',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: picking ? null : () => setState(() {
                        photo = null;
                        photoError = null;
                      }),
                    ),
                ],
              ),
              if (photoError != null)
                Text(photoError!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Full name')),
              const SizedBox(height: 12),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number (optional)')),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text('Roles (${roles.length})', style: const TextStyle(fontWeight: FontWeight.w700))),
                  TextButton.icon(
                    onPressed: () => editRole(ctx, setState),
                    icon: const Icon(Icons.add),
                    label: const Text('Add role'),
                  ),
                ],
              ),
              const Text('Choose one or more roles'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final role in store.staffRoles)
                    FilterChip(
                      label: Text(role),
                      deleteIcon: const Icon(Icons.edit_outlined, size: 17),
                      deleteButtonTooltipMessage: 'Edit $role',
                      onDeleted: () => editRole(ctx, setState, role),
                      selected: roles.contains(role),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          roles.add(role);
                        } else {
                          roles.remove(role);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Tasks (${tasks.length})', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ServiceSelectorField(
                store: store,
                selectedIds: tasks,
                pickerTitle: 'Select tasks',
                pickerSubtitle: 'Choose the services this staff member performs',
                buttonLabel: tasks.isEmpty ? 'Select tasks' : 'Change tasks',
                emptyHint: 'No tasks assigned',
                onChanged: (ids) => setState(() => tasks = ids),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule),
                title: const Text('Daily shift & overtime'),
                subtitle: Text(shift == null ? 'Set working hours' :
                    '${Fmt.time(shift!.start)} ? ${Fmt.time(shift!.end)} ? ${Fmt.duration(shift!.breakMinutes)} break\n${hoursSummary(shift!)}'),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => editHours(ctx, shift, (value) => setState(() => shift = value)),
              ),
              const SizedBox(height: 12),
              const Text('Calendar colour', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: AppColors.staffPalette.map((c) {
                  final selected = hue.toARGB32() == c.toARGB32();
                  return GestureDetector(
                    onTap: () => setState(() => hue = c),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(color: selected ? AppColors.ink : Colors.transparent, width: 2.5),
                      ),
                      child: selected ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: picking || roles.isEmpty ? null : () {
                  final n = nameCtrl.text.trim();
                  if (n.isEmpty) return;
                  if (existing == null) {
                    store.addStaff(name: n, roles: roles, taskIds: tasks, photo: photo, shift: shift, phone: phoneCtrl.text, hue: hue);
                  } else {
                    store.updateStaff(existing.id, name: n, roles: roles, taskIds: tasks, photo: photo, shift: shift, phone: phoneCtrl.text, hue: hue);
                  }
                  Navigator.pop(ctx);
                },
                child: Text(existing == null ? 'Add to team' : 'Save changes'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ------------------------------------------------------------------ Add/Edit Service
Future<void> showServiceFormSheet(
  BuildContext context,
  SalonStore store, {
  ServiceItem? existing,
}) {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final priceCtrl = TextEditingController(
    text: (existing != null && existing.price > 0) ? existing.price.toString() : '',
  );
  final offerCtrl = TextEditingController(
    text: existing?.offerPercent != null ? existing!.offerPercent.toString() : '',
  );
  final durCtrl = TextEditingController(text: existing?.durationMin.toString() ?? '30');
  final noteCtrl = TextEditingController(text: existing?.note ?? '');
  final validCtrl = TextEditingController(text: existing?.offerValidUntil ?? '');
  final customCatCtrl = TextEditingController();

  final allCats = store.allCategories;
  var cat = existing?.category ?? allCats.first;
  var isPercentMode = existing?.isPercentOffer ?? false;
  var addingCustomCat = false;

  const quickDurations = [15, 20, 30, 45, 60, 75, 90, 120, 150];

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final durNow = int.tryParse(durCtrl.text.trim()) ?? 30;
        final categories = store.allCategories;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(ctx).bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                Text(
                  existing == null ? 'Add service or offer' : 'Edit service',
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Set price, offer %, category & time needed to calculate booking availability.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.35),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Service / combo name',
                    hintText: 'e.g. Haircut + Beard + D-tan',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Text('Category', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink2)),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => setState(() => addingCustomCat = !addingCustomCat),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.gold,
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(addingCustomCat ? Icons.close_rounded : Icons.add_rounded, size: 15),
                      label: Text(
                        addingCustomCat ? 'Cancel' : 'New category',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (addingCustomCat)
                  TextField(
                    controller: customCatCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'Enter category name (e.g. Threading, Spa)',
                      prefixIcon: Icon(Icons.create_new_folder_outlined, size: 19, color: AppColors.gold),
                    ),
                  )
                else
                  PremiumDropdownField<String>(
                    hint: 'Choose category',
                    sheetTitle: 'Select category',
                    sheetSubtitle: 'Group this service on your salon menu',
                    value: categories.contains(cat) ? cat : categories.first,
                    leadingIcon: Icons.category_outlined,
                    options: categories
                        .map((c) => PremiumPickerOption<String>(
                              value: c,
                              label: c,
                              leading: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: c == 'Offers' || c == 'Combos' ? AppColors.goldSoft : AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  c == 'Offers'
                                      ? Icons.local_offer_outlined
                                      : c == 'Combos'
                                          ? Icons.auto_awesome_outlined
                                          : Icons.sell_outlined,
                                  size: 18,
                                  color: c == 'Offers' || c == 'Combos' ? AppColors.gold : AppColors.primary,
                                ),
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => cat = v),
                  ),
                const SizedBox(height: 16),
                const Text('Pricing type', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink2)),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => isPercentMode = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: !isPercentMode ? AppColors.primary : AppColors.field,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Fixed price (₹)',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: !isPercentMode ? Colors.white : AppColors.ink2),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => isPercentMode = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isPercentMode ? AppColors.gold : AppColors.field,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Offer (% OFF)',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: isPercentMode ? Colors.white : AppColors.ink2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (isPercentMode) ...[
                      Expanded(
                        child: TextField(
                          controller: offerCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Discount (% OFF)', hintText: 'e.g. 30'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Base ₹ (optional)', hintText: 'Leave empty if varies'),
                        ),
                      ),
                    ] else
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Price (₹)', hintText: 'e.g. 599'),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text('Time required per client', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink2)),
                    ),
                    Text(Fmt.duration(durNow.clamp(5, 480)), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: quickDurations.map((m) {
                    final active = durNow == m;
                    return InkWell(
                      borderRadius: BorderRadius.circular(99),
                      onTap: () => setState(() => durCtrl.text = '$m'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: active ? AppColors.primary : AppColors.field,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${m}m',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.ink2),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: durCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Custom duration (minutes)',
                    hintText: 'e.g. 30',
                    helperText: 'Example: 10:00 AM booking (30 min) ends at 10:30 AM.',
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: noteCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Details / freebie note (optional)', hintText: 'e.g. Free eyebrow threading'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: validCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Offer valid till (optional)',
                    hintText: 'e.g. 10 Jan',
                    prefixIcon: Icon(Icons.event_available_outlined, size: 19),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (existing != null) ...[
                      OutlinedButton(
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: ctx,
                            builder: (dctx) => AlertDialog(
                              title: const Text('Delete service?'),
                              content: Text('Remove "${existing.name}" from your menu?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dctx, false), child: const Text('Cancel')),
                                FilledButton(
                                  style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                                  onPressed: () => Navigator.pop(dctx, true),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (ok != true || !ctx.mounted) return;
                          if (store.deleteService(existing.id)) {
                            Navigator.pop(ctx);
                          } else {
                            showProblem(ctx, 'A current booking uses this service. Finish or cancel it first.');
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.dangerBorder),
                        ),
                        child: const Text('Delete'),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          final n = nameCtrl.text.trim();
                          final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
                          final offerPct = isPercentMode ? (int.tryParse(offerCtrl.text.trim()) ?? 0).clamp(0, 99) : 0;
                          final dur = (int.tryParse(durCtrl.text.trim()) ?? 30).clamp(5, 480);
                          final finalCat = (addingCustomCat && customCatCtrl.text.trim().isNotEmpty) ? customCatCtrl.text.trim() : cat;
                          final missing = n.isEmpty
                              ? 'Enter the service name.'
                              : !isPercentMode && price <= 0
                                  ? 'Enter the price.'
                                  : isPercentMode && offerPct <= 0
                                      ? 'Enter the discount percentage.'
                                      : null;
                          if (missing != null) {
                            showProblem(ctx, missing);
                            return;
                          }
                          if (existing == null) {
                            store.addService(
                              name: n,
                              category: finalCat,
                              durationMin: dur,
                              price: price,
                              offerPercent: isPercentMode ? offerPct : null,
                              note: noteCtrl.text,
                              offerValidUntil: validCtrl.text,
                            );
                          } else {
                            store.updateService(
                              existing.id,
                              name: n,
                              category: finalCat,
                              durationMin: dur,
                              price: price,
                              offerPercent: isPercentMode ? offerPct : null,
                              note: noteCtrl.text,
                              offerValidUntil: validCtrl.text,
                            );
                          }
                          Navigator.pop(ctx);
                        },
                        child: Text(existing == null ? 'Add service' : 'Save changes'),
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
  );
}
