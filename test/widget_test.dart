import 'package:flutter_test/flutter_test.dart';
import 'package:korko_app/main.dart';

void main() {
  testWidgets('KorkoApp builds without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const KorkoApp());
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(KorkoApp), findsOneWidget);
    expect(find.text('KORKO'), findsWidgets);
  });
}