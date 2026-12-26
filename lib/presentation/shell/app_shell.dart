import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/access/role_access.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/enums.dart';
import '../providers/app_providers.dart';
import '../widgets/app_sheet.dart';

class NavItem {
  const NavItem(this.path, this.label, this.icon, this.group);
  final String path;
  final String label;
  final IconData icon;
  final String group;
}

const navItems = [
  NavItem('/', 'Dashboard', Icons.space_dashboard_outlined, 'Today'),
  NavItem('/pos', 'Point of sale', Icons.point_of_sale_outlined, 'Today'),
  NavItem('/billing', 'Billing & sales', Icons.receipt_long_outlined, 'Today'),
  NavItem('/collections', 'Collections', Icons.inventory_2_outlined, 'Today'),
  NavItem('/appointments', 'Appointments', Icons.event_outlined, 'Today'),
  NavItem('/customers', 'Customers', Icons.people_outline, 'Care'),
  NavItem('/face-size', 'Face size scan', Icons.face_retouching_natural, 'Care'),
  NavItem('/follow-ups', 'Follow-ups', Icons.notifications_active_outlined, 'Care'),
  NavItem('/offers', 'Offers & loyalty', Icons.local_offer_outlined, 'Care'),
  NavItem('/lab', 'Lab board', Icons.science_outlined, 'Workshop'),
  NavItem('/repairs', 'Repairs', Icons.build_outlined, 'Workshop'),
  NavItem('/inventory', 'Inventory', Icons.grid_view_outlined, 'Stock'),
  NavItem('/labels', 'Barcode labels', Icons.qr_code_2_outlined, 'Stock'),
  NavItem('/lens-grid', 'Lens power grid', Icons.grid_on_outlined, 'Stock'),
  NavItem('/purchasing', 'Purchasing', Icons.local_shipping_outlined, 'Stock'),
  NavItem('/cash', 'Cash & expenses', Icons.account_balance_wallet_outlined, 'Office'),
  NavItem('/reports', 'Reports', Icons.insights_outlined, 'Office'),
  NavItem('/marketing', 'Google Ads', Icons.campaign_outlined, 'Office'),
  NavItem('/tools', 'Optical tools', Icons.calculate_outlined, 'Office'),
  NavItem('/settings', 'Settings', Icons.settings_outlined, 'Office'),
];

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(sessionProvider);
    final shop = ref.watch(shopProvider);
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 1100;
    final location = GoRouterState.of(context).uri.path;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
            _openSearch(context, ref),
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            _openSearch(context, ref),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Row(
            children: [
              if (desktop)
                _Sidebar(
                  location: location,
                  staffName: staff?.name ?? '',
                  role: staff?.role.label ?? '',
                  staffRole: staff?.role,
                  shopName: shop.settings.name,
                  branch: shop.settings.branchName,
                  onSignOut: () => ref.read(sessionProvider.notifier).signOut(),
                ),
              Expanded(
                child: Column(
                  children: [
                    _TopBar(
                      desktop: desktop,
                      onSearch: () => _openSearch(context, ref),
                      onMenu: desktop
                          ? null
                          : () => Scaffold.of(context).openDrawer(),
                      onMore: desktop ? null : () => _openMore(context),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          desktop ? 24 : 16,
                          8,
                          desktop ? 24 : 16,
                          desktop ? 24 : 16,
                        ),
                        child: SizedBox.expand(child: child),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          drawer: desktop
              ? null
              : Drawer(
                  child: _Sidebar(
                    location: location,
                    staffName: staff?.name ?? '',
                    role: staff?.role.label ?? '',
                    staffRole: staff?.role,
                    shopName: shop.settings.name,
                    branch: shop.settings.branchName,
                    onSignOut: () => ref.read(sessionProvider.notifier).signOut(),
                  ),
                ),
          bottomNavigationBar: desktop
              ? null
              : NavigationBar(
                  selectedIndex: _mobileIndex(location, staff?.role),
                  onDestinationSelected: (index) {
                    context.go(_mobilePaths(staff?.role)[index]);
                  },
                  destinations: [
                    const NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), label: 'Home'),
                    if (staff?.role.canDispense ?? false)
                      const NavigationDestination(icon: Icon(Icons.point_of_sale_outlined), label: 'POS'),
                    if ((staff?.role.canWorkshop ?? false) || (staff?.role.canExamine ?? false))
                      const NavigationDestination(icon: Icon(Icons.science_outlined), label: 'Lab'),
                    const NavigationDestination(icon: Icon(Icons.people_outline), label: 'People'),
                    if (staff?.role.canSeeStock ?? false)
                      const NavigationDestination(icon: Icon(Icons.grid_view_outlined), label: 'Stock'),
                  ],
                ),
        ),
      ),
    );
  }

  List<String> _mobilePaths(StaffRole? role) {
    return [
      '/',
      if (role?.canDispense ?? false) '/pos',
      if ((role?.canWorkshop ?? false) || (role?.canExamine ?? false)) '/lab',
      '/customers',
      if (role?.canSeeStock ?? false) '/inventory',
    ];
  }

  int _mobileIndex(String location, StaffRole? role) {
    final paths = _mobilePaths(role);
    for (var i = 0; i < paths.length; i++) {
      final path = paths[i];
      if (path == '/') continue;
      if (location.startsWith(path)) return i;
    }
    return 0;
  }

  void _openMore(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final role = ProviderScope.containerOf(context).read(sessionProvider)?.role;
    showAppSheet<void>(
      context: context,
      builder: (context) => _MoreSheet(location: location, role: role),
    );
  }

  void _openSearch(BuildContext context, WidgetRef ref) {
    final shop = ref.read(shopProvider);
    showDialog<void>(
      context: context,
      builder: (context) {
        var query = '';
        return StatefulBuilder(
          builder: (context, setState) {
            final q = query.toLowerCase();
            final customers = shop.customers
                .where((c) => c.name.toLowerCase().contains(q) || c.phone.contains(q))
                .take(5);
            final products = shop.products
                .where((p) =>
                    p.name.toLowerCase().contains(q) ||
                    p.sku.toLowerCase().contains(q) ||
                    p.barcode.contains(q))
                .take(5);
            final invoices = shop.sales
                .where((sale) => sale.number.toLowerCase().contains(q))
                .take(5);
            return AlertDialog(
              title: const Text('Search the shop'),
              content: SizedBox(
                width: MediaQuery.sizeOf(context).width,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Customer, phone, invoice, SKU or barcode',
                      ),
                      onChanged: (value) => setState(() => query = value),
                    ),
                    const SizedBox(height: 12),
                    for (final customer in customers)
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: Text(customer.name),
                        subtitle: Text(customer.phone),
                        onTap: () {
                          Navigator.pop(context);
                          context.go('/customers/${customer.id}');
                        },
                      ),
                    for (final product in products)
                      ListTile(
                        leading: const Icon(Icons.visibility_outlined),
                        title: Text(product.name),
                        subtitle: Text(product.sku),
                        onTap: () {
                          Navigator.pop(context);
                          context.go('/inventory');
                        },
                      ),
                    for (final sale in invoices)
                      ListTile(
                        leading: const Icon(Icons.receipt_long_outlined),
                        title: Text(sale.number),
                        subtitle: Text(sale.status.label),
                        onTap: () {
                          Navigator.pop(context);
                          context.go('/billing/${sale.id}');
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.desktop,
    required this.onSearch,
    this.onMenu,
    this.onMore,
  });

  final bool desktop;
  final VoidCallback onSearch;
  final VoidCallback? onMenu;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          if (!desktop)
            Builder(
              builder: (context) => IconButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu),
              ),
            ),
          Expanded(
            child: InkWell(
              onTap: onSearch,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: AppColors.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Search customers, frames, orders',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.instance.bodyMuted,
                      ),
                    ),
                    if (desktop) ...[
                      const SizedBox(width: 8),
                      Text('⌘K', style: AppTypography.instance.caption),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (onMore != null)
            IconButton(
              tooltip: 'More',
              onPressed: onMore,
              icon: const Icon(Icons.apps),
            ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.location,
    required this.staffName,
    required this.role,
    required this.staffRole,
    required this.shopName,
    required this.branch,
    required this.onSignOut,
  });

  final String location;
  final String staffName;
  final String role;
  final StaffRole? staffRole;
  final String shopName;
  final String branch;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 268,
      color: AppColors.ink,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('LUMEN', style: AppTypography.instance.brandMarkSm),
                  const SizedBox(height: 8),
                  Text(
                    shopName,
                    style: AppTypography.instance.titleSm.copyWith(color: Colors.white, fontSize: 18),
                  ),
                  const SizedBox(height: 4),
                  Text(branch, style: AppTypography.instance.navMuted),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: _navChildren(),
              ),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.teal,
                child: Icon(Icons.person, color: Colors.white, size: 18),
              ),
              title: Text(staffName, style: AppTypography.instance.titleSm.copyWith(color: Colors.white)),
              subtitle: Text(role, style: AppTypography.instance.navMuted),
              trailing: IconButton(
                onPressed: onSignOut,
                icon: const Icon(Icons.logout, color: Colors.white70),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _navChildren() {
    final children = <Widget>[];
    String? group;
    for (final item in navItems) {
      if (staffRole != null && !RoleAccess.canOpen(staffRole!, item.path)) {
        continue;
      }
      if (group != item.group) {
        group = item.group;
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
            child: Text(
              item.group.toUpperCase(),
              style: AppTypography.instance.overline,
            ),
          ),
        );
      }
      children.add(
        _NavTile(
          item: item,
          selected: item.path == '/'
              ? location == '/'
              : location.startsWith(item.path),
        ),
      );
    }
    return children;
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.item, required this.selected});

  final NavItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    // Keep group tracking local to the parent by mutating a captured variable.
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        selected: selected,
        selectedTileColor: Colors.white.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(item.icon, color: selected ? AppColors.gold : Colors.white70),
        title: Text(
          item.label,
          style: AppTypography.instance.nav.copyWith(
            color: selected ? Colors.white : Colors.white70,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        onTap: () {
          Navigator.of(context).maybePop();
          context.go(item.path);
        },
      ),
    );
  }
}

class _MoreSheet extends StatefulWidget {
  const _MoreSheet({required this.location, this.role});

  final String location;
  final StaffRole? role;

  @override
  State<_MoreSheet> createState() => _MoreSheetState();
}

class _MoreSheetState extends State<_MoreSheet> {
  String _query = '';

  bool _selected(NavItem item) {
    if (item.path == '/') return widget.location == '/';
    return widget.location.startsWith(item.path);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final visible = navItems.where((item) {
      if (widget.role != null && !RoleAccess.canOpen(widget.role!, item.path)) {
        return false;
      }
      if (query.isEmpty) return true;
      return item.label.toLowerCase().contains(query) ||
          item.group.toLowerCase().contains(query);
    }).toList();

    final groups = <String, List<NavItem>>{};
    for (final item in visible) {
      groups.putIfAbsent(item.group, () => []).add(item);
    }

    return AppSheetScaffold(
      title: 'More',
      subtitle: 'Jump to any counter, clinic or office screen.',
      searchHint: 'Search sections',
      onSearch: (value) => setState(() => _query = value),
      child: visible.isEmpty
          ? Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Text('No sections match that search.', style: AppTypography.instance.bodyMuted),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                for (final entry in groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                    child: Text(
                      entry.key.toUpperCase(),
                      style: AppTypography.instance.label.copyWith(
                        color: AppColors.muted,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: entry.value.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.35,
                    ),
                    itemBuilder: (context, index) {
                      final item = entry.value[index];
                      final selected = _selected(item);
                      return Material(
                        color: selected
                            ? AppColors.teal.withValues(alpha: 0.1)
                            : AppColors.canvas,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            Navigator.pop(context);
                            context.go(item.path);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              children: [
                                Icon(
                                  item.icon,
                                  size: 20,
                                  color: selected ? AppColors.teal : AppColors.ink,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.instance.titleSm.copyWith(
                                      color: selected ? AppColors.teal : AppColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
    );
  }
}
