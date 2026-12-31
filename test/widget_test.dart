import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ebtesama_dental_app/main.dart';
import 'package:ebtesama_dental_app/models/clinic_models.dart';
import 'package:ebtesama_dental_app/state/clinic_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App starts clean on LoginScreen with clinic branding and address', (tester) async {
    final store = ClinicStore()..initialized = true;
    await tester.pumpWidget(AbdelhafizDentalApp(initialStore: store));
    await tester.pumpAndSettle();

    expect(find.text('عيادة الدكتور احمد عبدالحفيظ'), findsOneWidget);
    expect(find.text('ديرب نجم خلف مسجد النصر عمارات الحاج عرفه الدور الثاني'), findsOneWidget);
    expect(store.patients, isEmpty);
    expect(store.appointments, isEmpty);
    expect(store.invoices, isEmpty);
  });

  test('Staff auth enforces password admin for both doctors and nurse', () {
    final store = ClinicStore()..initialized = true;

    expect(store.loginAsStaff('d1', 'wrong'), isFalse);
    expect(store.loginAsStaff('d1', 'admin'), isTrue);
    expect(store.isDoctor, isTrue);
    expect(store.activeStaff?.name, 'د. أحمد عبد الحفيظ');
    expect(store.canViewFinance, isTrue);
    store.logout();

    expect(store.loginAsStaff('d2', 'admin'), isTrue);
    expect(store.isDoctor, isTrue);
    expect(store.activeStaff?.name, 'د. أحمد السيد');
    store.logout();

    expect(store.loginAsStaff('nurse', 'admin'), isTrue);
    expect(store.isNurse, isTrue);
    expect(store.canViewFinance, isFalse);
    expect(store.canEditMedical, isFalse);
    expect(store.canManageClinic, isFalse);
  });

  test('Backup snapshot and JSON restore preserve all clinic records', () async {
    final store = ClinicStore()..initialized = true;
    expect(store.loginAsStaff('d1', 'admin'), isTrue);

    store.addPatient(name: 'مريض تجريبي', phone: '01000000000', age: 25, bloodType: 'O+');
    final pid = store.patients.first.id;
    store.addInvoice(patientId: pid, itemName: 'كشف', total: 200, paid: 100, method: 'كاش');
    store.updateTooth(pid, 16, ToothStatus.cavity, 'يحتاج حشو');

    final snap = await store.createBackupSnapshot('نسخة اختبار');
    expect(store.backups.length, 1);

    await store.clearAllRecords();
    expect(store.patients, isEmpty);
    expect(store.invoices, isEmpty);

    expect(store.restoreFromSnapshot(snap.id), isTrue);
    expect(store.patients.length, 1);
    expect(store.invoices.length, 1);
    expect(store.patients.first.teeth[16]?.status, ToothStatus.cavity);
  });

  testWidgets('Patient login isolates user from staff screens and finance', (tester) async {
    final store = ClinicStore()..initialized = true;
    store.loginAsPatient(name: 'زائر', phone: '01200000000');

    await tester.pumpWidget(AbdelhafizDentalApp(initialStore: store));
    await tester.pumpAndSettle();

    expect(find.text('وضع الدكتور'), findsNothing);
    expect(find.text('المالية'), findsNothing);
    expect(find.text('المخزون'), findsNothing);
    expect(find.text('د. أحمد عبد الحفيظ'), findsOneWidget);
    expect(find.text('د. أحمد السيد'), findsOneWidget);
  });

  testWidgets('Nurse session hides Finance tab', (tester) async {
    final store = ClinicStore()..initialized = true;
    expect(store.loginAsStaff('nurse', 'admin'), isTrue);

    await tester.pumpWidget(AbdelhafizDentalApp(initialStore: store));
    await tester.pumpAndSettle();

    expect(find.text('المالية'), findsNothing);
    expect(find.text('المخزون'), findsOneWidget);
    expect(find.text('المرضى'), findsOneWidget);
  });
}
