import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dropdown.dart';
import '../widgets/common_widgets.dart';
import '../widgets/vee_logo.dart';

Future<void> showFinishAndBillSheet(
  BuildContext context,
  SalonStore store,
  Visit visit,
) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _FinishBillSheet(store: store, visit: visit),
  );
}

class _FinishBillSheet extends StatefulWidget {
  final SalonStore store;
  final Visit visit;

  const _FinishBillSheet({required this.store, required this.visit});

  @override
  State<_FinishBillSheet> createState() => _FinishBillSheetState();
}

class _FinishBillSheetState extends State<_FinishBillSheet> {
  late List<BillItem> _items;
  bool _markPaid = true;
  PaymentMethod _method = PaymentMethod.upi;

  @override
  void initState() {
    super.initState();
    _items = widget.visit.serviceIds.map((id) {
      final s = widget.store.serviceById(id);
      return BillItem(
        serviceId: id,
        name: s?.name ?? 'Service',
        price: s?.effectivePrice ?? 0,
      );
    }).toList();
  }

  void _addExtraService(ServiceItem s) {
    setState(() {
      _items.add(BillItem(serviceId: s.id, name: s.name, price: s.effectivePrice));
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final total = _items.fold<int>(0, (a, x) => a + x.price);
    final client = store.clientById(widget.visit.clientId);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            Text(
              'Finish & bill · ${client?.name ?? "Client"}',
              style: const TextStyle(fontSize: 18.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            if (store.staffManagementEnabled) Text(
              'Stylist: ${store.staffName(widget.visit.staffId)}',
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.lineSoft),
              ),
              child: Column(
                children: [
                  ..._items.asMap().entries.map((entry) {
                    final i = entry.key;
                    final item = entry.value;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            Fmt.money(item.price),
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                          ),
                          if (_items.length > 1)
                            IconButton(
                              onPressed: () => setState(() => _items.removeAt(i)),
                              icon: const Icon(Icons.close_rounded, size: 17, color: AppColors.muted),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    );
                  }),
                  const Divider(height: 18),
                  Row(
                    children: [
                      const Text('Total', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      Text(
                        Fmt.money(total),
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final picked = await showPremiumPickerSheet<ServiceItem>(
                  context: context,
                  title: 'Add extra service',
                  subtitle: '${store.services.length} services available',
                  searchable: true,
                  searchHint: 'Search service or category...',
                  options: store.services
                      .map((s) => PremiumPickerOption<ServiceItem>(
                            value: s,
                            label: s.name,
                            subtitle: '${s.category} · ${Fmt.duration(s.durationMin)}',
                            badgeText: s.priceDisplay,
                            badgeFg: AppColors.primary,
                            badgeBg: AppColors.primarySoft,
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.goldSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.content_cut_rounded,
                                size: 18,
                                color: AppColors.gold,
                              ),
                            ),
                          ))
                      .toList(),
                );
                if (picked != null) _addExtraService(picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle_outline_rounded, size: 18, color: AppColors.primary),
                    SizedBox(width: 7),
                    Text(
                      'Add extra service',
                      style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Payment status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Paid now')),
                    selected: _markPaid,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _markPaid = true),
                    selectedColor: AppColors.okSoft,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _markPaid ? AppColors.ok : AppColors.ink2,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Pay later (Due)')),
                    selected: !_markPaid,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _markPaid = false),
                    selectedColor: AppColors.dangerSoft,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: !_markPaid ? AppColors.danger : AppColors.ink2,
                    ),
                  ),
                ),
              ],
            ),
            if (_markPaid) ...[
              const SizedBox(height: 12),
              Row(
                children: PaymentMethod.values.map((m) {
                  final active = _method == m;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: () => setState(() => _method = m),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: active ? AppColors.primary : AppColors.field,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Column(
                            children: [
                              Icon(m.icon, size: 19, color: active ? Colors.white : AppColors.ink2),
                              const SizedBox(height: 3),
                              Text(
                                m.label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: active ? Colors.white : AppColors.ink2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                final bill = store.finishAndCreateBill(
                  visitId: widget.visit.id,
                  items: _items,
                  isPaid: _markPaid,
                  method: _markPaid ? _method : null,
                );
                Navigator.pop(context);
                showReceiptSheet(context, store, bill);
              },
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(_markPaid ? 'Complete & Generate Receipt' : 'Save Unpaid Bill'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showCollectPaymentSheet(
  BuildContext context,
  SalonStore store,
  Bill bill,
) {
  PaymentMethod chosen = PaymentMethod.upi;
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final client = store.clientById(bill.clientId);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              Text(
                'Collect payment · #${bill.no}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                '${client?.name ?? "Client"} · ${bill.items.map((e) => e.name).join(" + ")}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
              const SizedBox(height: 18),
              Row(
                children: PaymentMethod.values.map((m) {
                  final active = chosen == m;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => chosen = m),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: active ? AppColors.primary : AppColors.field,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Icon(m.icon, size: 22, color: active ? Colors.white : AppColors.ink2),
                              const SizedBox(height: 4),
                              Text(
                                m.label,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: active ? Colors.white : AppColors.ink2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  store.collectPayment(bill.id, chosen);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Receipt #${bill.no} marked paid (${chosen.label}).')),
                  );
                },
                child: Text('Mark Paid · ${Fmt.money(bill.total)}'),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showReceiptSheet(
  BuildContext context,
  SalonStore store,
  Bill bill,
) {
  final client = store.clientById(bill.clientId);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetHandle(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                const FindMyStyleWordmark(height: 28),
                const SizedBox(height: 8),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: bill.isPaid ? AppColors.okSoft : AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'RECEIPT #${bill.no} · ${bill.isPaid ? "PAID" : "UNPAID"}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: bill.isPaid ? AppColors.ok : AppColors.danger,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 10),
                _ReceiptRow('Client', client?.name ?? 'Client'),
                if (store.staffManagementEnabled) _ReceiptRow('Stylist', store.staffName(bill.staffId)),
                if (bill.method != null) _ReceiptRow('Paid via', bill.method!.label),
                const SizedBox(height: 8),
                const Divider(),
                const SizedBox(height: 8),
                ...bill.items.map((x) => _ReceiptRow(x.name, Fmt.money(x.price))),
                const SizedBox(height: 8),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    Text(
                      Fmt.money(bill.total),
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReceiptRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
          ),
          Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
