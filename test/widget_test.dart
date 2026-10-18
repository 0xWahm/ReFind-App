import 'package:flutter_test/flutter_test.dart';
import 'package:refind/main.dart';

void main() {
  testWidgets('app starts on the splash screen', (tester) async {
    await tester.pumpWidget(const ReFindApp());
    expect(find.text('ReFind'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
  });
}
