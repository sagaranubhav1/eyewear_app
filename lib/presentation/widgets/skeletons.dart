import 'package:flutter/material.dart';

import 'shimmer.dart';

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView(
        children: [
          const _HeaderBones(),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final cardWidth = width > 1100
                  ? (width - 36) / 4
                  : (width - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < 4; i++)
                    SizedBox(width: cardWidth, child: const _StatBone()),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _PanelBone()),
              SizedBox(width: 12),
              Expanded(child: _PanelBone()),
            ],
          ),
        ],
      ),
    );
  }
}

class ListSectionSkeleton extends StatelessWidget {
  const ListSectionSkeleton({
    super.key,
    this.showSearch = true,
    this.rows = 6,
  });

  final bool showSearch;
  final int rows;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Column(
        children: [
          const _HeaderBones(),
          if (showSearch) ...[
            const SkeletonBone(height: 48, radius: 14),
            const SizedBox(height: 12),
          ],
          Expanded(
            child: ListView.separated(
              itemCount: rows,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, __) => const _ListTileBone(),
            ),
          ),
        ],
      ),
    );
  }
}

class PosSkeleton extends StatelessWidget {
  const PosSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 980;
    final catalog = Shimmer(
      child: Column(
        children: [
          const _HeaderBones(),
          const SkeletonBone(height: 40, radius: 12),
          const SizedBox(height: 12),
          const SkeletonBone(height: 48, radius: 14),
          const SizedBox(height: 12),
          Expanded(
            child: wide
                ? GridView.builder(
                    itemCount: 6,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1.05,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemBuilder: (_, __) => const SkeletonCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBone(width: 64, height: 10),
                          SizedBox(height: 10),
                          SkeletonBone(height: 14),
                          Spacer(),
                          SkeletonBone(width: 80, height: 12),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: 6,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, __) => const SkeletonCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SkeletonBone(width: 64, height: 10),
                                SizedBox(height: 8),
                                SkeletonBone(height: 14),
                                SizedBox(height: 8),
                                SkeletonBone(width: 120, height: 10),
                              ],
                            ),
                          ),
                          SkeletonBone(width: 56, height: 14),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );

    if (!wide) {
      return Column(
        children: [
          Expanded(child: catalog),
          const SizedBox(height: 10),
          const SkeletonBone(height: 64, radius: 20),
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: 3, child: catalog),
        const SizedBox(width: 16),
        const SizedBox(
          width: 360,
          child: Shimmer(
            child: SkeletonCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBone(width: 80, height: 16),
                  SizedBox(height: 16),
                  SkeletonBone(height: 48, radius: 14),
                  SizedBox(height: 12),
                  SkeletonBone(height: 48, radius: 14),
                  Spacer(),
                  SkeletonBone(height: 44, radius: 14),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class LabSkeleton extends StatelessWidget {
  const LabSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    return Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _HeaderBones(),
          Expanded(
            child: wide
                ? ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (var i = 0; i < 4; i++)
                        const Padding(
                          padding: EdgeInsets.only(right: 12),
                          child: SizedBox(
                            width: 260,
                            child: Column(
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: SkeletonBone(width: 90, height: 14),
                                ),
                                SizedBox(height: 10),
                                _JobBone(),
                                SizedBox(height: 8),
                                _JobBone(),
                              ],
                            ),
                          ),
                        ),
                    ],
                  )
                : ListView(
                    children: const [
                      _JobBone(),
                      SizedBox(height: 8),
                      _JobBone(),
                      SizedBox(height: 8),
                      _JobBone(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class DetailSkeleton extends StatelessWidget {
  const DetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeaderBones(),
          SkeletonCard(
            child: Row(
              children: [
                SkeletonBone(width: 120, height: 12),
                SizedBox(width: 16),
                SkeletonBone(width: 80, height: 12),
              ],
            ),
          ),
          SizedBox(height: 16),
          SkeletonBone(width: 140, height: 16),
          SizedBox(height: 8),
          SkeletonCard(
            child: Column(
              children: [
                SkeletonBone(height: 12),
                SizedBox(height: 10),
                SkeletonBone(height: 12),
                SizedBox(height: 10),
                SkeletonBone(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FormSkeleton extends StatelessWidget {
  const FormSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeaderBones(),
          SkeletonCard(
            child: Column(
              children: [
                SkeletonBone(height: 48, radius: 14),
                SizedBox(height: 10),
                SkeletonBone(height: 48, radius: 14),
                SizedBox(height: 10),
                SkeletonBone(height: 48, radius: 14),
                SizedBox(height: 10),
                SkeletonBone(height: 48, radius: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LoginSkeleton extends StatelessWidget {
  const LoginSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Shimmer(
        child: Center(
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SkeletonBone(width: 180, height: 28),
                SizedBox(height: 12),
                SkeletonBone(width: 160, height: 12),
                SizedBox(height: 24),
                SkeletonBone(height: 48, radius: 14),
                SizedBox(height: 24),
                SkeletonBone(width: 220, height: 72, radius: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppBootSkeleton extends StatelessWidget {
  const AppBootSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Padding(
        padding: EdgeInsets.all(24),
        child: DashboardSkeleton(),
      ),
    );
  }
}

class _HeaderBones extends StatelessWidget {
  const _HeaderBones();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBone(width: 220, height: 24),
          SizedBox(height: 8),
          SkeletonBone(width: 280, height: 12),
        ],
      ),
    );
  }
}

class _StatBone extends StatelessWidget {
  const _StatBone();

  @override
  Widget build(BuildContext context) {
    return const SkeletonCard(
      padding: EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBone(width: 120, height: 12),
          SizedBox(height: 16),
          SkeletonBone(width: 90, height: 24),
          SizedBox(height: 8),
          SkeletonBone(width: 140, height: 10),
        ],
      ),
    );
  }
}

class _PanelBone extends StatelessWidget {
  const _PanelBone();

  @override
  Widget build(BuildContext context) {
    return const SkeletonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBone(width: 140, height: 16),
          SizedBox(height: 14),
          _ListTileBone(),
          SizedBox(height: 10),
          _ListTileBone(),
        ],
      ),
    );
  }
}

class _ListTileBone extends StatelessWidget {
  const _ListTileBone();

  @override
  Widget build(BuildContext context) {
    return const SkeletonCard(
      child: Row(
        children: [
          SkeletonBone(width: 40, height: 40, radius: 20),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBone(width: 160, height: 12),
                SizedBox(height: 8),
                SkeletonBone(width: 110, height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JobBone extends StatelessWidget {
  const _JobBone();

  @override
  Widget build(BuildContext context) {
    return const SkeletonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBone(width: 80, height: 14),
          SizedBox(height: 10),
          SkeletonBone(height: 12),
          SizedBox(height: 8),
          SkeletonBone(width: 120, height: 10),
          SizedBox(height: 12),
          SkeletonBone(width: 90, height: 32, radius: 12),
        ],
      ),
    );
  }
}
