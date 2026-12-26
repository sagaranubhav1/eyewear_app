import 'package:eyewear_app/core/feedback/app_toast.dart';
import 'package:eyewear_app/core/theme/app_theme.dart';
import 'package:eyewear_app/core/theme/app_typography.dart';
import 'package:eyewear_app/presentation/widgets/app_sheet.dart';
import 'package:eyewear_app/presentation/widgets/shimmer.dart';
import 'package:eyewear_app/presentation/widgets/skeletons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('typography singleton exposes a shared type scale', () {
    expect(identical(AppTypography.instance, AppTypography.instance), isTrue);
    expect(AppTypography.size2xl, 22);
    expect(AppTypography.sizeXs, 12);
    expect(AppTypography.sizeMd, 15);
    expect(AppTypography.sansFamily, 'Plus Jakarta Sans');
    expect(AppTypography.displayFamily, 'Fraunces');
  });

  testWidgets('section skeletons render a shimmer layout', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: DashboardSkeleton()),
      ),
    );
    expect(find.byType(Shimmer), findsOneWidget);
    expect(find.byType(SkeletonBone), findsWidgets);
  });

  testWidgets('toast overlay shows a success message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: AppToast.navigatorKey,
        theme: AppTheme.light(),
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    );
    AppToast.success('Ticket saved', title: 'Sale complete');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Sale complete'), findsOneWidget);
    expect(find.text('Ticket saved'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('option sheet filters a long list', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                showAppOptionSheet<String>(
                  context: context,
                  title: 'Customer',
                  options: const [
                    SheetOption(value: 'a', label: 'Ananya Rao', subtitle: '9892012345'),
                    SheetOption(value: 'b', label: 'Vikram Sethi', subtitle: '9811122233'),
                    SheetOption(value: 'c', label: 'Meher Kapoor', subtitle: '9930044556'),
                    SheetOption(value: 'd', label: 'Kabir Shah', subtitle: '9000000001'),
                    SheetOption(value: 'e', label: 'Nisha Verma', subtitle: '9000000002'),
                    SheetOption(value: 'f', label: 'Rohan Kapoor', subtitle: '9000000003'),
                    SheetOption(value: 'g', label: 'Asha Mehta', subtitle: '9000000004'),
                  ],
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Ananya Rao'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Vikram');
    await tester.pumpAndSettle();
    expect(find.text('Vikram Sethi'), findsOneWidget);
    expect(find.text('Ananya Rao'), findsNothing);
  });
}
