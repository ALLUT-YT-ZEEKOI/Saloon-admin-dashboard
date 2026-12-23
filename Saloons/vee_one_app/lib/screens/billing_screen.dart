import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../sheets/billing_sheets.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class BillingScreen extends StatefulWidget {
  final SalonStore store;

  const BillingScreen({super.key, required this.store});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  String _filter = 'all'; // all | unpaid | paid

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final t = Fmt.todayKey();
    final paidToday = store.paidOn(t);
    final collected = store.sumTotal(paidToday);
    final unpaid = store.unpaidBills();
    final dueTotal = store.sumTotal(unpaid);

    final shown = switch (_filter) {
      'unpaid' => unpaid,
      'paid' => store.bills.where((b) => b.isPaid).toList(),
      _ => store.bills,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        const Text(
          'Billing',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.4),
        ),
        Text(
          '${Fmt.plural(paidToday.length, 'paid bill')} today · ${Fmt.plural(unpaid.length, 'pending bill')}',
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 14),

        // Revenue hero strip
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4C2860), AppColors.primary, Color(0xFF2B1437)],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'COLLECTED TODAY',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: AppColors.cream.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Fmt.money(collected),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'PENDING DUE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.goldLight.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Fmt.money(dueTotal),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.goldLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Filter pills
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ('all', 'All (${store.bills.length})'),
              ('unpaid', 'Unpaid (${unpaid.length})'),
              ('paid', 'Paid (${store.bills.where((b) => b.isPaid).length})'),
            ].map((item) {
              final active = _filter == item.$1;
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

        if (shown.isEmpty)
          const EmptyStateCard(
            icon: Icons.receipt_long_rounded,
            title: 'No bills here',
            message: 'Finished visits and receipts will appear here.',
          )
        else
          ...shown.map((b) {
            final client = store.clientById(b.clientId);
            final staff = store.staffById(b.staffId);
            final prefix = store.staffManagementEnabled ? '${staff?.name ?? "Any stylist"} - ' : '';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => b.isPaid
                      ? showReceiptSheet(context, store, b)
                      : showCollectPaymentSheet(context, store, b),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: b.isPaid ? AppColors.okSoft : AppColors.dangerSoft,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            b.isPaid ? Icons.check_circle_outline_rounded : Icons.payments_outlined,
                            color: b.isPaid ? AppColors.ok : AppColors.danger,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${client?.name ?? "Client"} · #${b.no}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                b.items.map((e) => e.name).join(' + '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                              ),
                              Text(
                                '$prefix${b.isPaid ? "Paid via ${b.method?.label ?? ""}" : "Payment pending"}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: b.isPaid ? AppColors.ok : AppColors.danger,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              Fmt.money(b.total),
                              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            if (!b.isPaid)
                              FilledButton(
                                onPressed: () => showCollectPaymentSheet(context, store, b),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.danger,
                                  minimumSize: const Size(0, 30),
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                ),
                                child: const Text('Collect', style: TextStyle(fontSize: 11)),
                              )
                            else
                              const Text(
                                'Receipt ›',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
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
