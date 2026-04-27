import 'package:flutter_test/flutter_test.dart';
import 'package:run_with_dog/main.dart';

void main() {
  testWidgets('App launches', (WidgetTester tester) async {
    await tester.pumpWidget(const RunWithDogApp());
    expect(find.byType(RunWithDogApp), findsOneWidget);
  });
}
