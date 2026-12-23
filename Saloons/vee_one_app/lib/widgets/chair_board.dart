import 'dart:async';

import 'package:flutter/material.dart';

import '../models/salon_models.dart';
import '../screens/booking_settings_screen.dart';
import '../sheets/detail_sheets.dart';
import '../sheets/walk_in_sheet.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import 'visit_actions.dart';

/// One card per chair: who is in it now, or a one-tap way to fill it.
class ChairBoard extends StatefulWidget {
  final SalonStore store;
  const ChairBoard({super.key, required this.store});

  @override
  State<ChairBoard> createState() => _ChairBoardState();
}

class _ChairBoardState extends State<ChairBoard> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final today = Fmt.todayKey();
    final busy = store.visits
        .where((v) => v.status == VisitStatus.inService)
        .toList()
      ..sort((a, b) => store.visitEnd(a).compareTo(store.visitEnd(b)));
    final total = store.rules.forDate(today);
    final freeCount = store.freeChairs;
    final queue = store.waitingQueue();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$freeCount of $total chairs free',
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => BookingSettingsScreen(store: store)),
              ),
              child: const Text('Change chairs'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final (index, visit) in busy.indexed)
          _BusyChair(store: store, number: index + 1, visit: visit),
        for (var i = 0; i < freeCount; i++)
          _FreeChair(
            store: store,
            number: busy.length + i + 1,
            // Each free chair offers the next person in the queue.
            next: i < queue.length ? queue[i] : null,
          ),
      ],
    );
  }
}

class _BusyChair extends StatelessWidget {
  final SalonStore store;
  final int number;
  final Visit visit;
  const _BusyChair({required this.store, required this.number, required this.visit});

  @override
  Widget build(BuildContext context) {
    final left = store.visitEnd(visit) - Fmt.nowMin();
    final over = visit.dateKey != Fmt.todayKey() || left <= 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => showVisitDetailSheet(context, store, visit.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _ChairNumber(number, busy: true),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.clientName(visit),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          store.servicesText(visit.serviceIds),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    over ? 'Time over' : '$left min left',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: over ? AppColors.danger : AppColors.teal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              VisitActions(store: store, visit: visit),
            ],
          ),
        ),
      ),
    );
  }
}

class _FreeChair extends StatelessWidget {
  final SalonStore store;
  final int number;
  final Visit? next;
  const _FreeChair({required this.store, required this.number, this.next});

  @override
  Widget build(BuildContext context) {
    final waiting = next;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.okSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.okBorder),
      ),
      child: Row(
        children: [
          _ChairNumber(number, busy: false),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              waiting == null ? 'Free' : 'Next: ${store.clientName(waiting)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(84, 38)),
            onPressed: () => waiting == null
                ? showWalkInSheet(context, store)
                : startVisitWithFeedback(context, store, waiting),
            child: Text(waiting == null ? 'Seat client' : 'Start next'),
          ),
        ],
      ),
    );
  }
}

class _ChairNumber extends StatelessWidget {
  final int number;
  final bool busy;
  const _ChairNumber(this.number, {required this.busy});

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: busy ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      '$number',
      style: TextStyle(
        fontWeight: FontWeight.w800,
        color: busy ? Colors.white : AppColors.ok,
      ),
    ),
  );
}
