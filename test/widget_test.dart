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
    expect(store.labs, isEmpty);
    expect(store.labOrders, isEmpty);
    expect(store.supplyPurchases, isEmpty);
    expect(store.externalExpenses, isEmpty);
  });

  test('Staff auth enforces admin password and strictly restricts nurse salaries to Dr. Ahmed Abdelhafiz (d1)', () {
    final store = ClinicStore()..initialized = true;

    expect(store.loginAsStaff('d1', 'wrong'), isFalse);
    expect(store.loginAsStaff('d1', 'admin'), isTrue);
    expect(store.isOwnerDoctor, isTrue);
    expect(store.canViewSalaries, isTrue);
    expect(store.canManagePasswords, isTrue);

    // Owner doctor adds a confidential nurse salary record
    store.addNurseSalary(
      nurseName: 'سارة علي',
      monthLabel: '2027-01',
      baseSalary: 3000,
      bonus: 500,
      deduction: 100,
      paidAmount: 1500,
    );
    expect(store.nurseSalaries.length, 1);
    expect(store.nurseSalaries.first.netSalary, 3400);
    expect(store.nurseSalaries.first.remaining, 1900);
    expect(store.totalNurseSalariesPaid, 1500);
    store.logout();

    // Second doctor (d2) MUST NOT see or control salaries or owner backup salaries
    expect(store.loginAsStaff('d2', 'admin'), isTrue);
    expect(store.isDoctor, isTrue);
    expect(store.isOwnerDoctor, isFalse);
    expect(store.canViewSalaries, isFalse);
    expect(store.canManagePasswords, isFalse);
    expect(store.nurseSalaries, isEmpty);
    expect(store.totalNurseSalariesPaid, 0);
    expect(store.exportBackupJson().contains('nurseSalaries'), isFalse);
    store.addNurseSalary(nurseName: 'اختبار', monthLabel: '2027-01', baseSalary: 1000);
    store.logout();

    // Back to d1 -> original salary untouched, unauthorized addition blocked
    expect(store.loginAsStaff('d1', 'admin'), isTrue);
    expect(store.nurseSalaries.length, 1);
    expect(store.exportBackupJson().contains('nurseSalaries'), isTrue);
    store.logout();

    // Nurse MUST NOT see finance or salaries
    expect(store.loginAsStaff('nurse', 'admin'), isTrue);
    expect(store.isNurse, isTrue);
    expect(store.canViewFinance, isFalse);
    expect(store.canViewSalaries, isFalse);
    expect(store.nurseSalaries, isEmpty);
  });

  test('Patient balances, partial payments, dental labs, supplies, external expenses, and backup round-trip work', () async {
    final store = ClinicStore()..initialized = true;
    expect(store.loginAsStaff('d1', 'admin'), isTrue);

    // Patient invoice + balance deduction + payment history
    store.addPatient(name: 'أحمد محمود', phone: '01012345678', age: 32, bloodType: 'A+');
    final pid = store.patients.first.id;
    store.addInvoice(patientId: pid, itemName: 'زراعة وتاج', total: 5000, paid: 2000, method: 'كاش');
    expect(store.patientTotalDue(pid), 3000);
    expect(store.debtorPatients.length, 1);

    final applied = store.deductFromPatientBalance(patientId: pid, amount: 1200, method: 'إنستاباي', note: 'دفعة ثانية');
    expect(applied, 1200);
    expect(store.patientTotalPaid(pid), 3200);
    expect(store.patientTotalDue(pid), 1800);
    expect(store.invoices.first.payments.length, 2);

    // Dental lab + lab order + partial payment
    store.addLab(name: 'معمل النور', phone: '01100000000', specialty: 'زيركون');
    final labId = store.labs.first.id;
    store.addLabOrder(labId: labId, patientId: pid, workType: 'تاج زيركون 16', totalCost: 1500, paidAmount: 500, dueDate: '2027-01-05');
    expect(store.labTotalDue(labId), 1000);
    store.payLabOrder(store.labOrders.first.id, 400, 'كاش');
    expect(store.labTotalDue(labId), 600);
    store.updateLabOrderStatus(store.labOrders.first.id, LabOrderStatus.received);
    expect(store.labOrders.first.status, LabOrderStatus.received);

    // Supply purchase + auto-add to inventory
    store.addSupplyPurchase(itemName: 'أمبولات بنج', supplier: 'شركة الشفاء', qty: 5, unit: 'علبة', totalCost: 800, paidAmount: 600, addToInventory: true);
    expect(store.inventory.length, 1);
    expect(store.inventory.first.qty, 5);
    expect(store.totalSupplyPurchasesDue, 200);

    // External expense (coffee & soap)
    store.addExternalExpense(title: 'قهوة وصابون ومناديل', category: 'بوفيه وقهوة', amount: 180);
    expect(store.totalExternalExpenses, 180);

    // Nurse salary (owner d1)
    store.addNurseSalary(nurseName: 'منى', monthLabel: '2027-01', baseSalary: 2000, paidAmount: 1000);

    // Net profit = 3200 - (900 labs paid + 600 supplies paid + 180 external + 1000 salary) = 520
    expect(store.netCashProfit, 520);

    // Backup snapshot -> clear -> restore
    final snap = await store.createBackupSnapshot('نسخة شاملة');
    await store.clearAllRecords();
    expect(store.patients, isEmpty);
    expect(store.labs, isEmpty);
    expect(store.supplyPurchases, isEmpty);
    expect(store.externalExpenses, isEmpty);
    expect(store.nurseSalaries, isEmpty);

    expect(store.restoreFromSnapshot(snap.id), isTrue);
    expect(store.patients.length, 1);
    expect(store.patientTotalDue(pid), 1800);
    expect(store.labs.length, 1);
    expect(store.labTotalDue(labId), 600);
    expect(store.supplyPurchases.length, 1);
    expect(store.externalExpenses.length, 1);
    expect(store.nurseSalaries.length, 1);
  });

  testWidgets('Owner doctor sees Salaries tab inside Finance, second doctor does NOT', (tester) async {
    final store = ClinicStore()..initialized = true;
    expect(store.loginAsStaff('d2', 'admin'), isTrue);
    store.setTab(2); // FinanceHubTab

    await tester.pumpWidget(AbdelhafizDentalApp(initialStore: store));
    await tester.pumpAndSettle();

    expect(find.text('المعامل'), findsOneWidget);
    expect(find.text('المستلزمات'), findsOneWidget);
    expect(find.text('مصاريف'), findsOneWidget);
    expect(find.text('المرتبات'), findsNothing);

    // Switch to owner doctor (d1)
    store.logout();
    expect(store.loginAsStaff('d1', 'admin'), isTrue);
    store.setTab(2);
    await tester.pumpAndSettle();

    expect(find.text('المرتبات'), findsOneWidget);
  });

  testWidgets('Patient login isolates user from staff screens and finance', (tester) async {
    final store = ClinicStore()..initialized = true;
    store.loginAsPatient(name: 'زائر', phone: '01200000000');

    await tester.pumpWidget(AbdelhafizDentalApp(initialStore: store));
    await tester.pumpAndSettle();

    expect(find.text('المالية'), findsNothing);
    expect(find.text('المخزون'), findsNothing);
    expect(find.text('المرتبات'), findsNothing);
    expect(find.text('د. أحمد عبد الحفيظ'), findsOneWidget);
    expect(find.text('د. أحمد السيد'), findsOneWidget);
  });

  testWidgets('Nurse session hides Finance tab and salaries', (tester) async {
    final store = ClinicStore()..initialized = true;
    expect(store.loginAsStaff('nurse', 'admin'), isTrue);

    await tester.pumpWidget(AbdelhafizDentalApp(initialStore: store));
    await tester.pumpAndSettle();

    expect(find.text('المالية'), findsNothing);
    expect(find.text('المرتبات'), findsNothing);
    expect(find.text('المخزون'), findsOneWidget);
    expect(find.text('المرضى'), findsOneWidget);
  });
}
