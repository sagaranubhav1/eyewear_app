import 'package:eyewear_app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('boots Lumen Optical', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LumenApp()));
    await tester.pump();
    expect(find.byType(LumenApp), findsOneWidget);
  });
}
