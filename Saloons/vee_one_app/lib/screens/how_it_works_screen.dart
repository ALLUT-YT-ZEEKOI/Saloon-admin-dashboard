import 'package:flutter/material.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';

class HowItWorksScreen extends StatelessWidget {
  final SalonStore store;

  const HowItWorksScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        '1. Book or add walk-in',
        'Use Quick Walk-in or Book Slot. Pick a client and services, then choose a time.',
        Icons.person_add_alt_1_rounded,
        AppColors.primary,
        AppColors.primarySoft,
      ),
      (
        '2. Check in or start',
        'Tap Check in if the client needs to wait. Tap Start service to check in and start immediately.',
        Icons.hourglass_top_rounded,
        AppColors.gold,
        AppColors.goldSoft,
      ),
      (
        '3. In service & extend',
        'Tap Start when a waiting client is ready. Extend time keeps the price unchanged. Open the visit to add a service.',
        Icons.more_time_rounded,
        AppColors.teal,
        AppColors.tealSoft,
      ),
      (
        store.billingEnabled ? '4. Finish, bill & receipt' : '4. Finish service',
        store.billingEnabled
            ? 'Tap Finish & bill, collect via Cash, UPI, or Card, and view or share the receipt instantly.'
            : 'Tap Finish service to mark the visit complete.',
        store.billingEnabled ? Icons.receipt_long_rounded : Icons.check_circle_outline,
        AppColors.ok,
        AppColors.okSoft,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('How it works')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4C2860), AppColors.primary],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'The front desk in 4 simple steps',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                SizedBox(height: 6),
                Text(
                  'Built for every salon, studio & beauty parlour — slots automatically free up when each service duration ends.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.cream, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...steps.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: s.$5,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(s.$3, color: s.$4, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.$1,
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                s.$2,
                                style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
