import 'dart:async';
import 'package:flutter/material.dart';
import '../sheets/book_appointment_sheet.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';

class CapacityPanel extends StatefulWidget {
  final SalonStore store;
  final String? day;
  const CapacityPanel({super.key, required this.store, this.day});
  @override
  State<CapacityPanel> createState() => _CapacityPanelState();
}

class _CapacityPanelState extends State<CapacityPanel> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final today = Fmt.todayKey();
    final day = widget.day ?? today;
    final schedule = store.capacityFor(day);
    final now = Fmt.nowMin();
    final free = schedule.check(now, 1, includeBuffer: false).free;
    final next = store.nextAvailable(null, day, 30);
    final live = widget.day == null;
    final upcoming = store
        .bookingSlotsFor(dateKey: day, durMin: 30)
        .where((m) => day != today || m >= now)
        .toList();
    final title = live
        ? (store.isSalonOpen
              ? '$free of ${schedule.limit} available now'
              : 'Salon closed')
        : 'Daily capacity · ${schedule.limit} customers at once';
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.event_available_outlined,
                color: AppColors.primary,
                size: 21,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (live)
            Text(
              next == null
                  ? 'No 30 min slot in the next 5 days'
                  : 'Next 30 min slot · ${Fmt.relDay(next.dateKey)}, ${Fmt.time(next.startMin)}',
            )
          else if (upcoming.isEmpty)
            const Text('No more 30 min slots today')
          else ...[
            const Text(
              '30 min slots · Choose a time to book',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 66,
              child: ListView.separated(
                key: ValueKey(day),
                scrollDirection: Axis.horizontal,
                itemCount: upcoming.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final m = upcoming[i];
                  final available = schedule.check(m, 30).free;
                  final color = available == 0
                      ? AppColors.danger
                      : available == 1
                      ? AppColors.gold
                      : AppColors.ok;
                  return Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: available == 0
                          ? null
                          : () => showBookAppointmentSheet(
                              context,
                              store,
                              preselectedDateKey: day,
                              preselectedTimeMin: m,
                            ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              Fmt.time(m),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              available == 0 ? 'Full' : '$available free',
                              style: TextStyle(
                                color: color,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
