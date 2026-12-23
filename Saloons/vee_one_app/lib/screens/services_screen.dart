import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../sheets/detail_sheets.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ServicesScreen extends StatefulWidget {
  final SalonStore store;
  final bool showAppBar;

  const ServicesScreen({
    super.key,
    required this.store,
    this.showAppBar = true,
  });

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  String _category = 'All';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  IconData _catIcon(String cat) => switch (cat) {
        'Hair' => Icons.content_cut_rounded,
        'Beard & Grooming' => Icons.face_6_outlined,
        'Skin & Facial' => Icons.face_retouching_natural_rounded,
        'D-tan & Bleach' => Icons.wb_sunny_outlined,
        'Combos' => Icons.auto_awesome_rounded,
        'Nails & Spa' => Icons.spa_rounded,
        'Makeup' => Icons.brush_rounded,
        'Bridal' => Icons.diamond_outlined,
        'Offers' => Icons.local_offer_rounded,
        _ => Icons.sell_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final cats = store.allCategories;
        if (_category != 'All' && !cats.contains(_category)) {
          _category = 'All';
        }
        final q = _searchCtrl.text.trim().toLowerCase();
        final filtered = store.services.where((s) {
          if (_category != 'All' && s.category != _category) return false;
          if (q.isNotEmpty) {
            final hay = '${s.name} ${s.category} ${s.note}'.toLowerCase();
            if (!hay.contains(q)) return false;
          }
          return true;
        }).toList();

        final offerCount = store.services.where((s) => s.isPercentOffer || s.category == 'Offers').length;
        final comboCount = store.services.where((s) => s.category == 'Combos').length;

        final body = ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Services & prices',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      Text(
                        'Tap any service to edit price, offer % or duration',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => showServiceFormSheet(context, store),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Quick summary strip
            Row(
              children: [
                _MenuCountChip(
                  label: 'Total menu',
                  value: '${store.services.length}',
                  color: AppColors.primary,
                  bg: AppColors.primarySoft,
                ),
                const SizedBox(width: 8),
                _MenuCountChip(
                  label: 'Combos',
                  value: '$comboCount',
                  color: AppColors.teal,
                  bg: AppColors.tealSoft,
                ),
                const SizedBox(width: 8),
                _MenuCountChip(
                  label: 'Offers',
                  value: '$offerCount',
                  color: AppColors.gold,
                  bg: AppColors.goldSoft,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Search bar
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search haircuts, facials, combos, offers...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.primary),
                suffixIcon: q.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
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
            const SizedBox(height: 10),

            // Category filter pills (includes custom vendor categories)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', ...cats].map((c) {
                  final active = _category == c;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: active,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _category = c),
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.card,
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
                icon: Icons.sell_outlined,
                title: 'No services found',
                message: 'Add a new service, combo or offer, or try another category.',
                actionLabel: 'Add service',
                onAction: () => showServiceFormSheet(context, store),
              )
            else
              ...filtered.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ServiceMenuCard(
                      service: s,
                      icon: _catIcon(s.category),
                      onTap: () => showServiceFormSheet(context, store, existing: s),
                    ),
                  )),
          ],
        );

        if (!widget.showAppBar) return body;
        return Scaffold(
          appBar: AppBar(title: const Text('Services & prices')),
          body: body,
        );
      },
    );
  }
}

class _MenuCountChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bg;

  const _MenuCountChip({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(9)),
              child: Text(
                value,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color),
              ),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceMenuCard extends StatelessWidget {
  final ServiceItem service;
  final IconData icon;
  final VoidCallback onTap;

  const _ServiceMenuCard({
    required this.service,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = service;
    final isOffer = s.isPercentOffer;
    final isCombo = s.category == 'Combos';

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isOffer || isCombo ? AppColors.goldSoft : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: isOffer || isCombo ? AppColors.gold : AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                        height: 1.25,
                      ),
                    ),
                    if (s.note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        s.note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.muted,
                          height: 1.3,
                        ),
                      ),
                    ],
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: [
                        _MiniTag(
                          icon: Icons.schedule_rounded,
                          text: Fmt.duration(s.durationMin),
                          fg: AppColors.primary,
                          bg: AppColors.primarySoft,
                        ),
                        _MiniTag(
                          text: s.category,
                          fg: AppColors.ink2,
                          bg: AppColors.field,
                        ),
                        if (s.offerValidUntil.isNotEmpty)
                          _MiniTag(
                            icon: Icons.event_available_rounded,
                            text: 'Till ${s.offerValidUntil}',
                            fg: AppColors.gold,
                            bg: AppColors.goldSoft,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (isOffer)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${s.offerPercent}% OFF',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    )
                  else
                    Text(
                      Fmt.money(s.price),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  if (isOffer && s.price > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${Fmt.money(s.effectivePrice)} · was ${Fmt.money(s.price)}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Icon(Icons.edit_outlined, size: 17, color: AppColors.faint),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color fg;
  final Color bg;

  const _MiniTag({
    this.icon,
    required this.text,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11.5, color: fg),
            const SizedBox(width: 3),
          ],
          Text(
            text,
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg),
          ),
        ],
      ),
    );
  }
}
