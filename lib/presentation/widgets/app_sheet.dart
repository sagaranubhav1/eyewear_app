import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class SheetOption<T> {
  const SheetOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.keywords = '',
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final String keywords;

  bool matches(String query) {
    if (query.isEmpty) return true;
    final haystack = '$label ${subtitle ?? ''} $keywords'.toLowerCase();
    return haystack.contains(query);
  }
}

Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double maxHeightFactor = 0.86,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.ink.withValues(alpha: 0.42),
    builder: (context) {
      final media = MediaQuery.of(context);
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 560,
              maxHeight: media.size.height * maxHeightFactor,
            ),
            child: Material(
              color: AppColors.card,
              elevation: 0,
              clipBehavior: Clip.antiAlias,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              child: builder(context),
            ),
          ),
        ),
      );
    },
  );
}

class AppSheetScaffold extends StatelessWidget {
  const AppSheetScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.searchHint,
    this.onSearch,
  });

  final String title;
  final String? subtitle;
  final String? searchHint;
  final ValueChanged<String>? onSearch;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final type = AppTypography.instance;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 10),
        Container(
          width: 42,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.line,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: type.title),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      Text(subtitle!, style: type.bodyMuted),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        if (onSearch != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: TextField(
              autofocus: false,
              onChanged: onSearch,
              decoration: InputDecoration(
                hintText: searchHint ?? 'Search',
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
        Flexible(child: child),
      ],
    );
  }
}

class SheetPick<T> {
  const SheetPick(this.value);
  final T value;
}

Future<SheetPick<T>?> showAppOptionSheet<T>({
  required BuildContext context,
  required String title,
  required List<SheetOption<T>> options,
  T? selected,
  String? subtitle,
  String searchHint = 'Search options',
}) {
  return showAppSheet<SheetPick<T>>(
    context: context,
    builder: (context) => _OptionSheet<T>(
      title: title,
      subtitle: subtitle,
      options: options,
      selected: selected,
      searchHint: searchHint,
    ),
  );
}

class _OptionSheet<T> extends StatefulWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.searchHint,
    this.subtitle,
    this.selected,
  });

  final String title;
  final String? subtitle;
  final List<SheetOption<T>> options;
  final T? selected;
  final String searchHint;

  @override
  State<_OptionSheet<T>> createState() => _OptionSheetState<T>();
}

class _OptionSheetState<T> extends State<_OptionSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final visible = widget.options.where((option) => option.matches(query)).toList();
    final showSearch = widget.options.length > 6;

    return AppSheetScaffold(
      title: widget.title,
      subtitle: widget.subtitle,
      searchHint: widget.searchHint,
      onSearch: showSearch ? (value) => setState(() => _query = value) : null,
      child: visible.isEmpty
          ? Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Text('No matches.', style: AppTypography.instance.bodyMuted),
            )
          : ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
              itemCount: visible.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final option = visible[index];
                final selected = option.value == widget.selected;
                return _SheetChoice(
                  label: option.label,
                  subtitle: option.subtitle,
                  icon: option.icon,
                  selected: selected,
                  onTap: () => Navigator.pop(context, SheetPick(option.value)),
                );
              },
            ),
    );
  }
}

class AppPickerField<T> extends StatefulWidget {
  const AppPickerField({
    super.key,
    required this.label,
    required this.options,
    required this.onSelected,
    this.value,
    this.hint = 'Select',
    this.sheetTitle,
    this.searchHint,
    this.enabled = true,
  });

  final String label;
  final T? value;
  final List<SheetOption<T>> options;
  final ValueChanged<T> onSelected;
  final String hint;
  final String? sheetTitle;
  final String? searchHint;
  final bool enabled;

  @override
  State<AppPickerField<T>> createState() => _AppPickerFieldState<T>();
}

class _AppPickerFieldState<T> extends State<AppPickerField<T>> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    SheetOption<T>? current;
    for (final option in widget.options) {
      if (option.value == widget.value) {
        current = option;
        break;
      }
    }

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: !widget.enabled || _open
          ? null
          : () async {
              setState(() => _open = true);
              final picked = await showAppOptionSheet<T>(
                context: context,
                title: widget.sheetTitle ?? widget.label,
                options: widget.options,
                selected: widget.value,
                searchHint: widget.searchHint ?? 'Search ${widget.label}',
              );
              if (!mounted) return;
              setState(() => _open = false);
              if (picked != null) widget.onSelected(picked.value);
            },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: widget.label,
          enabled: widget.enabled,
          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
        child: Text(
          current?.label ?? widget.hint,
          style: current == null
              ? AppTypography.instance.bodyMuted
              : AppTypography.instance.body,
        ),
      ),
    );
  }
}

class _SheetChoice extends StatelessWidget {
  const _SheetChoice({
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.icon,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.teal.withValues(alpha: 0.08) : AppColors.canvas,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.teal : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: selected ? Colors.white : AppColors.ink,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTypography.instance.titleSm),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(subtitle!, style: AppTypography.instance.meta),
                    ],
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle_rounded, color: AppColors.teal, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
