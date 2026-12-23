import 'package:flutter/material.dart';

import '../models/salon_models.dart';
import '../sheets/detail_sheets.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';

/// While a "new" client is typed, offer saved clients so none is added twice.
class ClientMatches extends StatelessWidget {
  final SalonStore store;
  final TextEditingController name, phone;
  final ValueChanged<String> onPick;
  const ClientMatches({
    super.key,
    required this.store,
    required this.name,
    required this.phone,
    required this.onPick,
  });

  static String _digits(String value) => value.replaceAll(RegExp(r'\D'), '');

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([name, phone]),
    builder: (context, _) {
      final n = name.text.trim().toLowerCase();
      final p = _digits(phone.text);
      final found = store.clients
          .where((c) =>
              (n.length >= 2 && c.name.toLowerCase().contains(n)) ||
              (p.length >= 4 && _digits(c.phone).contains(p)))
          .take(3)
          .toList();
      return Column(
        children: [
          for (final c in found)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history_rounded, color: AppColors.primary),
              title: Text(c.name),
              subtitle: Text(c.phone.isEmpty ? 'No phone number' : c.phone),
              trailing: const Text(
                'Use',
                style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              onTap: () => onPick(c.id),
            ),
        ],
      );
    },
  );
}

/// One line that tells the desk who is standing in front of them.
class ClientHistoryLine extends StatelessWidget {
  final SalonStore store;
  final String clientId;
  const ClientHistoryLine({super.key, required this.store, required this.clientId});

  @override
  Widget build(BuildContext context) {
    final client = store.clientById(clientId);
    if (client == null) return const SizedBox.shrink();
    final stats = store.clientStats(client);
    final favourite = stats.favoriteServiceId;
    final parts = [
      Fmt.plural(stats.visitCount, 'visit'),
      if (stats.lastDateKey != null) 'last ${Fmt.relDay(stats.lastDateKey!)}',
      if (favourite != null) 'usually ${store.servicesText([favourite])}',
      if (store.billingEnabled && stats.dueAmount > 0) '${Fmt.money(stats.dueAmount)} due',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
      child: Text(
        [parts.join(' · '), if (client.note.isNotEmpty) client.note].join('\n'),
        style: const TextStyle(fontSize: 12, color: AppColors.muted),
      ),
    );
  }
}

/// Recent visits on the client profile.
class ClientVisitList extends StatelessWidget {
  final SalonStore store;
  final String clientId;
  const ClientVisitList({super.key, required this.store, required this.clientId});

  @override
  Widget build(BuildContext context) {
    final visits = store.visits.where((v) => v.clientId == clientId).toList()
      ..sort((a, b) {
        final day = b.dateKey.compareTo(a.dateKey);
        return day != 0 ? day : b.startMin.compareTo(a.startMin);
      });
    if (visits.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        const Text('Visit history', style: TextStyle(fontWeight: FontWeight.w800)),
        for (final Visit v in visits.take(10))
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(store.servicesText(v.serviceIds)),
            subtitle: Text('${Fmt.relDay(v.dateKey)} · ${store.statusOf(v).label}'),
            trailing: Text(
              Fmt.money(store.billById(v.billId)?.total ?? store.priceOf(v.serviceIds)),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            onTap: () => showVisitDetailSheet(context, store, v.id),
          ),
      ],
    );
  }
}
