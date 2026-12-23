import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dropdown.dart';
import '../widgets/common_widgets.dart';
import '../widgets/service_selector.dart';
import '../widgets/client_match.dart';

Future<void> showBookAppointmentSheet(
  BuildContext context,
  SalonStore store, {
  String? offerId,
  String? preselectedClientId,
  String? preselectedStaffId,
  String? preselectedDateKey,
  int? preselectedTimeMin,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _BookAppointmentSheet(
      store: store,
      offerId: offerId,
      preselectedClientId: preselectedClientId,
      preselectedStaffId: preselectedStaffId,
      preselectedDateKey: preselectedDateKey,
      preselectedTimeMin: preselectedTimeMin,
    ),
  );
}

class _BookAppointmentSheet extends StatefulWidget {
  final SalonStore store;
  final String? offerId;
  final String? preselectedClientId;
  final String? preselectedStaffId;
  final String? preselectedDateKey;
  final int? preselectedTimeMin;

  const _BookAppointmentSheet({
    required this.store,
    this.offerId,
    this.preselectedClientId,
    this.preselectedStaffId,
    this.preselectedDateKey,
    this.preselectedTimeMin,
  });

  @override
  State<_BookAppointmentSheet> createState() => _BookAppointmentSheetState();
}

class _BookAppointmentSheetState extends State<_BookAppointmentSheet> {
  String? _clientId;
  bool _newClient = false;
  bool _fromOnline = false;
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late String _dateKey;
  late int _startMin;
  String? _staffId;
  final Set<String> _selectedServices = {};

  @override
  void initState() {
    super.initState();
    if (widget.store.services.isNotEmpty) {
      _selectedServices.add(widget.store.services.first.id);
    }
    if (widget.offerId != null) {
      _selectedServices..clear()..add(widget.offerId!);
    }
    _clientId = widget.preselectedClientId ?? widget.store.clients.firstOrNull?.id;
    // Never book under the last saved client by accident.
    _newClient = widget.preselectedClientId == null;
    if (widget.store.staffManagementEnabled) {
      _staffId = widget.preselectedStaffId ?? widget.store.staff.firstOrNull?.id;
    }
    _dateKey = widget.preselectedDateKey ?? Fmt.todayKey();
    if (!widget.store.staffManagementEnabled && _dateKey.compareTo(Fmt.todayKey()) < 0) {
      _dateKey = Fmt.todayKey();
    }
    final suggested = widget.store.staffManagementEnabled ? null :
        widget.store.nextAvailable(null, _dateKey, widget.store.durationOf(_selectedServices.toList()));
    if (widget.preselectedDateKey == null && suggested != null) {
      _dateKey = suggested.dateKey;
    }
    _startMin = widget.preselectedTimeMin ??
        (suggested?.dateKey == _dateKey ? suggested?.startMin : null) ??
        (!widget.store.staffManagementEnabled ? widget.store.opening : Fmt.ceilTo(
          (Fmt.nowMin() + 30).clamp(SalonInfo.openMin, SalonInfo.closeMin - 60),
          SalonInfo.slotStep,
        ));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _selectDay(String day) {
    setState(() {
      _dateKey = day;
      final store = widget.store;
      if (store.staffManagementEnabled) return;
      final dur = store.durationOf(_selectedServices.toList());
      final next = store.nextAvailable(null, day, dur);
      _startMin = next?.dateKey == day ? next!.startMin : store.opening;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: Fmt.parseKey(_dateKey),
      firstDate: now.subtract(Duration(days: widget.store.staffManagementEnabled ? 60 : 0)),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) {
      _selectDay(Fmt.dateKey(picked));
    }
  }

  void _jumpToNextFreeForStaff(String? staffId) {
    if (staffId == null) return;
    final dur = widget.store.durationOf(_selectedServices.toList());
    final nx = widget.store.nextAvailable(staffId, _dateKey, dur);
    if (nx != null && nx.dateKey == _dateKey) {
      _startMin = nx.startMin;
    }
  }

  void _submit() {
    if (_selectedServices.isEmpty) {
      showProblem(context, 'Please pick at least one service.');
      return;
    }

    if (!widget.store.offers.allows(_selectedServices, _dateKey)) {
      showProblem(context, 'Offer unavailable on this date.');
      return;
    }
    final store = widget.store;
    final duration = store.durationOf(_selectedServices.toList());
    if (!store.staffManagementEnabled && !store.canBook(_dateKey, _startMin, duration)) {
      showProblem(context, 'Choose a free slot within salon hours.');
      return;
    }
    String cid;
    if (_newClient || _clientId == null) {
      if (_nameCtrl.text.trim().isEmpty) {
        showProblem(context, 'Please enter the client name.');
        return;
      }
      final created = widget.store.addClient(
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
      );
      cid = created.id;
    } else {
      cid = _clientId!;
    }

    widget.store.addBooking(
      clientId: cid,
      dateKey: _dateKey,
      startMin: _startMin,
      serviceIds: _selectedServices.toList(),
      staffId: _staffId,
      note: _noteCtrl.text.trim(),
      online: _fromOnline,
    );

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Booked for ${Fmt.relDay(_dateKey)} at ${Fmt.time(_startMin)}.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final todayKey = Fmt.todayKey();
    final tomorrowKey = Fmt.addDays(todayKey, 1);
    final dur = store.durationOf(_selectedServices.toList());
    final price = store.priceOf(_selectedServices.toList());
    final clash = store.findClash(
      staffId: _staffId,
      dateKey: _dateKey,
      startMin: _startMin,
      durationMin: dur,
    );
    final slots = store.bookingSlotsFor(
      staffId: _staffId,
      dateKey: _dateKey,
      durMin: dur,
    );
    final schedule = store.staffManagementEnabled ? null : store.capacityFor(_dateKey);
    if (schedule != null && _dateKey == todayKey) {
      slots.removeWhere((time) => time < Fmt.nowMin());
    }
    final expired = schedule != null && _dateKey == todayKey && _startMin < Fmt.nowMin();
    final remaining = schedule?.check(_startMin, dur).free;
    final nextFree = store.nextAvailable(_staffId, _dateKey, dur);
    final slotEndMin = _startMin + dur;
    final staffLabel = !store.staffManagementEnabled ? 'Salon' : _staffId == null ? 'Stylist' : store.staffName(_staffId);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.93,
        minChildSize: 0.55,
        maxChildSize: 0.97,
        builder: (ctx, scrollCtrl) => Column(
          children: [
            // Header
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
                          child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Book appointment',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                              Text(
                                '${Fmt.relDay(_dateKey)} · ${Fmt.time(_startMin)} → ${Fmt.time(slotEndMin)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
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

            // Body
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                children: [
                  // STEP 1: Client
                  _BookingStepCard(
                    step: '1',
                    title: 'Client',
                    trailing: _BookingModeSwitch(
                      leftLabel: 'Existing',
                      rightLabel: '+ New',
                      leftActive: !_newClient,
                      onChanged: (isExisting) => setState(() => _newClient = !isExisting),
                    ),
                    child: _newClient
                        ? Column(
                            children: [
                              TextField(
                                controller: _nameCtrl,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  hintText: 'Client full name',
                                  prefixIcon: Icon(Icons.person_outline_rounded, size: 19, color: AppColors.primary),
                                ),
                              ),
                              const SizedBox(height: 9),
                              TextField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  hintText: 'Mobile number',
                                  prefixIcon: Icon(Icons.phone_outlined, size: 19, color: AppColors.primary),
                                ),
                              ),
                              ClientMatches(
                                store: store,
                                name: _nameCtrl,
                                phone: _phoneCtrl,
                                onPick: (id) => setState(() {
                                  _clientId = id;
                                  _newClient = false;
                                }),
                              ),
                            ],
                          )
                        : PremiumDropdownField<String>(
                            hint: 'Choose an existing client',
                            sheetTitle: 'Select client',
                            sheetSubtitle: '${store.clients.length} saved clients',
                            value: _clientId,
                            searchable: true,
                            searchHint: 'Search by client name or phone...',
                            leadingIcon: Icons.person_outline_rounded,
                            options: store.clients
                                .map((c) => PremiumPickerOption<String>(
                                      value: c.id,
                                      label: c.name,
                                      subtitle: c.phone.isEmpty ? 'No phone number' : c.phone,
                                      leading: PersonAvatar(
                                        name: c.name,
                                        color: AppColors.clientColor(c.name),
                                        size: 38,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _clientId = v),
                          ),
                  ),
                  if (!_newClient && _clientId != null)
                    ClientHistoryLine(store: store, clientId: _clientId!),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (label, online) in [('At the salon', false), ('Online / phone', true)])
                        ChoiceChip(
                          label: Text(label),
                          selected: _fromOnline == online,
                          onSelected: (_) => setState(() => _fromOnline = online),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // STEP 2: Services (compact selected pills + searchable multi-picker sheet)
                  _BookingStepCard(
                    step: '2',
                    title: 'Services',
                    trailing: Text(
                      '${Fmt.duration(dur)} · ${Fmt.money(price)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    child: ServiceSelectorField(
                      store: store,
                      selectedIds: _selectedServices,
                      onChanged: (next) => setState(() {
                        _selectedServices
                          ..clear()
                          ..addAll(next);
                      }),
                      buttonLabel: _selectedServices.isEmpty
                          ? 'Choose services'
                          : 'Add / change services',
                    ),
                  ),
                  const SizedBox(height: 12),

                  // STEP 3: Date & Easy Staff Strip (plus full searchable dropdown)
                  _BookingStepCard(
                    step: '3',
                    title: store.staffManagementEnabled ? 'Day & stylist' : 'Booking date',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Fast 1-tap day switcher
                        Row(
                          children: [
                            _QuickDatePill(
                              label: 'Today',
                              active: _dateKey == todayKey,
                              onTap: () => _selectDay(todayKey),
                            ),
                            const SizedBox(width: 7),
                            _QuickDatePill(
                              label: 'Tomorrow',
                              active: _dateKey == tomorrowKey,
                              onTap: () => _selectDay(tomorrowKey),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: _pickDate,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: (_dateKey != todayKey && _dateKey != tomorrowKey)
                                        ? AppColors.primarySoft
                                        : AppColors.bg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: (_dateKey != todayKey && _dateKey != tomorrowKey)
                                          ? AppColors.primary
                                          : AppColors.lineSoft,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.date_range_rounded, size: 15, color: AppColors.primary),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          (_dateKey != todayKey && _dateKey != tomorrowKey)
                                              ? Fmt.dateLong(_dateKey)
                                              : 'Pick date',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (store.staffManagementEnabled) ...[
                          const SizedBox(height: 12),

                          // One-tap horizontal staff cards with next free time!
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _BookingStaffChip(
                                  name: 'Any stylist',
                                  sub: 'Auto pick',
                                  color: AppColors.primary,
                                  selected: _staffId == null,
                                  onTap: () => setState(() => _staffId = null),
                                ),
                                ...store.staff.map((s) {
                                  final off = store.isOff(s, _dateKey);
                                  final nx = off ? null : store.nextAvailable(s.id, _dateKey, dur);
                                  final nxToday = nx != null && nx.dateKey == _dateKey;
                                  return _BookingStaffChip(
                                    name: s.name,
                                    sub: off
                                        ? 'Off'
                                        : nxToday
                                            ? 'Free ${Fmt.time(nx.startMin)}'
                                            : 'Full',
                                    color: s.hue,
                                    status: off ? StaffAvailability.off : store.staffNow(s).state,
                                    selected: _staffId == s.id,
                                    onTap: () => setState(() {
                                      _staffId = s.id;
                                      _jumpToNextFreeForStaff(s.id);
                                    }),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Full searchable premium stylist dropdown
                          PremiumDropdownField<String?>(
                            hint: 'Any available stylist',
                            sheetTitle: 'Assign stylist',
                            sheetSubtitle: 'Pick a stylist for ${Fmt.relDay(_dateKey)}',
                            value: _staffId,
                            leadingIcon: Icons.content_cut_rounded,
                            options: [
                              PremiumPickerOption<String?>(
                                value: null,
                                label: 'Any available stylist',
                                subtitle: 'Auto-assign when client arrives',
                                leading: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 19,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              ...store.staff.map((s) {
                                final off = store.isOff(s, _dateKey);
                                final sn = store.staffNow(s);
                                return PremiumPickerOption<String?>(
                                  value: s.id,
                                  label: s.name,
                                  subtitle: s.role,
                                  badgeText: off ? 'Off today' : sn.short,
                                  badgeFg: off
                                      ? AppColors.muted
                                      : sn.state == StaffAvailability.free
                                          ? AppColors.ok
                                          : AppColors.gold,
                                  badgeBg: off
                                      ? AppColors.field
                                      : sn.state == StaffAvailability.free
                                          ? AppColors.okSoft
                                          : AppColors.goldSoft,
                                  leading: PersonAvatar(
                                    photo: s.photo,
                                    name: s.name,
                                    color: s.hue,
                                    size: 38,
                                    status: off ? StaffAvailability.off : sn.state,
                                  ),
                                );
                              }),
                            ],
                            onChanged: (v) => setState(() {
                              _staffId = v;
                              _jumpToNextFreeForStaff(v);
                            }),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // STEP 4: Time Slot (dynamic auto-freed slots!)
                  _BookingStepCard(
                    step: '4',
                    title: 'Time slot',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _SlotLegendDot(color: AppColors.ok, label: 'Free'),
                        const SizedBox(width: 8),
                        const _SlotLegendDot(color: AppColors.danger, label: 'Busy'),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: clash != null ? AppColors.dangerSoft : AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: clash != null ? AppColors.dangerBorder : AppColors.primaryBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                clash != null ? Icons.event_busy_rounded : Icons.schedule_rounded,
                                size: 18,
                                color: clash != null ? AppColors.danger : AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${Fmt.time(_startMin)} → ${Fmt.time(slotEndMin)} · ${Fmt.duration(dur)}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: clash != null ? AppColors.danger : AppColors.primary,
                                      ),
                                    ),
                                    Text(
                                      expired ? 'Choose a later time or another date' : clash != null
                                          ? !store.staffManagementEnabled
                                              ? 'Fully booked for this service'
                                              : '$staffLabel busy (${store.clientName(clash)}, free at ${Fmt.time(store.visitEnd(clash))})'
                                          : store.staffManagementEnabled
                                              ? '$staffLabel automatically frees up at ${Fmt.time(slotEndMin)}'
                                              : slotEndMin > store.closing
                                                  ? 'Choose an earlier slot before closing'
                                                  : '$remaining of ${schedule!.limit} available for this service',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: clash != null ? AppColors.danger : AppColors.ink2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (clash != null && nextFree != null && nextFree.dateKey == _dateKey) ...[
                                const SizedBox(width: 6),
                                TextButton(
                                  onPressed: () => setState(() => _startMin = nextFree.startMin),
                                  style: TextButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: AppColors.primary,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    minimumSize: Size.zero,
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    'Use ${Fmt.time(nextFree.startMin)}',
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: slots.map((m) {
                            final selected = _startMin == m;
                            final free = schedule?.check(m, dur).free;
                            final busy = free != null ? free == 0 : store.findClash(
                                      staffId: _staffId,
                                      dateKey: _dateKey,
                                      startMin: m,
                                      durationMin: dur,
                                    ) !=
                                    null;
                            return ChoiceChip(
                              selected: selected,
                              label: Text(free != null
                                  ? '${Fmt.time(m)} - ${busy ? "Full" : "$free free"}'
                                  : busy ? '${Fmt.time(m)} - Busy' : Fmt.time(m)),
                              showCheckmark: false,
                              onSelected: busy && !store.staffManagementEnabled ? null : (_) => setState(() => _startMin = m),
                              labelStyle: TextStyle(
                                fontSize: 11.5,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                                color: selected
                                    ? Colors.white
                                    : busy
                                        ? AppColors.danger
                                        : AppColors.ink2,
                              ),
                              backgroundColor: busy ? AppColors.dangerSoft : AppColors.bg,
                              selectedColor: busy ? AppColors.danger : AppColors.primary,
                              side: BorderSide(
                                color: selected
                                    ? (busy ? AppColors.danger : AppColors.primary)
                                    : (busy ? AppColors.dangerBorder : AppColors.lineSoft),
                              ),
                              shape: const StadiumBorder(),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _noteCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Booking note (optional)',
                            prefixIcon: Icon(Icons.sticky_note_2_outlined, size: 19),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Sticky Bottom Bar
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(top: BorderSide(color: AppColors.lineSoft)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Fmt.money(price),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        '${Fmt.duration(dur)} · ${Fmt.time(_startMin)}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: !store.staffManagementEnabled && (expired || clash != null || slotEndMin > store.closing) ? null : _submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 50),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Confirm Booking'),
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

class _BookingStepCard extends StatelessWidget {
  final String step;
  final String title;
  final Widget? trailing;
  final Widget child;

  const _BookingStepCard({
    required this.step,
    required this.title,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  step,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 11),
          child,
        ],
      ),
    );
  }
}

class _BookingModeSwitch extends StatelessWidget {
  final String leftLabel;
  final String rightLabel;
  final bool leftActive;
  final ValueChanged<bool> onChanged;

  const _BookingModeSwitch({
    required this.leftLabel,
    required this.rightLabel,
    required this.leftActive,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MiniModePill(label: leftLabel, active: leftActive, onTap: () => onChanged(true)),
          _MiniModePill(label: rightLabel, active: !leftActive, onTap: () => onChanged(false)),
        ],
      ),
    );
  }
}

class _MiniModePill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _MiniModePill({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          boxShadow: active
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4)]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.primary : AppColors.muted,
          ),
        ),
      ),
    );
  }
}

class _QuickDatePill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _QuickDatePill({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? AppColors.primary : AppColors.lineSoft),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.ink2,
          ),
        ),
      ),
    );
  }
}

class _BookingStaffChip extends StatelessWidget {
  final String name;
  final String sub;
  final Color color;
  final StaffAvailability? status;
  final bool selected;
  final VoidCallback onTap;

  const _BookingStaffChip({
    required this.name,
    required this.sub,
    required this.color,
    this.status,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isFree = status == StaffAvailability.free;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : AppColors.bg,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.lineSoft,
              width: selected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PersonAvatar(name: name, color: color, size: 32, status: status),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: selected ? AppColors.primary : AppColors.ink,
                    ),
                  ),
                  Text(
                    sub,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: isFree ? AppColors.ok : AppColors.muted,
                    ),
                  ),
                ],
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check_circle_rounded, size: 15, color: AppColors.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _SlotLegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}
