import 'package:flutter/material.dart';
import '../store/salon_store.dart';
import '../models/salon_models.dart';
import '../models/offer_catalog.dart';
import 'offers_screen.dart';

class OfferEditor extends StatefulWidget {
  final SalonStore store;
  final Promotion? existing;
  const OfferEditor({super.key, required this.store, this.existing});
  @override
  State<OfferEditor> createState() => _OfferEditorState();
}

class _OfferEditorState extends State<OfferEditor> {
  String type = 'Single', name = '', terms = '';
  int count = 2, amount = 0;
  bool percent = false;
  final selected = <ServiceItem>{};
  final priceInput = TextEditingController();
  late DateTimeRange dates;
  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    final now = DateUtils.dateOnly(DateTime.now());
    dates = DateTimeRange(start: now, end: now.add(const Duration(days: 30)));
    if (p == null) return;
    type = p.type;
    name = p.title;
    terms = p.terms;
    count = p.quantity < 2 ? 2 : p.quantity;
    amount = p.item.price;
    priceInput.text = '$amount';
    selected.addAll(
      widget.store.services.where((s) => p.serviceIds.contains(s.id)),
    );
    if (p.status(Fmt.todayKey()) != 'Expired') {
      dates = DateTimeRange(
        start: Fmt.parseKey(p.start),
        end: Fmt.parseKey(p.end),
      );
    }
  }

  @override
  void dispose() {
    priceInput.dispose();
    super.dispose();
  }

  Future<void> pickServices() async {
    final draft = selected.toSet();
    var query = '';
    final result = await showModalBottomSheet<Set<ServiceItem>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (ctx, refresh) {
          final items = widget.store.services
              .where(
                (s) =>
                    s.category != 'Offers' &&
                    s.category != 'Combos' &&
                    s.effectivePrice > 0 &&
                    '${s.name} ${s.category}'.toLowerCase().contains(query),
              )
              .toList();
          return AnimatedPadding(
            duration: const Duration(milliseconds: 120),
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: FractionallySizedBox(
              heightFactor: .88,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        type == 'Combo'
                            ? 'Choose at least two services'
                            : 'Choose a service',
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search services',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (v) =>
                            refresh(() => query = v.trim().toLowerCase()),
                      ),
                      Expanded(
                        child: items.isEmpty
                            ? const Center(child: Text('No matching services'))
                            : ListView.builder(
                                itemCount: items.length,
                                itemBuilder: (_, i) {
                                  final s = items[i];
                                  return CheckboxListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(s.name),
                                    subtitle: Text(
                                      '${Fmt.money(s.effectivePrice)} · ${Fmt.duration(s.durationMin)}',
                                    ),
                                    value: draft.contains(s),
                                    onChanged: (v) {
                                      if (type != 'Combo') {
                                        Navigator.pop(sheet, {s});
                                        return;
                                      }
                                      refresh(() {
                                        if (v == true) {
                                          draft.add(s);
                                        } else {
                                          draft.remove(s);
                                        }
                                      });
                                    },
                                  );
                                },
                              ),
                      ),
                      if (type == 'Combo')
                        FilledButton(
                          onPressed: draft.length < 2
                              ? null
                              : () => Navigator.pop(sheet, draft),
                          child: Text('Use ${draft.length} services'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    if (mounted && result != null) {
      setState(() {
        selected
          ..clear()
          ..addAll(result);
      });
    }
  }

  Future<void> preview(int price, int quantity) async {
    final start = Fmt.dateKey(dates.start), end = Fmt.dateKey(dates.end);
    Promotion create(OfferCatalog catalog, {Promotion? replace}) =>
        catalog.create(
          selected.toList(),
          quantity,
          name,
          price,
          start,
          end,
          terms,
          replace: replace,
        );
    final sample = create(OfferCatalog())
      ..paused = widget.existing?.paused ?? false;
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Offer preview'),
        contentPadding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 400,
            child: OfferCard(offer: sample, today: Fmt.todayKey()),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              widget.existing == null ? 'Save offer' : 'Save changes',
            ),
          ),
        ],
      ),
    );
    if (!mounted || save != true) return;
    create(widget.store.offers, replace: widget.existing);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${name.trim()} saved')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final qty = type == 'Bulk' ? count : 1;
    final total =
        selected.fold<int>(0, (sum, s) => sum + s.effectivePrice) * qty;
    final duration =
        selected.fold<int>(0, (sum, s) => sum + s.durationMin) * qty;
    final price = percent ? (total * (100 - amount) / 100).round() : amount;
    final priceOk = price > 0 && price < total;
    final problem = name.trim().isEmpty
        ? 'Enter an offer name'
        : selected.length < (type == 'Combo' ? 2 : 1)
        ? 'Choose the included services'
        : duration > 480
        ? 'Choose services under 8 hours'
        : !priceOk
        ? 'Set a discounted price above zero'
        : null;
    Widget group(String title, List<Widget> children) => Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Create offer' : 'Edit offer'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(14),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              group('1   Offer details', [
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    for (final t in ['Single', 'Combo', 'Bulk'])
                      ButtonSegment(value: t, label: Text(t)),
                  ],
                  selected: {type},
                  onSelectionChanged: (v) => setState(() {
                    type = v.single;
                    selected.clear();
                  }),
                ),
                const SizedBox(height: 10),
                Text(switch (type) {
                  'Combo' => 'Bundle two or more services in one visit.',
                  'Bulk' => 'One service for a group, in consecutive slots.',
                  _ => 'Give a discount on one service.',
                }, style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: name,
                  decoration: const InputDecoration(
                    labelText: 'Offer name',
                    hintText: 'Weekend special',
                  ),
                  maxLength: 50,
                  onChanged: (v) => setState(() => name = v),
                ),
                if (type == 'Bulk')
                  DropdownButtonFormField<int>(
                    initialValue: count,
                    decoration: const InputDecoration(labelText: 'Group size'),
                    items: [
                      for (int i = 2; i <= 10; i++)
                        DropdownMenuItem(value: i, child: Text('$i guests')),
                    ],
                    onChanged: (v) => setState(() => count = v!),
                  ),
                for (final s in selected)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.name),
                    subtitle: Text(
                      '${Fmt.duration(s.durationMin)} · ${Fmt.money(s.effectivePrice)}',
                    ),
                    trailing: IconButton(
                      tooltip: 'Remove service',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => selected.remove(s)),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: pickServices,
                  icon: const Icon(Icons.add),
                  label: Text(
                    selected.isEmpty ? 'Choose services' : 'Change services',
                  ),
                ),
              ]),
              group('2   Set your price', [
                if (total > 0)
                  Text(
                    'Regular price ${Fmt.money(total)}  ·  ${Fmt.duration(duration)}',
                  ),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('Final price')),
                    ButtonSegment(value: true, label: Text('% off')),
                  ],
                  selected: {percent},
                  onSelectionChanged: (v) => setState(() {
                    percent = v.single;
                    amount = 0;
                    priceInput.clear();
                  }),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: priceInput,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: InputDecoration(
                    labelText: percent ? 'Discount (%)' : 'Offer price (₹)',
                    errorText:
                        total > 0 && priceInput.text.isNotEmpty && !priceOk
                        ? 'Enter a discount below the regular price'
                        : null,
                  ),
                  onChanged: (v) =>
                      setState(() => amount = int.tryParse(v) ?? 0),
                ),
                if (priceOk)
                  Text(
                    'Customer pays ${Fmt.money(price)}  ·  Saves ${Fmt.money(total - price)}',
                    style: const TextStyle(
                      color: Color(0xff116647),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ]),
              group('3   Dates & terms', [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.date_range),
                  trailing: const Icon(Icons.edit_calendar_outlined),
                  title: const Text('Valid booking dates'),
                  subtitle: Text(
                    '${offerDate(context, Fmt.dateKey(dates.start))} – ${offerDate(context, Fmt.dateKey(dates.end))}',
                  ),
                  onTap: () async {
                    final now = DateTime.now();
                    final range = await showDateRangePicker(
                      context: context,
                      initialDateRange: dates,
                      firstDate: dates.start.isBefore(now) ? dates.start : now,
                      lastDate: DateTime(now.year + 5, 12, 31),
                    );
                    if (mounted && range != null) setState(() => dates = range);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: terms,
                  decoration: const InputDecoration(
                    labelText: 'Terms & instructions (optional)',
                  ),
                  maxLength: 300,
                  maxLines: 3,
                  onChanged: (v) => terms = v,
                ),
              ]),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (problem != null)
                Text(problem, style: const TextStyle(fontSize: 12)),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(240, 48)),
                onPressed: problem == null ? () => preview(price, qty) : null,
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Preview offer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
