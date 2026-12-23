import 'package:flutter/material.dart';
import '../models/booking_rules.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';

class BookingSettingsScreen extends StatefulWidget {
  final SalonStore store;
  const BookingSettingsScreen({super.key, required this.store});
  @override
  State<BookingSettingsScreen> createState() => _BookingSettingsScreenState();
}

class _BookingSettingsScreenState extends State<BookingSettingsScreen> {
  late final initial = widget.store.rules;
  late int capacity = initial.capacity,
      opening = initial.opening,
      closing = initial.closing,
      interval = initial.interval,
      buffer = initial.buffer;
  late final overrides = Map.of(initial.overrides);
  bool saving = false;

  Future<void> pickHours(bool isStart) async {
    final minutes = isStart ? opening : closing;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (!mounted || picked == null) return;
    setState(() {
      final value = picked.hour * 60 + picked.minute;
      if (isStart) {
        opening = value;
      } else {
        closing = value;
      }
    });
  }

  Future<void> overrideDate([String? key]) async {
    final now = DateTime.now();
    final date = key != null
        ? Fmt.parseKey(key)
        : await showDatePicker(
            context: context,
            initialDate: now,
            firstDate: now,
            lastDate: DateTime(now.year + 3, 12, 31),
          );
    if (!mounted || date == null) return;
    final day = Fmt.dateKey(date);
    var count = overrides[day] ?? capacity;
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: Text('Capacity · $day'),
          content: counter(count, (v) => refresh(() => count = v)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, count),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    if (mounted && value != null) setState(() => overrides[day] = value);
  }

  Widget counter(int value, ValueChanged<int> change) => Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton.filledTonal(
        tooltip: 'Decrease capacity',
        onPressed: value > 1 ? () => change(value - 1) : null,
        icon: const Icon(Icons.remove),
      ),
      SizedBox(
        width: 64,
        child: Text(
          '$value',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      IconButton.filledTonal(
        tooltip: 'Increase capacity',
        onPressed: () => change(value + 1),
        icon: const Icon(Icons.add),
      ),
    ],
  );

  static const _hint = TextStyle(
    fontSize: 12,
    height: 1.45,
    color: AppColors.muted,
  );
  static const _heading = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  Widget section(List<Widget> children) => Card(
    margin: EdgeInsets.zero,
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.line),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  Widget timeTile(bool start) => Material(
    color: AppColors.primarySoft,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => pickHours(start),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  start ? Icons.wb_sunny_outlined : Icons.nightlight_outlined,
                  size: 17,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(child: Text(start ? 'Opens' : 'Closes', style: _hint)),
                const Icon(
                  Icons.expand_more_rounded,
                  size: 18,
                  color: AppColors.muted,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              Fmt.time(start ? opening : closing),
              style: _heading.copyWith(fontSize: 18),
            ),
          ],
        ),
      ),
    ),
  );

  Widget minutes(
    IconData icon,
    String label,
    String hint,
    int value,
    List<int> choices,
    ValueChanged<int> change,
  ) {
    String duration(int n) => n == 0 ? 'None' : Fmt.duration(n);
    return PopupMenuButton<int>(
      tooltip: label,
      initialValue: value,
      position: PopupMenuPosition.under,
      onSelected: (v) => setState(() => change(v)),
      itemBuilder: (_) => [
        for (final n in choices)
          PopupMenuItem<int>(
            value: n,
            child: Row(children: [
              Expanded(child: Text(duration(n))),
              if (n == value) const Icon(Icons.check, size: 18),
            ]),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 21),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: _heading.copyWith(fontSize: 14)),
                  Text(hint, style: _hint),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              duration(value),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const Icon(
              Icons.expand_more_rounded,
              color: AppColors.muted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> save() async {
    setState(() => saving = true);
    final ok = await widget.store.saveRules(
      BookingRules(
        capacity: capacity,
        opening: opening,
        closing: closing,
        interval: interval,
        buffer: buffer,
        overrides: overrides,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Booking settings saved'
              : 'Settings applied for this session only.',
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final days = overrides.keys.toList()..sort();
    final valid = opening < closing;
    final local = MaterialLocalizations.of(context);
    const bounds = BoxConstraints(maxWidth: 640);
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(title: const Text('Booking settings')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: bounds,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, Color(0xff733460)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.groups_outlined,
                          color: Color(0xffffd6bf),
                          size: 24,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Salon capacity',
                            style: _heading.copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Guests at once',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(32),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Decrease capacity',
                                onPressed: capacity > 1
                                    ? () => setState(() => capacity--)
                                    : null,
                                icon: const Icon(
                                  Icons.remove_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              Text('$capacity', style: _heading),
                              IconButton(
                                tooltip: 'Increase capacity',
                                onPressed: () => setState(() => capacity++),
                                icon: const Icon(
                                  Icons.add_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Bookings and active walk-ins count toward this limit. Waiting guests don\u2019t use a slot.',
                      style: _hint.copyWith(color: const Color(0xfff5dfef)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              section([
                Row(
                  children: [
                    const Expanded(
                      child: Text('Working hours', style: _heading),
                    ),
                    if (valid)
                      Text(
                        'Open for ${Fmt.duration(closing - opening)}',
                        style: _hint.copyWith(
                          color: AppColors.ok,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (_, box) =>
                      box.maxWidth < 270 ||
                          MediaQuery.textScalerOf(context).scale(18) > 23
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            timeTile(true),
                            const SizedBox(height: 10),
                            timeTile(false),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: timeTile(true)),
                            const SizedBox(width: 10),
                            Expanded(child: timeTile(false)),
                          ],
                        ),
                ),
                if (!valid)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Closing time must be after opening time.',
                      style: TextStyle(color: AppColors.danger),
                    ),
                  ),
                const SizedBox(height: 6),
                minutes(
                  Icons.calendar_view_day_outlined,
                  'Slot interval',
                  'Spacing of start times',
                  interval,
                  [5, 10, 15, 20, 30, 45, 60],
                  (v) => interval = v,
                ),
                const Divider(height: 1, color: AppColors.lineSoft),
                minutes(
                  Icons.hourglass_empty_rounded,
                  'Buffer time',
                  'Break after each visit',
                  buffer,
                  [0, 5, 10, 15, 20, 30, 45, 60],
                  (v) => buffer = v,
                ),
              ]),
              const SizedBox(height: 14),
              section([
                const Text('Capacity by date', style: _heading),
                const SizedBox(height: 5),
                const Text(
                  'Set a different limit for a day. Existing bookings stay unchanged.',
                  style: _hint,
                ),
                for (final day in days)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.calendar_today_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(local.formatMediumDate(Fmt.parseKey(day))),
                    subtitle: Text('${overrides[day]} at a time'),
                    onTap: () => overrideDate(day),
                    trailing: IconButton(
                      tooltip: 'Use default capacity',
                      onPressed: () => setState(() => overrides.remove(day)),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: const BorderSide(color: AppColors.primaryBorder),
                  ),
                  onPressed: () => overrideDate(),
                  icon: const Icon(Icons.calendar_month_outlined, size: 20),
                  label: const Text('Choose date'),
                ),
              ]),
            ],
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.lineSoft)),
        ),
        child: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: bounds,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: saving || !valid ? null : save,
                  icon: saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label: const Text('Save settings'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
