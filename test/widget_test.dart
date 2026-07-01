import 'package:flutter_test/flutter_test.dart';

import 'package:kurye_app/main.dart';

void main() {
  testWidgets('KuryeApp smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const KuryeApp());

    // Verify that the home screen is displayed
    expect(find.text('KampüsKurye'), findsOneWidget);
    expect(find.text('Öğrenci Girişi'), findsOneWidget);
    expect(find.text('Güvenlik Girişi'), findsOneWidget);
  });

  testWidgets('Navigation to Security Screen works', (WidgetTester tester) async {
    await tester.pumpWidget(const KuryeApp());

    // Tap on Güvenlik Girişi button
    await tester.tap(find.text('Güvenlik Girişi'));
    await tester.pumpAndSettle();

    // Verify we're on the security screen
    expect(find.text('Güvenlik Paneli'), findsOneWidget);
  });
}
