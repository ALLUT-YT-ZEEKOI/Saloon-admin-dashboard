import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Data model for one option inside [PremiumDropdownField] or [showPremiumPickerSheet].
class PremiumPickerOption<T> {
  final T value;
  final String label;
  final String? subtitle;
  final String? badgeText;
  final Color? badgeFg;
  final Color? badgeBg;
  final Widget? leading;
  final String? searchText;

  const PremiumPickerOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.badgeText,
    this.badgeFg,
    this.badgeBg,
    this.leading,
    this.searchText,
  });
}

class _PickerResult<T> {
  final T value;
  const _PickerResult(this.value);
}

/// Opens a refined, optionally searchable modal bottom-sheet selector
/// styled in the FindMyStyle brand palette (`#3B1E4A`, `#FAF5EF`, `#B76F60`).
/// Returns `null` if dismissed; call [onPicked] inside [PremiumDropdownField]
/// to support nullable option values (e.g., `Any stylist`).
Future<T?> showPremiumPickerSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required List<PremiumPickerOption<T>> options,
  T? selectedValue,
  bool searchable = false,
  String searchHint = 'Search...',
  String emptyText = 'No matching options found',
}) async {
  final res = await _showPremiumPickerSheetResult<T>(
    context: context,
    title: title,
    subtitle: subtitle,
    options: options,
    selectedValue: selectedValue,
    searchable: searchable,
    searchHint: searchHint,
    emptyText: emptyText,
  );
  return res?.value;
}

Future<_PickerResult<T>?> _showPremiumPickerSheetResult<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required List<PremiumPickerOption<T>> options,
  T? selectedValue,
  bool searchable = false,
  String searchHint = 'Search...',
  String emptyText = 'No matching options found',
}) {
  return showModalBottomSheet<_PickerResult<T>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _PremiumPickerSheet<T>(
      title: title,
      subtitle: subtitle,
      options: options,
      selectedValue: selectedValue,
      searchable: searchable,
      searchHint: searchHint,
      emptyText: emptyText,
    ),
  );
}

class _PremiumPickerSheet<T> extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<PremiumPickerOption<T>> options;
  final T? selectedValue;
  final bool searchable;
  final String searchHint;
  final String emptyText;

  const _PremiumPickerSheet({
    required this.title,
    this.subtitle,
    required this.options,
    this.selectedValue,
    required this.searchable,
    required this.searchHint,
    required this.emptyText,
  });

  @override
  State<_PremiumPickerSheet<T>> createState() => _PremiumPickerSheetState<T>();
}

class _PremiumPickerSheetState<T> extends State<_PremiumPickerSheet<T>> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.options
        : widget.options.where((o) {
            final hay = '${o.label} ${o.subtitle ?? ''} ${o.badgeText ?? ''} ${o.searchText ?? ''}'
                .toLowerCase();
            return hay.contains(q);
          }).toList();

    final maxH = MediaQuery.sizeOf(context).height * 0.72;
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;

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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 18.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (widget.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppColors.muted, size: 22),
                  ),
                ],
              ),
            ),
            if (widget.searchable) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                    decoration: InputDecoration(
                      filled: false,
                      hintText: widget.searchHint,
                      hintStyle: const TextStyle(color: AppColors.faint, fontSize: 13.5),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.primary),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.muted),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ] else
              const SizedBox(height: 6),
            const Divider(height: 1, color: AppColors.lineSoft),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.search_off_rounded, color: AppColors.muted, size: 24),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.emptyText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 7),
                  itemBuilder: (ctx, i) {
                    final o = filtered[i];
                    final selected = o.value == widget.selectedValue;
                    return Material(
                      color: selected ? AppColors.primarySoft : const Color(0xFFFDFAF6),
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => Navigator.pop(ctx, _PickerResult<T>(o.value)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected ? AppColors.primary : AppColors.lineSoft,
                              width: selected ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              if (o.leading != null) ...[
                                o.leading!,
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      o.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                        color: selected ? AppColors.primary : AppColors.ink,
                                      ),
                                    ),
                                    if (o.subtitle != null && o.subtitle!.isNotEmpty) ...[
                                      const SizedBox(height: 1.5),
                                      Text(
                                        o.subtitle!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.muted,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (o.badgeText != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                  decoration: BoxDecoration(
                                    color: o.badgeBg ?? AppColors.field,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    o.badgeText!,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: o.badgeFg ?? AppColors.ink2,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 10),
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
          ],
        ),
      ),
    );
  }
}

/// Reusable premium dropdown trigger field that opens [showPremiumPickerSheet].
/// Drop-in replacement for Flutter's basic `DropdownButtonFormField`.
class PremiumDropdownField<T> extends StatelessWidget {
  final String? label;
  final String hint;
  final String sheetTitle;
  final String? sheetSubtitle;
  final T? value;
  final List<PremiumPickerOption<T>> options;
  final ValueChanged<T> onChanged;
  final IconData leadingIcon;
  final bool searchable;
  final String searchHint;

  const PremiumDropdownField({
    super.key,
    this.label,
    required this.hint,
    required this.sheetTitle,
    this.sheetSubtitle,
    required this.value,
    required this.options,
    required this.onChanged,
    this.leadingIcon = Icons.list_alt_rounded,
    this.searchable = false,
    this.searchHint = 'Search...',
  });

  @override
  Widget build(BuildContext context) {
    PremiumPickerOption<T>? selected;
    for (final o in options) {
      if (o.value == value) {
        selected = o;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: Text(
              label!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink2,
              ),
            ),
          ),
        ],
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: () async {
              FocusScope.of(context).unfocus();
              final picked = await _showPremiumPickerSheetResult<T>(
                context: context,
                title: sheetTitle,
                subtitle: sheetSubtitle,
                options: options,
                selectedValue: value,
                searchable: searchable,
                searchHint: searchHint,
              );
              if (picked != null) {
                onChanged(picked.value);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.line, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  if (selected?.leading != null)
                    selected!.leading!
                  else
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(leadingIcon, size: 18, color: AppColors.primary),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: selected == null
                        ? Text(
                            hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.faint,
                              fontWeight: FontWeight.w500,
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selected.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              if (selected.subtitle != null && selected.subtitle!.isNotEmpty) ...[
                                const SizedBox(height: 1),
                                Text(
                                  selected.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                  if (selected?.badgeText != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: selected!.badgeBg ?? AppColors.field,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        selected.badgeText!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: selected.badgeFg ?? AppColors.ink2,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 19,
                      color: AppColors.primary,
                    ),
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
