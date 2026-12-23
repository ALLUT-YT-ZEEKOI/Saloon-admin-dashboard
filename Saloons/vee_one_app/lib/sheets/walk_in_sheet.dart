import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dropdown.dart';
import '../widgets/common_widgets.dart';
import '../widgets/service_selector.dart';
import '../widgets/client_match.dart';

Future<void> showWalkInSheet(
  BuildContext context,
  SalonStore store, {
  String? preselectedClientId,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _WalkInSheet(
      store: store,
      preselectedClientId: preselectedClientId,
    ),
  );
}

class _WalkInSheet extends StatefulWidget {
  final SalonStore store;
  final String? preselectedClientId;

  const _WalkInSheet({required this.store, this.preselectedClientId});

  @override
  State<_WalkInSheet> createState() => _WalkInSheetState();
}

class _WalkInSheetState extends State<_WalkInSheet> {
  String? _clientId;
  bool _creatingNewClient = false;
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final Set<String> _selectedServices = {};
  String? _staffId; // null = Any free stylist
  bool _startNow = false;

  @override
  void initState() {
    super.initState();
    if (widget.store.services.isNotEmpty) {
      _selectedServices.add(widget.store.services.first.id);
    }
    _clientId = widget.preselectedClientId ?? widget.store.clients.firstOrNull?.id;
    _creatingNewClient = widget.preselectedClientId == null;
    if (!widget.store.staffManagementEnabled) {
      final duration = widget.store.durationOf(_selectedServices.toList());
      _startNow = widget.store.freeChairs > 0 &&
          widget.store.capacityFor(Fmt.todayKey()).check(Fmt.nowMin(), duration).free > 0;
      return;
    }
    final freeStaff = widget.store.staff
        .where((s) => widget.store.staffNow(s).state == StaffAvailability.free)
        .toList();
    if (freeStaff.isNotEmpty) {
      _staffId = freeStaff.first.id;
      _startNow = true;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _openAllStaffPicker() async {
    final store = widget.store;
    final today = Fmt.todayKey();
    final onDuty = store.staff.where((s) => !store.isOff(s, today)).toList();
    final res = await showModalBottomSheet<(bool, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _QuickStaffPickerModal(
        title: 'Assign stylist',
        subtitle: 'Live availability right now',
        staff: onDuty,
        store: store,
        dateKey: today,
        selectedStaffId: _staffId,
        anyLabel: 'Any free stylist',
      ),
    );
    if (res != null && res.$1) {
      final pickedId = res.$2;
      setState(() {
        _staffId = pickedId;
        if (pickedId != null) {
          final st = store.staffById(pickedId);
          if (st != null) _startNow = store.staffNow(st).state == StaffAvailability.free;
        }
      });
    }
  }

  void _submit() {
    if (_selectedServices.isEmpty) {
      showProblem(context, 'Please pick at least one service.');
      return;
    }

    String cid;
    if (_creatingNewClient || _clientId == null) {
      final name = _nameCtrl.text.trim();
      if (name.isEmpty) {
        showProblem(context, 'Enter client name or pick an existing client.');
        return;
      }
      final created = widget.store.addClient(
        name: name,
        phone: _phoneCtrl.text.trim(),
      );
      cid = created.id;
    } else {
      cid = _clientId!;
    }

    final walk = widget.store.addWalkIn(
      clientId: cid,
      serviceIds: _selectedServices.toList(),
      staffId: _staffId,
      startImmediately: _startNow,
      note: _noteCtrl.text.trim(),
    );

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          walk.status == VisitStatus.inService
              ? 'Walk-in seated & service started.'
              : _startNow ? 'Salon full for this service. Added to the queue.'
              : 'Walk-in added to waiting queue.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final dur = store.durationOf(_selectedServices.toList());
    final price = store.priceOf(_selectedServices.toList());
    final fits = store.capacityFor(Fmt.todayKey()).check(Fmt.nowMin(), dur).free;
    final available = fits < store.freeChairs ? fits : store.freeChairs;
    final onDutyStaff = store.staff.where((s) => !store.isOff(s, Fmt.todayKey())).toList();
    final freeCount = onDutyStaff
        .where((s) => store.staffNow(s).state == StaffAvailability.free)
        .length;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.92,
        minChildSize: 0.55,
        maxChildSize: 0.96,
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
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Quick walk-in',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                              Text(
                                !store.staffManagementEnabled
                                    ? available == 0 ? 'Full for this service - queue only' : '$available available for this service'
                                    : freeCount > 0
                                    ? '$freeCount stylist${freeCount == 1 ? '' : 's'} free right now'
                                    : 'All stylists busy · adds to queue',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: (store.staffManagementEnabled ? freeCount : available) > 0 ? AppColors.ok : AppColors.gold,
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
                  _StepCard(
                    step: '1',
                    title: 'Client',
                    trailing: _CompactModeSwitch(
                      leftLabel: 'New',
                      rightLabel: 'Existing',
                      leftActive: _creatingNewClient,
                      onChanged: (isNew) => setState(() => _creatingNewClient = isNew),
                    ),
                    child: _creatingNewClient
                        ? Column(
                            children: [
                              TextField(
                                controller: _nameCtrl,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  hintText: 'Client name',
                                  prefixIcon: Icon(Icons.person_outline_rounded, size: 19, color: AppColors.primary),
                                ),
                              ),
                              const SizedBox(height: 9),
                              TextField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  hintText: 'Mobile number (optional)',
                                  prefixIcon: Icon(Icons.phone_outlined, size: 19, color: AppColors.primary),
                                ),
                              ),
                              ClientMatches(
                                store: store,
                                name: _nameCtrl,
                                phone: _phoneCtrl,
                                onPick: (id) => setState(() {
                                  _clientId = id;
                                  _creatingNewClient = false;
                                }),
                              ),
                            ],
                          )
                        : PremiumDropdownField<String>(
                            hint: 'Choose an existing client',
                            sheetTitle: 'Select client',
                            sheetSubtitle: '${store.clients.length} saved clients',
                            value: _clientId ?? store.clients.firstOrNull?.id,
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
                  if (!_creatingNewClient && _clientId != null)
                    ClientHistoryLine(store: store, clientId: _clientId!),
                  const SizedBox(height: 12),

                  if (store.staffManagementEnabled) ...[
                    // STEP 2: Assign Staff (Easy one-tap right on the sheet!)
                    _StepCard(
                      step: '2',
                      title: 'Assign staff',
                      trailing: TextButton(
                        onPressed: _openAllStaffPicker,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'View all',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _QuickStaffTile(
                              name: 'Any free',
                              statusText: 'Auto pick',
                              color: AppColors.primary,
                              selected: _staffId == null,
                              onTap: () => setState(() => _staffId = null),
                            ),
                            ...onDutyStaff.map((s) {
                              final sn = store.staffNow(s);
                              return _QuickStaffTile(
                                name: s.name,
                                statusText: sn.state == StaffAvailability.free ? 'Free now' : sn.short,
                                color: s.hue,
                                status: sn.state,
                                selected: _staffId == s.id,
                                onTap: () => setState(() {
                                  _staffId = s.id;
                                  _startNow = sn.state == StaffAvailability.free;
                                }),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                  ],
                  // STEP 3: Services (compact selected pills + searchable multi-picker sheet)
                  _StepCard(
                    step: store.staffManagementEnabled ? '3' : '2',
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

                  // STEP 4: Start Immediately vs Add to Queue + Optional Note
                  _StepCard(
                    step: store.staffManagementEnabled ? '4' : '3',
                    title: 'When to start?',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _StartModeCard(
                                icon: Icons.event_seat_rounded,
                                title: 'Seat & Start now',
                                subtitle: store.staffManagementEnabled ? 'Marks stylist busy' : available == 0 ? 'Currently full' : 'Start service now',
                                active: _startNow,
                                activeColor: AppColors.primary,
                                onTap: () => setState(() => _startNow = store.staffManagementEnabled || available > 0),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: _StartModeCard(
                                icon: Icons.hourglass_top_rounded,
                                title: 'Add to queue',
                                subtitle: 'Waits in line',
                                active: !_startNow,
                                activeColor: AppColors.gold,
                                onTap: () => setState(() => _startNow = false),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _noteCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Optional note (e.g. fade cut, mild shampoo)',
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

            // Sticky Bottom Action Bar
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
                        '${_selectedServices.length} service · ${Fmt.duration(dur)}',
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
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: _startNow ? AppColors.primary : AppColors.gold,
                        minimumSize: const Size(0, 50),
                      ),
                      icon: Icon(
                        _startNow ? Icons.event_seat_rounded : Icons.queue_rounded,
                        size: 18,
                      ),
                      label: Text(_startNow && (store.staffManagementEnabled || available > 0) ? 'Seat & Start' : 'Add to Queue'),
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

class _StepCard extends StatelessWidget {
  final String step;
  final String title;
  final Widget? trailing;
  final Widget child;

  const _StepCard({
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

class _CompactModeSwitch extends StatelessWidget {
  final String leftLabel;
  final String rightLabel;
  final bool leftActive;
  final ValueChanged<bool> onChanged;

  const _CompactModeSwitch({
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
          _ModePill(label: leftLabel, active: leftActive, onTap: () => onChanged(true)),
          _ModePill(label: rightLabel, active: !leftActive, onTap: () => onChanged(false)),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModePill({required this.label, required this.active, required this.onTap});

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

class _QuickStaffTile extends StatelessWidget {
  final String name;
  final String statusText;
  final Color color;
  final StaffAvailability? status;
  final bool selected;
  final VoidCallback onTap;

  const _QuickStaffTile({
    required this.name,
    required this.statusText,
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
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
              PersonAvatar(name: name, color: color, size: 34, status: status),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? AppColors.primary : AppColors.ink,
                    ),
                  ),
                  Text(
                    statusText,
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
                const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StartModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _StartModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: active ? activeColor.withValues(alpha: 0.1) : AppColors.bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? activeColor : AppColors.lineSoft,
            width: active ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: active ? activeColor : AppColors.muted),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: active ? activeColor : AppColors.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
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

class _QuickStaffPickerModal extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<StaffMember> staff;
  final SalonStore store;
  final String dateKey;
  final String? selectedStaffId;
  final String anyLabel;

  const _QuickStaffPickerModal({
    required this.title,
    required this.subtitle,
    required this.staff,
    required this.store,
    required this.dateKey,
    required this.selectedStaffId,
    required this.anyLabel,
  });

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.72;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
              children: [
                _ModalStaffTile(
                  name: anyLabel,
                  role: 'Auto-assign first available',
                  badge: 'Auto',
                  badgeColor: AppColors.primary,
                  badgeBg: AppColors.primarySoft,
                  selected: selectedStaffId == null,
                  avatar: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 19),
                  ),
                  onTap: () => Navigator.pop(context, (true, null)),
                ),
                const SizedBox(height: 7),
                ...staff.map((s) {
                  final off = store.isOff(s, dateKey);
                  final sn = store.staffNow(s);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: _ModalStaffTile(
                      name: s.name,
                      role: s.role,
                      badge: off ? 'Off today' : sn.short,
                      badgeColor: off
                          ? AppColors.muted
                          : sn.state == StaffAvailability.free
                              ? AppColors.ok
                              : AppColors.gold,
                      badgeBg: off
                          ? AppColors.field
                          : sn.state == StaffAvailability.free
                              ? AppColors.okSoft
                              : AppColors.goldSoft,
                      selected: selectedStaffId == s.id,
                      avatar: PersonAvatar(
                        photo: s.photo,
                        name: s.name,
                        color: s.hue,
                        size: 40,
                        status: off ? StaffAvailability.off : sn.state,
                      ),
                      onTap: () => Navigator.pop(context, (true, s.id)),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModalStaffTile extends StatelessWidget {
  final String name;
  final String role;
  final String badge;
  final Color badgeColor;
  final Color badgeBg;
  final bool selected;
  final Widget avatar;
  final VoidCallback onTap;

  const _ModalStaffTile({
    required this.name,
    required this.role,
    required this.badge,
    required this.badgeColor,
    required this.badgeBg,
    required this.selected,
    required this.avatar,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySoft : const Color(0xFFFDFAF6),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.lineSoft,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              avatar,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        color: selected ? AppColors.primary : AppColors.ink,
                      ),
                    ),
                    Text(role, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(99)),
                child: Text(
                  badge,
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: badgeColor),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 20,
                color: selected ? AppColors.primary : AppColors.line,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
