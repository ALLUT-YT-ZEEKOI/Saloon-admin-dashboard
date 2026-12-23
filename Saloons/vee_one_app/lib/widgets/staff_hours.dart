import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../store/salon_store.dart';

String hoursSummary(WorkShift shift) =>
    '${Fmt.duration(shift.worked)} total · ${Fmt.duration(shift.overtime)} overtime';

Future<void> editHours(
  BuildContext context,
  WorkShift? initial,
  ValueChanged<WorkShift?> save, {
  String? day,
  WorkShift? defaults,
  int extra = 0,
}) async {
  final base = initial ?? defaults ?? const WorkShift();
  var start = base.start,
      end = base.end,
      pause = base.breakMinutes,
      regular = base.regularMinutes;
  await showDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (ctx, refresh) {
        final shift = WorkShift(
          start: start,
          end: end,
          breakMinutes: pause,
          regularMinutes: regular,
        );
        final valid = shift.valid && shift.worked + extra <= 1440;
        Widget timeButton(
          String label,
          int minutes,
          ValueChanged<int> change,
        ) => OutlinedButton(
          onPressed: () async {
            final picked = await showTimePicker(
              context: ctx,
              initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
            );
            if (ctx.mounted && picked != null) {
              refresh(() => change(picked.hour * 60 + picked.minute));
            }
          },
          child: Text(
            '$label\n${Fmt.time(minutes)}',
            textAlign: TextAlign.center,
          ),
        );
        Widget duration(
          String label,
          int current,
          int first,
          int last,
          int step,
          ValueChanged<int> change,
        ) => DropdownButtonFormField<int>(
          decoration: InputDecoration(labelText: label),
          initialValue: current,
          items: [
            for (int i = first; i <= last; i += step)
              DropdownMenuItem(value: i, child: Text(Fmt.duration(i))),
          ],
          onChanged: (v) => refresh(() => change(v!)),
        );
        return AlertDialog(
          title: Text(day == null ? 'Daily shift' : 'Hours · $day'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: timeButton('Start', start, (v) => start = v),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: timeButton('End', end, (v) => end = v)),
                  ],
                ),
                const SizedBox(height: 12),
                duration('Unpaid break', pause, 0, 240, 5, (v) => pause = v),
                const SizedBox(height: 12),
                duration(
                  'Overtime starts after',
                  regular,
                  30,
                  1410,
                  30,
                  (v) => regular = v,
                ),
                const SizedBox(height: 16),
                Text(
                  valid
                      ? '${hoursSummary(shift)}${extra > 0 ? " + ${Fmt.duration(extra)} extra OT" : ""}'
                      : 'Check start, end and break. Total including extra OT cannot exceed 24 hours.',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: valid ? null : Theme.of(ctx).colorScheme.error,
                  ),
                ),
                if (day == null)
                  const Text(
                    'Planned hours only. Record actual hours in the staff profile.',
                  ),
              ],
            ),
          ),
          actions: [
            if (initial != null)
              TextButton(
                onPressed: () {
                  save(null);
                  Navigator.pop(dialog);
                },
                child: const Text('Clear'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: valid
                  ? () {
                      save(shift);
                      Navigator.pop(dialog);
                    }
                  : null,
              child: Text(day == null ? 'Apply' : 'Save hours'),
            ),
          ],
        );
      },
    ),
  );
}

class StaffHours extends StatefulWidget {
  final StaffMember member;
  final SalonStore store;
  final DateTime? initialDate;
  const StaffHours({
    super.key,
    this.initialDate,
    required this.member,
    required this.store,
  });
  @override
  State<StaffHours> createState() => _StaffHoursState();
}

class _StaffHoursState extends State<StaffHours> {
  late DateTime date = widget.initialDate ?? DateTime.now();
  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final key = Fmt.dateKey(date);
    final record = member.workLog[key];
    final month = key.substring(0, 7);
    final report = member.reportFor(month);
    final today = member.workedOn(key);
    final extra = member.extraOvertime[key] ?? 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Working hours',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (member.shift case final shift?)
              Text(
                'Shift · ${Fmt.time(shift.start)} – ${Fmt.time(shift.end)}\nPlanned · ${hoursSummary(shift)}',
              ),
            TextButton.icon(
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(key),
              onPressed: () async {
                final selected = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (mounted && selected != null) {
                  setState(() => date = selected);
                }
              },
            ),
            Text(
              record == null
                  ? 'No regular shift recorded'
                  : '${Fmt.time(record.start)} – ${Fmt.time(record.end)} · ${Fmt.duration(record.breakMinutes)} break\nActual · ${hoursSummary(record)}',
            ),
            OutlinedButton(
              onPressed: () => editHours(
                context,
                record,
                (value) => widget.store.recordHours(member, key, value),
                day: key,
                defaults: member.shift,
                extra: extra,
              ),
              child: Text(
                record == null ? 'Log actual hours' : 'Edit actual hours',
              ),
            ),
            Text('Automatic overtime: ${Fmt.duration(record?.overtime ?? 0)}'),
            Text('Extra overtime: ${Fmt.duration(extra)}'),
            TextButton.icon(
              icon: const Icon(Icons.more_time),
              label: Text(extra == 0 ? 'Add overtime' : 'Edit overtime'),
              onPressed: () => editOvertime(context, widget.store, member, key),
            ),
            Text(
              timeBreakdown(today),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const Divider(),
            Text(
              'Monthly report · $month',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(reportText(report)),
            if (report.days.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Daily breakdown'),
                children: [
                  for (final entry in report.days.entries)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(entry.key),
                      subtitle: Text(timeBreakdown(entry.value)),
                      selected: entry.key == key,
                      onTap: () =>
                          setState(() => date = Fmt.parseKey(entry.key)),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

String hm(int minutes) => '${minutes ~/ 60}h ${minutes % 60}m';
String timeBreakdown(WorkedTime time) =>
    'Regular ${hm(time.regular)} · OT ${hm(time.overtime)}\nTotal ${hm(time.total)}';
String reportText(WorkReport report) =>
    'Days worked: ${report.days.length} · OT days: ${report.overtimeDays}\n${timeBreakdown(WorkedTime(report.regular, report.overtime))}';

Future<void> editOvertime(
  BuildContext context,
  SalonStore store,
  StaffMember member,
  String day,
) async {
  final old = member.extraOvertime[day] ?? 0;
  final shift = member.workLog[day];
  var hours = (old ~/ 60).toString(), minutes = (old % 60).toString();
  await showDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (ctx, refresh) {
        final h = int.tryParse(hours.isEmpty ? '0' : hours) ?? -1;
        final m = int.tryParse(minutes.isEmpty ? '0' : minutes) ?? -1;
        final value = h * 60 + m;
        final valid =
            h >= 0 &&
            h <= 24 &&
            m >= 0 &&
            m < 60 &&
            value + (shift?.worked ?? 0) <= 1440;
        Widget field(
          String label,
          String initial,
          ValueChanged<String> changed,
        ) => Expanded(
          child: TextFormField(
            initialValue: initial,
            keyboardType: TextInputType.number,
            maxLength: 2,
            decoration: InputDecoration(labelText: label, counterText: ''),
            onChanged: (v) => refresh(() => changed(v)),
          ),
        );
        void save(int amount) {
          store.setExtraOvertime(member, day, amount);
          Navigator.pop(dialog);
        }

        return AlertDialog(
          title: Text('Extra overtime · $day'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Already counted from logged hours: ${hm(shift?.overtime ?? 0)} OT. Enter only time outside those hours.',
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    field('Hours', hours, (v) => hours = v),
                    const SizedBox(width: 10),
                    field('Minutes', minutes, (v) => minutes = v),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  valid
                      ? 'Daily OT: ${hm((shift?.overtime ?? 0) + value)}\nTotal worked: ${hm((shift?.worked ?? 0) + value)}'
                      : 'Use 0–59 minutes and at most 24 hours total.',
                ),
              ],
            ),
          ),
          actions: [
            if (old > 0)
              TextButton(onPressed: () => save(0), child: const Text('Remove')),
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: valid && value > 0 ? () => save(value) : null,
              child: const Text('Save overtime'),
            ),
          ],
        );
      },
    ),
  );
}

class TeamHoursScreen extends StatefulWidget {
  final SalonStore store;
  const TeamHoursScreen({super.key, required this.store});
  @override
  State<TeamHoursScreen> createState() => _TeamHoursScreenState();
}

class _TeamHoursScreenState extends State<TeamHoursScreen> {
  DateTime date = DateTime.now();
  @override
  Widget build(BuildContext context) {
    final month = Fmt.dateKey(date).substring(0, 7);
    return Scaffold(
      appBar: AppBar(title: const Text('Staff hours & overtime')),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: month == '2000-01'
                      ? null
                      : () => setState(
                          () => date = DateTime(date.year, date.month - 1),
                        ),
                ),
                Text(month, style: Theme.of(context).textTheme.titleMedium),
                IconButton(
                  tooltip: 'Next month',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: Fmt.todayKey().startsWith(month)
                      ? null
                      : () => setState(
                          () => date = DateTime(date.year, date.month + 1),
                        ),
                ),
              ],
            ),
            const Text(
              'Only recorded work and extra overtime count. Tap a name to manage hours.',
            ),
            for (final member in widget.store.staff)
              Card(
                child: ListTile(
                  title: Text(member.name),
                  subtitle: Text(reportText(member.reportFor(month))),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: Text(member.name)),
                        body: ListenableBuilder(
                          listenable: widget.store,
                          builder: (_, _) => ListView(
                            children: [
                              StaffHours(
                                member: member,
                                store: widget.store,
                                initialDate: date,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
