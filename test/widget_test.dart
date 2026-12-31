import 'package:flutter_test/flutter_test.dart';
import 'package:ebtesama_dental_app/main.dart';

void main() {
  testWidgets('Ebtesama dental app loads and toggles between patient and doctor views', (tester) async {
    await tester.pumpWidget(const EbtesamaDentalApp());
    await tester.pumpAndSettle();

    expect(find.text('عيادة ابتسامة'), findsOneWidget);
    expect(find.text('وضع الدكتور'), findsOneWidget);
    expect(find.text('موعدك القادم'), findsOneWidget);

    await tester.tap(find.text('وضع الدكتور'));
    await tester.pumpAndSettle();

    expect(find.text('لوحة الدكتور والإدارة'), findsOneWidget);
    expect(find.text('وضع المريض'), findsOneWidget);
  });
}
