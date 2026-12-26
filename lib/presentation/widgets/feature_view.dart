import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';

class FeatureView extends ConsumerStatefulWidget {
  const FeatureView({
    super.key,
    required this.sectionId,
    required this.skeleton,
    required this.child,
  });

  final String sectionId;
  final Widget skeleton;
  final Widget child;

  @override
  ConsumerState<FeatureView> createState() => _FeatureViewState();
}

class _FeatureViewState extends ConsumerState<FeatureView> {
  static final Set<String> _seen = <String>{};
  late bool _showIntroSkeleton;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _showIntroSkeleton = !_seen.contains(widget.sectionId);
    if (_showIntroSkeleton) {
      _timer = Timer(const Duration(milliseconds: 420), () {
        if (!mounted) return;
        _seen.add(widget.sectionId);
        setState(() => _showIntroSkeleton = false);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = ref.watch(shopReadyProvider);
    final busy = ref.watch(shopBusyProvider);
    if (!ready || busy || _showIntroSkeleton) return widget.skeleton;
    return widget.child;
  }
}
