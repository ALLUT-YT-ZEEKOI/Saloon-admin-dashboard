import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/salon_models.dart';
import '../sheets/detail_sheets.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/visit_actions.dart';

/// Online bookings as an inbox: new ones to answer, then the accepted ones.
class OnlineScreen extends StatelessWidget {
  final SalonStore store;
  const OnlineScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final today = Fmt.todayKey();
    final pending = store.pendingOnline();
    final accepted = store.visits
        .where((v) =>
            v.kind == VisitKind.online &&
            v.confirmed &&
            v.isActive &&
            v.dateKey.compareTo(today) >= 0)
        .toList()
      ..sort((a, b) {
        final day = a.dateKey.compareTo(b.dateKey);
        return day != 0 ? day : a.startMin.compareTo(b.startMin);
      });

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        const Text(
          'Online bookings',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.4),
        ),
        const SizedBox(height: 14),
        if (pending.isEmpty && accepted.isEmpty)
          const EmptyStateCard(
            icon: Icons.language_rounded,
            title: 'No online bookings',
            message: 'New bookings will wait here for you to confirm.',
          ),
        if (pending.isNotEmpty) ...[
          SectionHeader(title: 'New (${pending.length})'),
          const SizedBox(height: 8),
          for (final v in pending) _OnlineCard(store: store, visit: v),
        ],
        if (accepted.isNotEmpty) ...[
          const SizedBox(height: 8),
          SectionHeader(title: 'Confirmed (${accepted.length})'),
          const SizedBox(height: 8),
          for (final v in accepted) _OnlineCard(store: store, visit: v),
        ],
      ],
    );
  }
}

class _OnlineCard extends StatelessWidget {
  final SalonStore store;
  final Visit visit;
  const _OnlineCard({required this.store, required this.visit});

  @override
  Widget build(BuildContext context) {
    final phone = store.clientById(visit.clientId)?.phone ?? '';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => showVisitDetailSheet(context, store, visit.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      store.clientName(visit),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                  StatusPill(status: store.statusOf(visit)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${Fmt.relDay(visit.dateKey)}, ${Fmt.time(visit.startMin)} · ${Fmt.money(store.priceOf(visit.serviceIds))}',
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.gold),
              ),
              Text(
                store.servicesText(visit.serviceIds),
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
              if (phone.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: phone));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$phone copied.')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: Text(phone),
                  ),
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
