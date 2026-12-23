import 'package:flutter/material.dart';
import '../sheets/detail_sheets.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dropdown.dart';
import '../widgets/common_widgets.dart';

class ClientsScreen extends StatefulWidget {
  final SalonStore store;

  const ClientsScreen({super.key, required this.store});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final _searchCtrl = TextEditingController();
  String _filter = 'all'; // all | regular | new | due
  String _sort = 'recent'; // recent | name | spend | visits

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Widget _sortIcon(IconData icon) => Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 18, color: AppColors.primary),
      );

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final filter = !store.billingEnabled && _filter == 'due' ? 'all' : _filter;
    final sort = !store.billingEnabled && _sort == 'spend' ? 'recent' : _sort;
    final monthAgo = Fmt.addDays(Fmt.todayKey(), -30);
    final rows = store.clients.map((c) => (c, store.clientStats(c))).toList();
    final regulars = rows.where((r) => r.$2.visitCount >= 1).length;
    final fresh = rows.where((r) => Fmt.dateKey(r.$1.createdAt).compareTo(monthAgo) >= 0).length;
    final dueRows = rows.where((r) => r.$2.dueAmount > 0).toList();
    final dueSum = dueRows.fold<int>(0, (a, r) => a + r.$2.dueAmount);

    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = rows.where((r) {
      final (c, st) = r;
      if (filter == 'regular' && st.visitCount < 1) return false;
      if (filter == 'new' && Fmt.dateKey(c.createdAt).compareTo(monthAgo) < 0) return false;
      if (filter == 'due' && st.dueAmount <= 0) return false;
      if (q.isEmpty) return true;
      return '${c.name} ${c.phone} ${c.note}'.toLowerCase().contains(q);
    }).toList();

    filtered.sort((a, b) => switch (sort) {
          'name' => a.$1.name.compareTo(b.$1.name),
          'spend' => b.$2.totalSpent.compareTo(a.$2.totalSpent),
          'visits' => b.$2.visitCount.compareTo(a.$2.visitCount),
          _ => (b.$2.lastDateKey ?? '').compareTo(a.$2.lastDateKey ?? ''),
        });

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Clients',
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                  ),
                  Text(
                    !store.billingEnabled ? '${store.clients.length} saved' : '${store.clients.length} saved · ${Fmt.money(dueSum)} pending',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => showClientFormSheet(context, store),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _ClientStatPill('Total', '${rows.length}', Icons.people_outline_rounded, AppColors.primary),
              _ClientStatPill('Active', '$regulars', Icons.repeat_rounded, AppColors.ok),
              _ClientStatPill('New', '$fresh', Icons.auto_awesome_rounded, AppColors.teal),
              if (store.billingEnabled) _ClientStatPill('Due', Fmt.money(dueSum), Icons.payments_outlined, AppColors.danger),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search name or mobile...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.primary),
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () async {
                final picked = await showPremiumPickerSheet<String>(
                  context: context,
                  title: 'Sort clients',
                  subtitle: 'Choose how your client directory is ordered',
                  selectedValue: sort,
                  options: [
                    PremiumPickerOption(
                      value: 'recent',
                      label: 'Recent visit',
                      subtitle: 'Most recently visited first',
                      leading: _sortIcon(Icons.history_rounded),
                    ),
                    PremiumPickerOption(
                      value: 'name',
                      label: 'Name A–Z',
                      subtitle: 'Alphabetical order',
                      leading: _sortIcon(Icons.sort_by_alpha_rounded),
                    ),
                    if (store.billingEnabled) PremiumPickerOption(
                      value: 'spend',
                      label: 'Top spend',
                      subtitle: 'Highest total billing first',
                      leading: _sortIcon(Icons.workspace_premium_rounded),
                    ),
                    PremiumPickerOption(
                      value: 'visits',
                      label: 'Most visits',
                      subtitle: 'Most loyal regulars first',
                      leading: _sortIcon(Icons.repeat_rounded),
                    ),
                  ],
                );
                if (picked != null) setState(() => _sort = picked);
              },
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.line),
                ),
                child: const Icon(Icons.sort_rounded, size: 20, color: AppColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ('all', 'All'),
              ('regular', 'Active'),
              ('new', 'New (30d)'),
              if (store.billingEnabled) ('due', 'Pending due (${dueRows.length})'),
            ].map((item) {
              final active = filter == item.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(item.$2),
                  selected: active,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _filter = item.$1),
                  selectedColor: AppColors.primary,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : AppColors.ink2,
                  ),
                  side: BorderSide(color: active ? AppColors.primary : AppColors.line),
                  shape: const StadiumBorder(),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          EmptyStateCard(
            icon: Icons.people_outline_rounded,
            title: 'No matching clients',
            message: 'Try clearing your search or add a new client.',
            actionLabel: 'Add client',
            onAction: () => showClientFormSheet(context, store),
          )
        else
          ...filtered.map((entry) {
            final (c, st) = entry;
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => showClientDetailSheet(context, store, c.id),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        PersonAvatar(name: c.name, color: AppColors.clientColor(c.name), size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${c.phone.isEmpty ? "No phone" : c.phone} · ${Fmt.plural(st.visitCount, 'visit')}',
                                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        if (store.billingEnabled) Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              Fmt.money(st.totalSpent),
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                            ),
                            if (st.dueAmount > 0)
                              Text(
                                '${Fmt.money(st.dueAmount)} due',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.danger,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _ClientStatPill extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _ClientStatPill(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 7),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
              Text(label, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }
}
