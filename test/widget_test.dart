import 'package:flutter_test/flutter_test.dart';
import 'package:marketing_ticketing_app/main.dart';

void main() {
  testWidgets('Menampilkan halaman login Cakrawala', (WidgetTester tester) async {
    await tester.pumpWidget(const CakrawalaApp());
    await tester.pumpAndSettle();

    expect(find.text('CAKRAWALA'), findsOneWidget);
    expect(find.text('Masuk dengan Email'), findsOneWidget);
    expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
  });
}
