import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/access/role_access.dart';
import '../../core/feedback/app_toast.dart';
import '../features/appointments/appointments_screen.dart';
import '../features/billing/billing_screen.dart';
import '../features/billing/invoice_detail_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/cash/cash_screen.dart';
import '../features/collections/collections_screen.dart';
import '../features/customers/customer_detail_screen.dart';
import '../features/customers/customers_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/facesize/face_size_screen.dart';
import '../features/followups/followups_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../features/labels/labels_screen.dart';
import '../features/offers/offers_screen.dart';
import '../features/lab/lab_screen.dart';
import '../features/lens/lens_grid_screen.dart';
import '../features/marketing/marketing_screen.dart';
import '../features/pos/pos_screen.dart';
import '../features/purchasing/purchasing_screen.dart';
import '../features/repairs/repairs_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/tools/tools_screen.dart';
import '../providers/app_providers.dart';
import '../shell/app_shell.dart';
import '../widgets/feature_view.dart';
import '../widgets/skeletons.dart';

Widget _gated(String sectionId, Widget skeleton, Widget child) {
  return FeatureView(sectionId: sectionId, skeleton: skeleton, child: child);
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: AppToast.navigatorKey,
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final staff = ref.read(sessionProvider);
      final signedIn = staff != null;
      final loggingIn = state.matchedLocation == '/login';
      if (!signedIn && !loggingIn) return '/login';
      if (signedIn && loggingIn) return '/';
      if (staff != null && !RoleAccess.canOpen(staff.role, state.matchedLocation)) {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => _gated('login', const LoginSkeleton(), const LoginScreen()),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => _gated('dashboard', const DashboardSkeleton(), const DashboardScreen()),
          ),
          GoRoute(
            path: '/pos',
            builder: (context, state) => _gated('pos', const PosSkeleton(), const PosScreen()),
          ),
          GoRoute(
            path: '/billing',
            builder: (context, state) =>
                _gated('billing', const ListSectionSkeleton(), const BillingScreen()),
          ),
          GoRoute(
            path: '/billing/:id',
            builder: (context, state) => _gated(
              'invoice-detail',
              const DetailSkeleton(),
              InvoiceDetailScreen(saleId: state.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: '/collections',
            builder: (context, state) =>
                _gated('collections', const ListSectionSkeleton(showSearch: false), const CollectionsScreen()),
          ),
          GoRoute(
            path: '/appointments',
            builder: (context, state) =>
                _gated('appointments', const ListSectionSkeleton(showSearch: false), const AppointmentsScreen()),
          ),
          GoRoute(
            path: '/customers',
            builder: (context, state) => _gated('customers', const ListSectionSkeleton(), const CustomersScreen()),
          ),
          GoRoute(
            path: '/follow-ups',
            builder: (context, state) =>
                _gated('follow-ups', const ListSectionSkeleton(showSearch: false), const FollowUpsScreen()),
          ),
          GoRoute(
            path: '/offers',
            builder: (context, state) =>
                _gated('offers', const ListSectionSkeleton(showSearch: false), const OffersScreen()),
          ),
          GoRoute(
            path: '/customers/:id',
            builder: (context, state) => _gated(
              'customer-detail',
              const DetailSkeleton(),
              CustomerDetailScreen(customerId: state.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: '/lab',
            builder: (context, state) => _gated('lab', const LabSkeleton(), const LabScreen()),
          ),
          GoRoute(
            path: '/repairs',
            builder: (context, state) =>
                _gated('repairs', const ListSectionSkeleton(showSearch: false), const RepairsScreen()),
          ),
          GoRoute(
            path: '/inventory',
            builder: (context, state) => _gated('inventory', const ListSectionSkeleton(), const InventoryScreen()),
          ),
          GoRoute(
            path: '/labels',
            builder: (context, state) =>
                _gated('labels', const ListSectionSkeleton(showSearch: false), const LabelsScreen()),
          ),
          GoRoute(
            path: '/lens-grid',
            builder: (context, state) =>
                _gated('lens-grid', const ListSectionSkeleton(showSearch: false), const LensGridScreen()),
          ),
          GoRoute(
            path: '/marketing',
            builder: (context, state) =>
                _gated('marketing', const DashboardSkeleton(), const MarketingScreen()),
          ),
          GoRoute(
            path: '/purchasing',
            builder: (context, state) =>
                _gated('purchasing', const ListSectionSkeleton(showSearch: false), const PurchasingScreen()),
          ),
          GoRoute(
            path: '/cash',
            builder: (context, state) => _gated('cash', const DashboardSkeleton(), const CashScreen()),
          ),
          GoRoute(
            path: '/reports',
            builder: (context, state) => _gated('reports', const DashboardSkeleton(), const ReportsScreen()),
          ),
          GoRoute(
            path: '/face-size',
            builder: (context, state) => _gated(
              'face-size',
              const FormSkeleton(),
              FaceSizeScreen(customerId: state.uri.queryParameters['customerId']),
            ),
          ),
          GoRoute(
            path: '/tools',
            builder: (context, state) => _gated('tools', const FormSkeleton(), const ToolsScreen()),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => _gated('settings', const FormSkeleton(), const SettingsScreen()),
          ),
        ],
      ),
    ],
  );
});
