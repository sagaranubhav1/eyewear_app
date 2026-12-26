import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum ToastTone { success, error, warning, info }

class AppToast {
  AppToast._();

  static final AppToast instance = AppToast._();
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final List<_ToastEntry> _entries = [];
  OverlayEntry? _overlay;

  static void success(String message, {String title = 'Done'}) =>
      instance.show(message, title: title, tone: ToastTone.success);

  static void error(String message, {String title = 'Could not complete'}) =>
      instance.show(message, title: title, tone: ToastTone.error);

  static void warning(String message, {String title = 'Check this'}) =>
      instance.show(message, title: title, tone: ToastTone.warning);

  static void info(String message, {String title = 'Notice'}) =>
      instance.show(message, title: title, tone: ToastTone.info);

  void show(
    String message, {
    required String title,
    required ToastTone tone,
    Duration duration = const Duration(milliseconds: 3200),
  }) {
    final overlay = navigatorKey.currentState?.overlay;
    if (overlay == null) return;

    final entry = _ToastEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      message: message,
      tone: tone,
    );
    _entries.add(entry);
    if (_entries.length > 3) {
      _entries.removeAt(0);
    }
    _ensureOverlay(overlay);
    _overlay?.markNeedsBuild();

    entry.timer = Timer(duration, () => dismiss(entry.id));
  }

  void dismiss(String id) {
    final index = _entries.indexWhere((entry) => entry.id == id);
    if (index < 0) return;
    _entries[index].timer?.cancel();
    _entries.removeAt(index);
    if (_entries.isEmpty) {
      _overlay?.remove();
      _overlay = null;
      return;
    }
    _overlay?.markNeedsBuild();
  }

  void _ensureOverlay(OverlayState overlay) {
    if (_overlay != null) return;
    _overlay = OverlayEntry(builder: (context) => _ToastHost(entries: _entries, onDismiss: dismiss));
    overlay.insert(_overlay!);
  }
}

class _ToastEntry {
  _ToastEntry({
    required this.id,
    required this.title,
    required this.message,
    required this.tone,
  });

  final String id;
  final String title;
  final String message;
  final ToastTone tone;
  Timer? timer;
}

class _ToastHost extends StatelessWidget {
  const _ToastHost({required this.entries, required this.onDismiss});

  final List<_ToastEntry> entries;
  final ValueChanged<String> onDismiss;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    return IgnorePointer(
      ignoring: false,
      child: SafeArea(
        child: Align(
          alignment: wide ? Alignment.topRight : Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, wide ? 20 : 12, 16, 0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ToastCard(entry: entry, onDismiss: () => onDismiss(entry.id)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({required this.entry, required this.onDismiss});

  final _ToastEntry entry;
  final VoidCallback onDismiss;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tone = widget.entry.tone;
    final color = switch (tone) {
      ToastTone.success => AppColors.success,
      ToastTone.error => AppColors.danger,
      ToastTone.warning => AppColors.warning,
      ToastTone.info => AppColors.info,
    };
    final icon = switch (tone) {
      ToastTone.success => Icons.check_circle_rounded,
      ToastTone.error => Icons.error_rounded,
      ToastTone.warning => Icons.warning_amber_rounded,
      ToastTone.info => Icons.info_rounded,
    };
    final type = AppTypography.instance;

    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0.08, -0.12), end: Offset.zero).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      ),
      child: FadeTransition(
        opacity: _controller,
        child: Material(
          color: Colors.transparent,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
              boxShadow: [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.10),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.entry.title, style: type.toastTitle),
                        const SizedBox(height: 4),
                        Text(widget.entry.message, style: type.toastBody),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onDismiss,
                    icon: const Icon(Icons.close, size: 18, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
