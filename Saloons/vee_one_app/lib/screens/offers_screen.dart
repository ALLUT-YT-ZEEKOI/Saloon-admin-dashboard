import 'package:flutter/material.dart';
import '../models/offer_catalog.dart';
import '../store/salon_store.dart';

String offerDate(BuildContext context, String day) =>
    MaterialLocalizations.of(context).formatMediumDate(Fmt.parseKey(day));

class OffersScreen extends StatefulWidget {
  final SalonStore store;
  final ValueChanged<String> book;
  final ValueChanged<Promotion?>? edit;
  final Widget? feedback;
  final String owner;
  const OffersScreen({
    super.key,
    required this.store,
    required this.book,
    this.edit,
    this.feedback,
    this.owner = 'vendor',
  });
  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  String type = 'All', status = 'All';
  bool saved = false;
  @override
  Widget build(BuildContext context) {
    final catalog = widget.store.offers;
    final manage = widget.edit != null;
    final today = Fmt.todayKey();
    return ListenableBuilder(
      listenable: catalog,
      builder: (context, _) {
        final live = catalog.live(today).toList();
        final all = manage ? catalog.visible.toList() : live;
        final favorites = catalog.favorites[widget.owner] ?? <String>{};
        final list = all.reversed
            .where(
              (p) =>
                  (type == 'All' || p.type == type) &&
                  (status == 'All' || p.status(today) == status) &&
                  (!saved || favorites.contains(p.item.id)),
            )
            .toList();
        final width = MediaQuery.sizeOf(context).width;
        return Scaffold(
          appBar: AppBar(
            title: Text(manage ? 'Offers & promotions' : 'Salon offers'),
            actions: [
              if (widget.feedback != null)
                IconButton(
                  tooltip: 'Customer feedback',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => widget.feedback!),
                  ),
                  icon: const Icon(Icons.reviews_outlined),
                ),
            ],
          ),
          bottomNavigationBar: manage
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Align(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: () {
                            setState(() {
                              type = 'All';
                              status = 'All';
                              saved = false;
                            });
                            widget.edit!(null);
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Create offer'),
                        ),
                      ),
                    ),
                  ),
                )
              : null,
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1140),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 17, 14, 17),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        colors: [Color(0xff371944), Color(0xff8b355c)],
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${live.length} live ${live.length == 1 ? "offer" : "offers"}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 23,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                manage
                                    ? '${all.where((p) => p.status(today) == "Scheduled").length} scheduled   ·   ${all.where((p) => p.status(today) == "Paused").length} paused'
                                    : 'Save your favourites and book a time.',
                                style: const TextStyle(
                                  color: Color(0xfff6dae7),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.feedback != null)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => widget.feedback!,
                              ),
                            ),
                            icon: const Icon(
                              Icons.star_rounded,
                              color: Color(0xffffd78b),
                            ),
                            label: Text(
                              catalog.reviews.isEmpty
                                  ? 'Feedback'
                                  : '${(catalog.reviews.values.fold<int>(0, (a, r) => a + r.stars) / catalog.reviews.length).toStringAsFixed(1)} (${catalog.reviews.length})',
                            ),
                          )
                        else
                          const Icon(
                            Icons.local_offer_outlined,
                            size: 36,
                            color: Colors.white,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final t in [
                                'All',
                                'Single',
                                'Combo',
                                'Bulk',
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    label: Text(t),
                                    selected: type == t,
                                    showCheckmark: false,
                                    onSelected: (_) => setState(() => type = t),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Saved offers',
                        onPressed: () => setState(() => saved = !saved),
                        icon: Icon(
                          saved ? Icons.favorite : Icons.favorite_border,
                          color: const Color(0xff993b63),
                        ),
                      ),
                      if (manage)
                        PopupMenuButton<String>(
                          tooltip: 'Filter by status',
                          initialValue: status,
                          icon: Icon(
                            status == 'All' ? Icons.tune : Icons.filter_alt,
                          ),
                          onSelected: (v) => setState(() => status = v),
                          itemBuilder: (_) => [
                            for (final s in [
                              'All',
                              'Active',
                              'Scheduled',
                              'Paused',
                              'Expired',
                            ])
                              PopupMenuItem(value: s, child: Text(s)),
                          ],
                        ),
                    ],
                  ),
                  if (saved || status != 'All')
                    Wrap(
                      spacing: 8,
                      children: [
                        if (saved)
                          InputChip(
                            label: const Text('Saved'),
                            onDeleted: () => setState(() => saved = false),
                          ),
                        if (status != 'All')
                          InputChip(
                            label: Text(status),
                            onDeleted: () => setState(() => status = 'All'),
                          ),
                      ],
                    ),
                  const SizedBox(height: 10),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 50),
                      child: Center(
                        child: Text(
                          saved
                              ? 'Tap the heart on an offer to save it.'
                              : all.isEmpty
                              ? 'No offers yet. Create your first offer below.'
                              : 'No offers match this selection.',
                        ),
                      ),
                    ),
                  LayoutBuilder(
                    builder: (context, box) {
                      final columns = width >= 1100
                          ? 3
                          : width >= 740
                          ? 2
                          : 1;
                      return Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: [
                          for (final p in list)
                            SizedBox(
                              width:
                                  (box.maxWidth - 14 * (columns - 1)) / columns,
                              child: OfferCard(
                                key: ValueKey(p.item.id),
                                offer: p,
                                today: today,
                                liked: favorites.contains(p.item.id),
                                favorite: () => catalog.toggleFavorite(
                                  widget.owner,
                                  p.item.id,
                                ),
                                book: () => widget.book(p.item.id),
                                edit: manage ? () => widget.edit!(p) : null,
                                pause: manage
                                    ? () => catalog.togglePause(p)
                                    : null,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class OfferCard extends StatelessWidget {
  final Promotion offer;
  final String today;
  final bool liked;
  final VoidCallback? favorite, book, edit, pause;
  const OfferCard({
    super.key,
    required this.offer,
    required this.today,
    this.liked = false,
    this.favorite,
    this.book,
    this.edit,
    this.pause,
  });
  @override
  Widget build(BuildContext context) {
    final p = offer;
    final status = p.status(today);
    final active = p.valid(today);
    final (accent, tint, icon) = switch (p.type) {
      'Combo' => (
        const Color(0xff7c4167),
        const Color(0xfffae9f2),
        Icons.auto_awesome_rounded,
      ),
      'Bulk' => (
        const Color(0xff13685d),
        const Color(0xffe2f5ee),
        Icons.groups_rounded,
      ),
      _ => (
        const Color(0xff654193),
        const Color(0xfff0e9fb),
        Icons.content_cut_rounded,
      ),
    };
    final until = offerDate(context, p.end);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: accent, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${p.type}  ·  $status',
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        p.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                if (favorite != null)
                  IconButton(
                    tooltip: liked ? 'Remove from saved' : 'Save to favourites',
                    onPressed: favorite,
                    icon: Icon(
                      liked ? Icons.favorite : Icons.favorite_outline,
                      color: liked ? const Color(0xffac315e) : Colors.black45,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              p.details,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            if (p.terms.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  p.terms,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xff695d70),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  Fmt.money(p.item.price),
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  Fmt.money(p.original),
                  style: const TextStyle(
                    decoration: TextDecoration.lineThrough,
                    color: Colors.black54,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xffe7f7ef),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 5,
                      horizontal: 8,
                    ),
                    child: Text(
                      'Save ${Fmt.money(p.original - p.item.price)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: Color(0xff106545),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.schedule, size: 16),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${Fmt.duration(p.item.durationMin)}  ·  ${status == "Expired"
                        ? "Ended $until"
                        : status == "Scheduled"
                        ? "${offerDate(context, p.start)} – $until"
                        : "Valid until $until"}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            if (book != null) ...[
              const Divider(height: 24),
              Row(
                children: [
                  if (edit != null) ...[
                    IconButton.outlined(
                      tooltip: 'Edit offer',
                      onPressed: edit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                    ),
                    const SizedBox(width: 6),
                    if (status != 'Expired')
                      TextButton(
                        onPressed: pause,
                        child: Text(p.paused ? 'Resume' : 'Pause'),
                      ),
                    const Spacer(),
                  ],
                  if (active)
                    Expanded(
                      flex: 4,
                      child: FilledButton(
                        onPressed: book,
                        child: const Text('Book now'),
                      ),
                    ),
                  if (!active)
                    Text(
                      status == 'Expired' ? 'Offer ended' : status,
                      style: TextStyle(color: accent),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
