import 'package:flutter/material.dart';
import '../models/offer_catalog.dart';
import '../models/salon_models.dart';
import '../store/salon_store.dart';

class ReviewButton extends StatelessWidget {
  final SalonStore store;
  final Visit visit;
  const ReviewButton({super.key, required this.store, required this.visit});
  @override
  Widget build(BuildContext context) {
    if (visit.status != VisitStatus.completed) return const SizedBox.shrink();
    final catalog = store.offers;
    return ListenableBuilder(
      listenable: catalog,
      builder: (ctx, _) {
        final prior = catalog.reviews[OfferCatalog.reviewKey(visit)];
        return OutlinedButton.icon(
          icon: const Icon(Icons.star_outline),
          label: Text(
            prior == null ? 'Rate visit' : 'Edit rating · ${prior.stars}/5',
          ),
          onPressed: () async {
            int stars = prior?.stars ?? 0;
            String comment = prior?.comment ?? '';
            final service = store.servicesText(visit.serviceIds);
            final accepted = await showDialog<bool>(
              context: ctx,
              builder: (dialog) => StatefulBuilder(
                builder: (ctx, refresh) => AlertDialog(
                  title: const Text('How was your visit?'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(service),
                        const SizedBox(height: 12),
                        FittedBox(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (int i = 1; i <= 5; i++)
                                IconButton(
                                  tooltip: '$i stars',
                                  onPressed: () => refresh(() => stars = i),
                                  icon: Icon(
                                    i <= stars
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    size: 34,
                                    color: const Color(0xffb97816),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          [
                            'Choose a rating',
                            'Poor',
                            'Fair',
                            'Good',
                            'Very good',
                            'Excellent',
                          ][stars],
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          initialValue: comment,
                          maxLines: 3,
                          maxLength: 400,
                          decoration: const InputDecoration(
                            labelText: 'Comment (optional)',
                            hintText: 'What went well? What could improve?',
                          ),
                          onChanged: (v) => comment = v,
                        ),
                        const Text(
                          'Saved on this device.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: stars == 0
                          ? null
                          : () => Navigator.pop(dialog, true),
                      child: const Text('Save feedback'),
                    ),
                  ],
                ),
              ),
            );
            if (accepted == true && ctx.mounted) {
              catalog.rate(visit, service, stars, comment);
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('Thank you for your feedback.')),
              );
            }
          },
        );
      },
    );
  }
}

class FeedbackScreen extends StatelessWidget {
  final SalonStore store;
  const FeedbackScreen({super.key, required this.store});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Customer feedback')),
    body: ListenableBuilder(
      listenable: store.offers,
      builder: (context, _) {
        final reviews = store.offers.reviews;
        final visits = {
          for (final v in store.visits.where(
            (v) => v.status == VisitStatus.completed,
          ))
            OfferCatalog.reviewKey(v): v,
        };
        final pending = visits.entries.where(
          (e) => !reviews.containsKey(e.key),
        );
        final avg = reviews.isEmpty
            ? 'No ratings yet'
            : '${(reviews.values.fold<int>(0, (a, r) => a + r.stars) / reviews.length).toStringAsFixed(1)} / 5  ·  ${reviews.length} rated';
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(avg, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text(
                  'Collect feedback from customers after a completed visit.',
                ),
                if (pending.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      'Awaiting feedback',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                for (final e in pending)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.clientById(e.value.clientId)?.name ?? 'Guest',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${e.value.dateKey} · ${store.servicesText(e.value.serviceIds)}',
                          ),
                          ReviewButton(store: store, visit: e.value),
                        ],
                      ),
                    ),
                  ),
                if (reviews.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      'Reviews',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                for (final r in reviews.values.toList().reversed)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${"★" * r.stars}  ·  ${r.day}',
                            style: const TextStyle(
                              color: Color(0xff946219),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            r.service,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (r.comment.isNotEmpty) Text(r.comment),
                          if (visits[r.key] != null)
                            ReviewButton(store: store, visit: visits[r.key]!),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
