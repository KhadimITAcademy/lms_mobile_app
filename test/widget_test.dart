import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/main.dart';

void main() {
  testWidgets('App starts on the splash screen', (tester) async {
    await tester.pumpWidget(const ItAcademyLmsApp());
    expect(find.text('IT ACADEMY LMS'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });
}
