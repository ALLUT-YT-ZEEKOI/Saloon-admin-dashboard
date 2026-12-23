import 'package:flutter/material.dart';
import '../models/salon_models.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';

/// Opens a clean, searchable, categorized multi-select service picker sheet
/// so booking forms never bloat with long scrolling lists of service chips.
Future<Set<String>?> showServiceMultiPickerSheet({
  required BuildContext context,
  required SalonStore store,
  required Set<String> initialSelectedIds,
  String title = 'Select services',
  String subtitle = 'Tap to add one or more services',
  String confirmLabel = 'Done',
  bool showPlusPrefix = false,
}) {
  return showModalBottomSheet<Set<String>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _ServiceMultiPickerSheet(
      store: store,
      initialSelectedIds: initialSelectedIds,
      title: title,
      subtitle: subtitle,
      confirmLabel: confirmLabel,
      showPlusPrefix: showPlusPrefix,
    ),
  );
}

/// Compact inline service selector field for Walk-in, Book Slot, and Extend Visit.
/// Displays selected service pills cleanly + a single button to open the full picker sheet.
class ServiceSelectorField extends StatelessWidget {
  final SalonStore store;
  final Set<String> selectedIds;
  final ValueChanged<Set<String>> onChanged;
  final String pickerTitle;
  final String pickerSubtitle;
  final String buttonLabel;
  final String emptyHint;
  final bool showPlusPrefix;

  const ServiceSelectorField({
    super.key,
    required this.store,
    required this.selectedIds,
    required this.onChanged,
    this.pickerTitle = 'Select services',
    this.pickerSubtitle = 'Search, filter by category & tap to select',
    this.buttonLabel = 'Add / change services',
    this.emptyHint = 'No services selected yet',
    this.showPlusPrefix = false,
  });

  @override
  Widget build(BuildContext context) {
    final selectedItems = selectedIds
        .map((id) => store.serviceById(id))
        .whereType<ServiceItem>()
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selectedItems.isNotEmpty) ...[
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: selectedItems.map((s) {
              return Container(
                padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        '${s.name} · ${showPlusPrefix ? '+' : ''}${s.durationMin}m · ${s.priceDisplay}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    GestureDetector(
                      onTap: () {
                        final next = Set<String>.from(selectedIds)..remove(s.id);
                        onChanged(next);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded, size: 12, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
        ] else ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              emptyHint,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],

        // Clean single-tap trigger opening the categorized searchable picker sheet
        Material(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () async {
              FocusScope.of(context).unfocus();
              final picked = await showServiceMultiPickerSheet(
                context: context,
                store: store,
                initialSelectedIds: selectedIds,
                title: pickerTitle,
                subtitle: pickerSubtitle,
                showPlusPrefix: showPlusPrefix,
              );
              if (picked != null) {
                onChanged(picked);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line, width: 1.2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.add_rounded, size: 19, color: Colors.white),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          buttonLabel,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '${store.services.length} services · search by name or category',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_right_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ServiceMultiPickerSheet extends StatefulWidget {
  final SalonStore store;
  final Set<String> initialSelectedIds;
  final String title;
  final String subtitle;
  final String confirmLabel;
  final bool showPlusPrefix;

  const _ServiceMultiPickerSheet({
    required this.store,
    required this.initialSelectedIds,
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
    required this.showPlusPrefix,
  });

  @override
  State<_ServiceMultiPickerSheet> createState() => _ServiceMultiPickerSheetState();
}

class _ServiceMultiPickerSheetState extends State<_ServiceMultiPickerSheet> {
  late Set<String> _draft;
  final _searchCtrl = TextEditingController();
  String _category = 'All';

  @override
  void initState() {
    super.initState();
    _draft = Set<String>.from(widget.initialSelectedIds);
  }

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
    final cats = ['All', ...store.allCategories];
    final q = _searchCtrl.text.trim().toLowerCase();

    final filtered = store.services.where((s) {
      if (_category != 'All' && s.category != _category) return false;
      if (q.isNotEmpty) {
        final hay = '${s.name} ${s.category} ${s.note}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    final dur = store.durationOf(_draft.toList());
    final price = store.priceOf(_draft.toList());
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final maxH = MediaQuery.sizeOf(context).height * 0.86;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            if (_draft.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  '${_draft.length} selected',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          widget.subtitle,
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    filled: false,
                    hintText: 'Search haircut, beard, facial, combo...',
                    hintStyle: const TextStyle(color: AppColors.faint, fontSize: 13.5),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.primary),
                    suffixIcon: q.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.muted),
                          )
                        : null,
                  ),
                ),
              ),
            ),

            // Category filter pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: cats.map((c) {
                  final active = _category == c;
                  return Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(99),
                      onTap: () => setState(() => _category = c),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: active ? AppColors.primary : AppColors.bg,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: active ? AppColors.primary : AppColors.lineSoft,
                          ),
                        ),
                        child: Text(
                          c,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : AppColors.ink2,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 1, color: AppColors.lineSoft),

            // Clean Vertical Service Rows
            Flexible(
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.search_off_rounded, size: 32, color: AppColors.muted),
                          SizedBox(height: 10),
                          Text(
                            'No matching services found',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.muted),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 7),
                      itemBuilder: (ctx, i) {
                        final s = filtered[i];
                        final selected = _draft.contains(s.id);
                        final isOffer = s.isPercentOffer;
                        final isCombo = s.category == 'Combos';

                        return Material(
                          color: selected ? AppColors.primarySoft : const Color(0xFFFDFAF6),
                          borderRadius: BorderRadius.circular(15),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(15),
                            onTap: () => setState(() {
                              if (selected) {
                                _draft.remove(s.id);
                              } else {
                                _draft.add(s.id);
                              }
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: selected ? AppColors.primary : AppColors.lineSoft,
                                  width: selected ? 1.5 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: isOffer || isCombo
                                          ? AppColors.goldSoft
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(11),
                                      border: Border.all(
                                        color: isOffer || isCombo
                                            ? AppColors.goldBorder
                                            : AppColors.lineSoft,
                                      ),
                                    ),
                                    child: Icon(
                                      _catIcon(s.category),
                                      size: 18,
                                      color: isOffer || isCombo
                                          ? AppColors.gold
                                          : AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                            color: selected ? AppColors.primary : AppColors.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 1.5),
                                        Text(
                                          '${widget.showPlusPrefix ? '+' : ''}${s.durationMin} min · ${s.category}${s.note.isNotEmpty ? ' · ${s.note}' : ''}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.muted,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: isOffer ? AppColors.gold : Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: isOffer ? AppColors.gold : AppColors.lineSoft,
                                      ),
                                    ),
                                    child: Text(
                                      s.priceDisplay,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: isOffer ? Colors.white : AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 140),
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: selected ? AppColors.primary : Colors.transparent,
                                      border: Border.all(
                                        color: selected ? AppColors.primary : AppColors.line,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: selected
                                        ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Sticky confirmation bar
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(top: BorderSide(color: AppColors.lineSoft)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _draft.isEmpty
                              ? 'Nothing selected'
                              : '${_draft.length} service${_draft.length == 1 ? '' : 's'} · ${Fmt.duration(dur)}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          _draft.isEmpty ? 'Tap items above to pick' : Fmt.money(price),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_draft.isNotEmpty) ...[
                    TextButton(
                      onPressed: () => setState(() => _draft.clear()),
                      style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                      child: const Text('Clear', style: TextStyle(fontSize: 12.5)),
                    ),
                    const SizedBox(width: 4),
                  ],
                  FilledButton(
                    onPressed: () => Navigator.pop(context, _draft),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(110, 48),
                    ),
                    child: Text(widget.confirmLabel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
