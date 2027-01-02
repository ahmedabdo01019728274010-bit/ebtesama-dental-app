import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/clinic_models.dart';

String formatIsoDate([int offsetDays = 0]) {
  final d = DateTime.now().add(Duration(days: offsetDays));
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

String formatNowStamp() {
  final now = DateTime.now();
  final h = now.hour.toString().padLeft(2, '0');
  final m = now.minute.toString().padLeft(2, '0');
  return '${formatIsoDate()} $h:$m';
}

String formatMoney(int value) {
  final negative = value < 0;
  final s = value.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final posFromEnd = s.length - i;
    buf.write(s[i]);
    if (posFromEnd > 1 && posFromEnd % 3 == 1) {
      buf.write(',');
    }
  }
  return '${negative ? '-' : ''}${buf.toString()} ج.م';
}

const List<int> kUpperTeeth = [18, 17, 16, 15, 14, 13, 12, 11, 21, 22, 23, 24, 25, 26, 27, 28];
const List<int> kLowerTeeth = [48, 47, 46, 45, 44, 43, 42, 41, 31, 32, 33, 34, 35, 36, 37, 38];
const List<String> kTimeSlots = [
  '10:00 ص',
  '10:30 ص',
  '11:30 ص',
  '12:30 م',
  '2:00 م',
  '3:00 م',
  '4:30 م',
  '6:00 م',
  '7:30 م',
  '8:30 م',
];

const List<String> kExpenseCategories = [
  'بوفيه وقهوة',
  'نظافة وصابون',
  'فواتير ومرافق',
  'إيجار',
  'صيانة',
  'نقل ومشوار',
  'أخرى',
];

const List<String> kPaymentMethods = ['كاش', 'إنستاباي', 'فودافون كاش', 'فيزا'];

const String _kStorageKey = 'abdelhafiz_dental_clinic_data_v1';
const String _kBackupsKey = 'abdelhafiz_dental_clinic_backups_v1';

class ClinicStore extends ChangeNotifier {
  ClinicStore() {
    _initDefaults();
  }

  static const String defaultClinicName = 'عيادة الدكتور احمد عبدالحفيظ';
  static const String defaultClinicAddress = 'ديرب نجم خلف مسجد النصر عمارات الحاج عرفه الدور الثاني';
  static const String defaultStaffPassword = 'admin';
  static const String ownerDoctorId = 'd1';

  bool initialized = false;
  bool darkMode = false;

  // Clinic Info
  String clinicName = defaultClinicName;
  String clinicAddress = defaultClinicAddress;
  String clinicPhone = '';
  String clinicHours = 'يومياً من 10 ص إلى 10 م';

  // Active Session (logged out by default -> opens LoginScreen)
  UserRole? activeRole;
  String? activeStaffId;
  String? currentPatientId;

  // UI state
  int tabIndex = 0;
  String? selectedDoctorPatientId;
  String apptFilter = 'upcoming';
  String patientSearch = '';

  // Data (clean / empty by default — zero mock data!)
  late List<StaffAccount> staff;
  late List<DentalService> services;
  late List<Patient> patients;
  late List<Appointment> appointments;
  late List<Invoice> invoices;
  late List<InventoryItem> inventory;
  late List<DentalLab> labs;
  late List<LabOrder> labOrders;
  late List<SupplyPurchase> supplyPurchases;
  late List<ExternalExpense> externalExpenses;
  late List<NurseSalaryRecord> _nurseSalaries;
  late List<ClinicNotification> notifications;
  late List<ChatMessage> messages;
  List<BackupSnapshot> backups = [];

  void _initDefaults() {
    staff = [
      StaffAccount(
        id: ownerDoctorId,
        name: 'د. أحمد عبد الحفيظ',
        title: 'طبيب وجراح الفم والأسنان (المدير)',
        role: UserRole.doctor,
        password: defaultStaffPassword,
        initials: 'أع',
      ),
      StaffAccount(
        id: 'd2',
        name: 'د. أحمد السيد',
        title: 'طبيب الفم والأسنان',
        role: UserRole.doctor,
        password: defaultStaffPassword,
        initials: 'أس',
      ),
      StaffAccount(
        id: 'nurse',
        name: 'الممرض / الممرضة',
        title: 'التمريض والاستقبال',
        role: UserRole.nurse,
        password: defaultStaffPassword,
        initials: 'تم',
      ),
    ];
    services = [];
    patients = [];
    appointments = [];
    invoices = [];
    inventory = [];
    labs = [];
    labOrders = [];
    supplyPurchases = [];
    externalExpenses = [];
    _nurseSalaries = [];
    notifications = [];
    messages = [];
  }

  Future<void> loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStorageKey);
      if (raw != null && raw.isNotEmpty) {
        _applyDataMap(
          jsonDecode(raw) as Map<String, dynamic>,
          keepStaffIfMissing: true,
          includeSalaries: true,
        );
      }
      final rawBackups = prefs.getString(_kBackupsKey);
      if (rawBackups != null && rawBackups.isNotEmpty) {
        final decoded = jsonDecode(rawBackups) as List<dynamic>;
        backups = decoded
            .whereType<Map<String, dynamic>>()
            .map(BackupSnapshot.fromJson)
            .toList();
      }
    } catch (_) {}
    initialized = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kStorageKey, jsonEncode(_toDataMap(includeSalaries: true)));
    } catch (_) {}
  }

  Future<void> _persistBackups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kBackupsKey,
        jsonEncode(backups.map((b) => b.toJson()).toList()),
      );
    } catch (_) {}
  }

  Map<String, dynamic> _toDataMap({required bool includeSalaries}) => {
        'clinicName': clinicName,
        'clinicAddress': clinicAddress,
        'clinicPhone': clinicPhone,
        'clinicHours': clinicHours,
        'darkMode': darkMode,
        'staff': staff.map((e) => e.toJson()).toList(),
        'services': services.map((e) => e.toJson()).toList(),
        'patients': patients.map((e) => e.toJson()).toList(),
        'appointments': appointments.map((e) => e.toJson()).toList(),
        'invoices': invoices.map((e) => e.toJson()).toList(),
        'inventory': inventory.map((e) => e.toJson()).toList(),
        'labs': labs.map((e) => e.toJson()).toList(),
        'labOrders': labOrders.map((e) => e.toJson()).toList(),
        'supplyPurchases': supplyPurchases.map((e) => e.toJson()).toList(),
        'externalExpenses': externalExpenses.map((e) => e.toJson()).toList(),
        if (includeSalaries) 'nurseSalaries': _nurseSalaries.map((e) => e.toJson()).toList(),
        'notifications': notifications.map((e) => e.toJson()).toList(),
        'messages': messages.map((e) => e.toJson()).toList(),
      };

  void _applyDataMap(
    Map<String, dynamic> j, {
    bool keepStaffIfMissing = false,
    required bool includeSalaries,
  }) {
    clinicName = (j['clinicName'] as String?) ?? defaultClinicName;
    clinicAddress = (j['clinicAddress'] as String?) ?? defaultClinicAddress;
    clinicPhone = (j['clinicPhone'] as String?) ?? '';
    clinicHours = (j['clinicHours'] as String?) ?? 'يومياً من 10 ص إلى 10 م';
    darkMode = (j['darkMode'] as bool?) ?? false;

    final rawStaff = j['staff'];
    if (rawStaff is List && rawStaff.isNotEmpty) {
      staff = rawStaff.whereType<Map<String, dynamic>>().map(StaffAccount.fromJson).toList();
    } else if (!keepStaffIfMissing) {
      _initDefaults();
    }

    services = ((j['services'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(DentalService.fromJson)
        .toList();
    patients = ((j['patients'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Patient.fromJson)
        .toList();
    appointments = ((j['appointments'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Appointment.fromJson)
        .toList();
    invoices = ((j['invoices'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Invoice.fromJson)
        .toList();
    inventory = ((j['inventory'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(InventoryItem.fromJson)
        .toList();
    labs = ((j['labs'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(DentalLab.fromJson)
        .toList();
    labOrders = ((j['labOrders'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(LabOrder.fromJson)
        .toList();
    supplyPurchases = ((j['supplyPurchases'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SupplyPurchase.fromJson)
        .toList();
    externalExpenses = ((j['externalExpenses'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ExternalExpense.fromJson)
        .toList();

    if (includeSalaries && j.containsKey('nurseSalaries')) {
      _nurseSalaries = ((j['nurseSalaries'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(NurseSalaryRecord.fromJson)
          .toList();
    }

    notifications = ((j['notifications'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ClinicNotification.fromJson)
        .toList();
    messages = ((j['messages'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ChatMessage.fromJson)
        .toList();

    if (selectedDoctorPatientId != null && !patients.any((p) => p.id == selectedDoctorPatientId)) {
      selectedDoctorPatientId = patients.isNotEmpty ? patients.first.id : null;
    } else if (selectedDoctorPatientId == null && patients.isNotEmpty) {
      selectedDoctorPatientId = patients.first.id;
    }
  }

  // ==================== AUTH & STRICT RBAC ====================

  bool get isLoggedIn => activeRole != null;
  bool get isPatient => activeRole == UserRole.patient;
  bool get isDoctor => activeRole == UserRole.doctor;
  bool get isNurse => activeRole == UserRole.nurse;
  bool get isStaff => isDoctor || isNurse;

  /// ONLY Dr. Ahmed Abdelhafiz (d1) has access to nurse salaries & owner controls.
  bool get isOwnerDoctor => isDoctor && activeStaffId == ownerDoctorId;

  bool get canEditMedical => isDoctor;
  bool get canViewFinance => isDoctor;
  bool get canManageClinic => isDoctor;
  bool get canViewSalaries => isOwnerDoctor;
  bool get canManagePasswords => isOwnerDoctor;

  StaffAccount? get activeStaff {
    if (activeStaffId == null) return null;
    return staff.cast<StaffAccount?>().firstWhere(
          (s) => s?.id == activeStaffId,
          orElse: () => null,
        );
  }

  List<StaffAccount> get doctors => staff.where((s) => s.role == UserRole.doctor).toList();

  Patient? get currentPatient {
    if (currentPatientId == null) return null;
    return patients.cast<Patient?>().firstWhere(
          (p) => p?.id == currentPatientId,
          orElse: () => null,
        );
  }

  Patient? get selectedDoctorPatient {
    if (patients.isEmpty) return null;
    return patients.firstWhere(
      (p) => p.id == selectedDoctorPatientId,
      orElse: () => patients.first,
    );
  }

  Patient? findPatientById(String id) => patients.cast<Patient?>().firstWhere(
        (p) => p?.id == id,
        orElse: () => null,
      );

  DentalLab? findLabById(String id) => labs.cast<DentalLab?>().firstWhere(
        (l) => l?.id == id,
        orElse: () => null,
      );

  StaffAccount getDoctorById(String id) => doctors.firstWhere(
        (d) => d.id == id,
        orElse: () => doctors.first,
      );

  bool loginAsStaff(String staffId, String password) {
    final account = staff.cast<StaffAccount?>().firstWhere(
          (s) => s?.id == staffId,
          orElse: () => null,
        );
    if (account == null) return false;
    if (account.password != password.trim()) return false;
    activeRole = account.role;
    activeStaffId = account.id;
    currentPatientId = null;
    tabIndex = 0;
    if (selectedDoctorPatientId == null && patients.isNotEmpty) {
      selectedDoctorPatientId = patients.first.id;
    }
    notifyListeners();
    return true;
  }

  void loginAsPatient({required String name, required String phone}) {
    final cleanPhone = phone.trim();
    final cleanName = name.trim();
    final existing = patients.cast<Patient?>().firstWhere(
          (p) => p?.phone == cleanPhone,
          orElse: () => null,
        );
    if (existing != null) {
      if (cleanName.isNotEmpty && existing.name.isEmpty) {
        existing.name = cleanName;
      }
      currentPatientId = existing.id;
    } else {
      final id = 'p${DateTime.now().millisecondsSinceEpoch}';
      patients.add(
        Patient(
          id: id,
          name: cleanName,
          phone: cleanPhone,
          age: 0,
          bloodType: 'غير محدد',
          allergies: ['لا توجد'],
          conditions: ['لا توجد'],
          points: 0,
          lastVisit: '',
          teeth: {},
          prescriptions: [],
          xrays: [],
        ),
      );
      currentPatientId = id;
      selectedDoctorPatientId ??= id;
      _persist();
    }
    activeRole = UserRole.patient;
    activeStaffId = null;
    tabIndex = 0;
    notifyListeners();
  }

  void logout() {
    activeRole = null;
    activeStaffId = null;
    currentPatientId = null;
    tabIndex = 0;
    notifyListeners();
  }

  void updateStaffPassword(String staffId, String newPassword) {
    if (!canManagePasswords) return;
    final clean = newPassword.trim();
    if (clean.isEmpty) return;
    final acc = staff.firstWhere((s) => s.id == staffId);
    acc.password = clean;
    _persist();
    notifyListeners();
  }

  // ==================== UI HELPERS ====================

  int get unreadNotificationsCount {
    if (isPatient) return 0;
    return notifications.where((n) => !n.read).length;
  }

  void setTab(int idx) {
    tabIndex = idx;
    notifyListeners();
  }

  void toggleDarkMode() {
    darkMode = !darkMode;
    _persist();
    notifyListeners();
  }

  void setApptFilter(String filter) {
    apptFilter = filter;
    notifyListeners();
  }

  void setSelectedDoctorPatient(String id) {
    selectedDoctorPatientId = id;
    notifyListeners();
  }

  void setPatientSearch(String value) {
    patientSearch = value;
    notifyListeners();
  }

  void updateClinicInfo({String? phone, String? hours}) {
    if (!canManageClinic) return;
    if (phone != null) clinicPhone = phone.trim();
    if (hours != null && hours.trim().isNotEmpty) clinicHours = hours.trim();
    _persist();
    notifyListeners();
  }

  // ==================== APPOINTMENTS ====================

  void bookAppointment({
    required String patientId,
    required String doctorId,
    required String serviceName,
    required int price,
    required String date,
    required String time,
    String note = '',
  }) {
    final status = isStaff ? AppointmentStatus.confirmed : AppointmentStatus.pending;
    appointments.insert(
      0,
      Appointment(
        id: 'a${DateTime.now().millisecondsSinceEpoch}',
        patientId: patientId,
        doctorId: doctorId,
        serviceName: serviceName.trim().isEmpty ? 'كشف عام' : serviceName.trim(),
        price: price,
        date: date,
        time: time,
        status: status,
        note: note.trim(),
      ),
    );
    final p = findPatientById(patientId);
    final d = getDoctorById(doctorId);
    notifications.insert(
      0,
      ClinicNotification(
        id: 'n${DateTime.now().millisecondsSinceEpoch}',
        text: 'حجز جديد: ${p?.name ?? 'مريض'} مع ${d.name} ($serviceName) بتاريخ $date - $time',
        timeAgo: formatNowStamp(),
      ),
    );
    _persist();
    notifyListeners();
  }

  void rescheduleAppointment(String id, String date, String time) {
    final a = appointments.firstWhere((e) => e.id == id);
    a.date = date;
    a.time = time;
    _persist();
    notifyListeners();
  }

  void toggleAppointmentReminder(String id) {
    final a = appointments.firstWhere((e) => e.id == id);
    a.remind = !a.remind;
    _persist();
    notifyListeners();
  }

  void updateAppointmentStatus(String id, AppointmentStatus status) {
    final a = appointments.firstWhere((e) => e.id == id);
    a.status = status;
    if (status == AppointmentStatus.completed) {
      final p = findPatientById(a.patientId);
      if (p != null) {
        p.points += 10;
        p.lastVisit = formatIsoDate();
      }
    }
    _persist();
    notifyListeners();
  }

  // ==================== PATIENTS & MEDICAL ====================

  void updateTooth(String patientId, int toothNumber, ToothStatus status, String note) {
    if (!canEditMedical) return;
    final p = findPatientById(patientId);
    if (p == null) return;
    if (status == ToothStatus.healthy && note.trim().isEmpty) {
      p.teeth.remove(toothNumber);
    } else {
      p.teeth[toothNumber] = ToothRecord(
        status: status,
        note: note.trim(),
        date: formatIsoDate(),
      );
    }
    _persist();
    notifyListeners();
  }

  void addPatient({
    required String name,
    required String phone,
    required int age,
    required String bloodType,
    String allergy = '',
    String condition = '',
  }) {
    final id = 'p${DateTime.now().millisecondsSinceEpoch}';
    patients.add(
      Patient(
        id: id,
        name: name.trim(),
        phone: phone.trim(),
        age: age,
        bloodType: bloodType,
        allergies: [allergy.trim().isEmpty ? 'لا توجد' : allergy.trim()],
        conditions: [condition.trim().isEmpty ? 'لا توجد' : condition.trim()],
        points: 0,
        lastVisit: formatIsoDate(),
        teeth: {},
        prescriptions: [],
        xrays: [],
      ),
    );
    selectedDoctorPatientId = id;
    _persist();
    notifyListeners();
  }

  void addPrescription({
    required String patientId,
    required String medication,
    required String dose,
    required String duration,
    String note = '',
  }) {
    if (!canEditMedical) return;
    final p = findPatientById(patientId);
    if (p == null) return;
    final docName = activeStaff?.name ?? doctors.first.name;
    p.prescriptions.insert(
      0,
      Prescription(
        id: 'rx${DateTime.now().millisecondsSinceEpoch}',
        medication: medication.trim(),
        dose: dose.trim(),
        duration: duration.trim(),
        note: note.trim(),
        date: formatIsoDate(),
        doctorName: docName,
      ),
    );
    _persist();
    notifyListeners();
  }

  // ==================== PATIENT INVOICES & BALANCES ====================

  List<Invoice> invoicesForPatient(String patientId) =>
      invoices.where((i) => i.patientId == patientId).toList();

  int patientTotalBilled(String patientId) =>
      invoicesForPatient(patientId).fold<int>(0, (s, i) => s + i.total);

  int patientTotalPaid(String patientId) =>
      invoicesForPatient(patientId).fold<int>(0, (s, i) => s + i.paid);

  int patientTotalDue(String patientId) =>
      (patientTotalBilled(patientId) - patientTotalPaid(patientId)).clamp(0, 100000000);

  List<Patient> get debtorPatients =>
      patients.where((p) => patientTotalDue(p.id) > 0).toList()
        ..sort((a, b) => patientTotalDue(b.id).compareTo(patientTotalDue(a.id)));

  int get totalRevenueBilled => invoices.fold<int>(0, (s, i) => s + i.total);
  int get totalRevenuePaid => invoices.fold<int>(0, (s, i) => s + i.paid);
  int get totalPatientsDue => (totalRevenueBilled - totalRevenuePaid).clamp(0, 100000000);

  void addInvoice({
    required String patientId,
    required String itemName,
    required int total,
    required int paid,
    required String method,
    String note = '',
  }) {
    if (!canViewFinance) return;
    final safeTotal = total < 0 ? 0 : total;
    final safePaid = paid.clamp(0, safeTotal);
    final payments = <PaymentEntry>[];
    if (safePaid > 0) {
      payments.add(
        PaymentEntry(
          id: 'pay${DateTime.now().millisecondsSinceEpoch}',
          amount: safePaid,
          date: formatNowStamp(),
          method: method,
          receivedBy: activeStaff?.name ?? '',
          note: note.trim().isEmpty ? 'دفعة عند إنشاء الفاتورة' : note.trim(),
        ),
      );
    }
    invoices.add(
      Invoice(
        id: 'INV-${1001 + invoices.length}',
        patientId: patientId,
        date: formatIsoDate(),
        items: [InvoiceItem(name: itemName.trim().isEmpty ? 'كشف وعلاج' : itemName.trim(), price: safeTotal)],
        total: safeTotal,
        paid: safePaid,
        method: method,
        payments: payments,
      ),
    );
    _persist();
    notifyListeners();
  }

  void payInvoice(String invoiceId, int amount, String method, {String note = ''}) {
    if (!canViewFinance) return;
    final inv = invoices.firstWhere((i) => i.id == invoiceId);
    final add = amount.clamp(0, inv.remaining);
    if (add <= 0) return;
    inv.paid += add;
    inv.method = method;
    inv.payments.insert(
      0,
      PaymentEntry(
        id: 'pay${DateTime.now().millisecondsSinceEpoch}',
        amount: add,
        date: formatNowStamp(),
        method: method,
        receivedBy: activeStaff?.name ?? '',
        note: note.trim().isEmpty ? 'سداد دفعة' : note.trim(),
      ),
    );
    _persist();
    notifyListeners();
  }

  /// Applies a single payment amount across a patient's unpaid invoices (oldest first).
  int deductFromPatientBalance({
    required String patientId,
    required int amount,
    required String method,
    String note = '',
  }) {
    if (!canViewFinance || amount <= 0) return 0;
    int left = amount;
    int applied = 0;
    final pending = invoicesForPatient(patientId).where((i) => !i.isPaid).toList();
    for (final inv in pending) {
      if (left <= 0) break;
      final take = left < inv.remaining ? left : inv.remaining;
      inv.paid += take;
      inv.method = method;
      inv.payments.insert(
        0,
        PaymentEntry(
          id: 'pay${DateTime.now().millisecondsSinceEpoch}_${inv.id}',
          amount: take,
          date: formatNowStamp(),
          method: method,
          receivedBy: activeStaff?.name ?? '',
          note: note.trim().isEmpty ? 'تنزيل دفعة من الحساب' : note.trim(),
        ),
      );
      left -= take;
      applied += take;
    }
    if (applied > 0) {
      _persist();
      notifyListeners();
    }
    return applied;
  }

  String buildPatientStatementText(String patientId) {
    final p = findPatientById(patientId);
    if (p == null) return '';
    final buf = StringBuffer()
      ..writeln(clinicName)
      ..writeln(clinicAddress)
      ..writeln('— كشف حساب المريض: ${p.name} —')
      ..writeln('التاريخ: ${formatIsoDate()}')
      ..writeln('إجمالي الفواتير: ${formatMoney(patientTotalBilled(patientId))}')
      ..writeln('إجمالي المدفوع: ${formatMoney(patientTotalPaid(patientId))}')
      ..writeln('المتبقي: ${formatMoney(patientTotalDue(patientId))}')
      ..writeln('')
      ..writeln('تفاصيل الفواتير:');
    for (final inv in invoicesForPatient(patientId)) {
      final itemNames = inv.items.map((e) => e.name).join('، ');
      buf.writeln('• #${inv.id} (${inv.date}) $itemNames — الإجمالي: ${formatMoney(inv.total)} | المدفوع: ${formatMoney(inv.paid)} | المتبقي: ${formatMoney(inv.remaining)}');
    }
    return buf.toString();
  }

  // ==================== DENTAL LABS & ORDERS ====================

  int labOrdersTotalCost(String labId) =>
      labOrders.where((o) => o.labId == labId).fold<int>(0, (s, o) => s + o.totalCost);

  int labOrdersTotalPaid(String labId) =>
      labOrders.where((o) => o.labId == labId).fold<int>(0, (s, o) => s + o.paidAmount);

  int labTotalDue(String labId) =>
      (labOrdersTotalCost(labId) - labOrdersTotalPaid(labId)).clamp(0, 100000000);

  int get totalLabsCost => labOrders.fold<int>(0, (s, o) => s + o.totalCost);
  int get totalLabsPaid => labOrders.fold<int>(0, (s, o) => s + o.paidAmount);
  int get totalLabsDue => (totalLabsCost - totalLabsPaid).clamp(0, 100000000);

  void addLab({
    required String name,
    required String phone,
    String address = '',
    String specialty = 'تركيبات ثابتة ومتحركة',
    String notes = '',
  }) {
    if (!canViewFinance) return;
    labs.add(
      DentalLab(
        id: 'lab${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        phone: phone.trim(),
        address: address.trim(),
        specialty: specialty.trim().isEmpty ? 'تركيبات' : specialty.trim(),
        notes: notes.trim(),
      ),
    );
    _persist();
    notifyListeners();
  }

  void addLabOrder({
    required String labId,
    String? patientId,
    required String workType,
    required int totalCost,
    required int paidAmount,
    String dueDate = '',
    String notes = '',
    String method = 'كاش',
  }) {
    if (!canViewFinance) return;
    final safeCost = totalCost < 0 ? 0 : totalCost;
    final safePaid = paidAmount.clamp(0, safeCost);
    final pays = <PaymentEntry>[];
    if (safePaid > 0) {
      pays.add(PaymentEntry(
        id: 'lp${DateTime.now().millisecondsSinceEpoch}',
        amount: safePaid,
        date: formatNowStamp(),
        method: method,
        receivedBy: activeStaff?.name ?? '',
        note: 'دفعة أولى للمعمل',
      ));
    }
    labOrders.insert(
      0,
      LabOrder(
        id: 'lo${DateTime.now().millisecondsSinceEpoch}',
        labId: labId,
        patientId: (patientId != null && patientId.isNotEmpty) ? patientId : null,
        workType: workType.trim(),
        totalCost: safeCost,
        paidAmount: safePaid,
        orderDate: formatIsoDate(),
        dueDate: dueDate.trim(),
        notes: notes.trim(),
        payments: pays,
      ),
    );
    _persist();
    notifyListeners();
  }

  void payLabOrder(String orderId, int amount, String method, {String note = ''}) {
    if (!canViewFinance) return;
    final ord = labOrders.firstWhere((o) => o.id == orderId);
    final add = amount.clamp(0, ord.remaining);
    if (add <= 0) return;
    ord.paidAmount += add;
    ord.payments.insert(
      0,
      PaymentEntry(
        id: 'lp${DateTime.now().millisecondsSinceEpoch}',
        amount: add,
        date: formatNowStamp(),
        method: method,
        receivedBy: activeStaff?.name ?? '',
        note: note.trim().isEmpty ? 'سداد للمعمل' : note.trim(),
      ),
    );
    _persist();
    notifyListeners();
  }

  void updateLabOrderStatus(String orderId, LabOrderStatus status) {
    if (!canViewFinance) return;
    final ord = labOrders.firstWhere((o) => o.id == orderId);
    ord.status = status;
    _persist();
    notifyListeners();
  }

  // ==================== SUPPLY PURCHASES & INVENTORY ====================

  int get totalSupplyPurchasesCost => supplyPurchases.fold<int>(0, (s, p) => s + p.totalCost);
  int get totalSupplyPurchasesPaid => supplyPurchases.fold<int>(0, (s, p) => s + p.paidAmount);
  int get totalSupplyPurchasesDue => (totalSupplyPurchasesCost - totalSupplyPurchasesPaid).clamp(0, 100000000);

  void addSupplyPurchase({
    required String itemName,
    String supplier = '',
    required int qty,
    String unit = 'علبة',
    required int totalCost,
    required int paidAmount,
    String method = 'كاش',
    String notes = '',
    bool addToInventory = true,
  }) {
    if (!canViewFinance) return;
    final safeCost = totalCost < 0 ? 0 : totalCost;
    final safePaid = paidAmount.clamp(0, safeCost);
    final cleanName = itemName.trim();
    final cleanUnit = unit.trim().isEmpty ? 'علبة' : unit.trim();
    supplyPurchases.insert(
      0,
      SupplyPurchase(
        id: 'sp${DateTime.now().millisecondsSinceEpoch}',
        itemName: cleanName,
        supplier: supplier.trim(),
        qty: qty < 1 ? 1 : qty,
        unit: cleanUnit,
        totalCost: safeCost,
        paidAmount: safePaid,
        date: formatIsoDate(),
        method: method,
        notes: notes.trim(),
      ),
    );
    if (addToInventory) {
      final existing = inventory.cast<InventoryItem?>().firstWhere(
            (i) => i?.name.trim().toLowerCase() == cleanName.toLowerCase(),
            orElse: () => null,
          );
      if (existing != null) {
        existing.qty += qty < 1 ? 1 : qty;
      } else {
        inventory.add(
          InventoryItem(
            id: 'i${DateTime.now().millisecondsSinceEpoch}',
            name: cleanName,
            unit: cleanUnit,
            qty: qty < 1 ? 1 : qty,
            minQty: 2,
          ),
        );
      }
    }
    _persist();
    notifyListeners();
  }

  void paySupplyPurchase(String purchaseId, int amount, String method) {
    if (!canViewFinance) return;
    final sp = supplyPurchases.firstWhere((p) => p.id == purchaseId);
    final add = amount.clamp(0, sp.remaining);
    if (add <= 0) return;
    sp.paidAmount += add;
    sp.method = method;
    _persist();
    notifyListeners();
  }

  void adjustStock(String id, int delta) {
    final item = inventory.firstWhere((i) => i.id == id);
    final next = item.qty + delta;
    item.qty = next < 0 ? 0 : next;
    if (item.isLow && delta < 0) {
      notifications.insert(
        0,
        ClinicNotification(
          id: 'n${DateTime.now().millisecondsSinceEpoch}',
          text: 'تنبيه مخزون: ${item.name} وصل إلى ${item.qty} ${item.unit}',
          timeAgo: formatNowStamp(),
        ),
      );
    }
    _persist();
    notifyListeners();
  }

  void addInventoryItem({
    required String name,
    required String unit,
    required int qty,
    required int minQty,
  }) {
    inventory.add(
      InventoryItem(
        id: 'i${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        unit: unit.trim().isEmpty ? 'علبة' : unit.trim(),
        qty: qty < 0 ? 0 : qty,
        minQty: minQty < 1 ? 1 : minQty,
      ),
    );
    _persist();
    notifyListeners();
  }

  // ==================== EXTERNAL EXPENSES ====================

  int get totalExternalExpenses => externalExpenses.fold<int>(0, (s, e) => s + e.amount);

  void addExternalExpense({
    required String title,
    required String category,
    required int amount,
    String method = 'كاش',
    String notes = '',
  }) {
    if (!canViewFinance) return;
    if (amount <= 0) return;
    externalExpenses.insert(
      0,
      ExternalExpense(
        id: 'ex${DateTime.now().millisecondsSinceEpoch}',
        title: title.trim(),
        category: category.trim().isEmpty ? 'أخرى' : category.trim(),
        amount: amount,
        date: formatIsoDate(),
        method: method,
        notes: notes.trim(),
      ),
    );
    _persist();
    notifyListeners();
  }

  void deleteExternalExpense(String id) {
    if (!canViewFinance) return;
    externalExpenses.removeWhere((e) => e.id == id);
    _persist();
    notifyListeners();
  }

  // ==================== NURSE SALARIES (STRICTLY d1 ONLY!) ====================

  /// Returns an empty list for everyone except Dr. Ahmed Abdelhafiz (d1).
  List<NurseSalaryRecord> get nurseSalaries {
    if (!canViewSalaries) return const [];
    return List.unmodifiable(_nurseSalaries);
  }

  int get totalNurseSalariesNet {
    if (!canViewSalaries) return 0;
    return _nurseSalaries.fold<int>(0, (s, r) => s + r.netSalary);
  }

  int get totalNurseSalariesPaid {
    if (!canViewSalaries) return 0;
    return _nurseSalaries.fold<int>(0, (s, r) => s + r.paidAmount);
  }

  int get totalNurseSalariesDue {
    if (!canViewSalaries) return 0;
    return _nurseSalaries.fold<int>(0, (s, r) => s + r.remaining);
  }

  void addNurseSalary({
    required String nurseName,
    required String monthLabel,
    required int baseSalary,
    int bonus = 0,
    int deduction = 0,
    int paidAmount = 0,
    String notes = '',
    String method = 'كاش',
  }) {
    if (!canViewSalaries) return;
    final net = (baseSalary + bonus - deduction).clamp(0, 10000000);
    final safePaid = paidAmount.clamp(0, net);
    final pays = <PaymentEntry>[];
    if (safePaid > 0) {
      pays.add(PaymentEntry(
        id: 'salp${DateTime.now().millisecondsSinceEpoch}',
        amount: safePaid,
        date: formatNowStamp(),
        method: method,
        receivedBy: activeStaff?.name ?? '',
        note: 'صرف راتب / سلفة',
      ));
    }
    _nurseSalaries.insert(
      0,
      NurseSalaryRecord(
        id: 'sal${DateTime.now().millisecondsSinceEpoch}',
        nurseName: nurseName.trim(),
        monthLabel: monthLabel.trim(),
        baseSalary: baseSalary < 0 ? 0 : baseSalary,
        bonus: bonus < 0 ? 0 : bonus,
        deduction: deduction < 0 ? 0 : deduction,
        paidAmount: safePaid,
        date: formatIsoDate(),
        notes: notes.trim(),
        payments: pays,
      ),
    );
    _persist();
    notifyListeners();
  }

  void payNurseSalary(String salaryId, int amount, String method, {String note = ''}) {
    if (!canViewSalaries) return;
    final rec = _nurseSalaries.firstWhere((r) => r.id == salaryId);
    final add = amount.clamp(0, rec.remaining);
    if (add <= 0) return;
    rec.paidAmount += add;
    rec.payments.insert(
      0,
      PaymentEntry(
        id: 'salp${DateTime.now().millisecondsSinceEpoch}',
        amount: add,
        date: formatNowStamp(),
        method: method,
        receivedBy: activeStaff?.name ?? '',
        note: note.trim().isEmpty ? 'صرف دفعة من الراتب' : note.trim(),
      ),
    );
    _persist();
    notifyListeners();
  }

  void deleteNurseSalary(String salaryId) {
    if (!canViewSalaries) return;
    _nurseSalaries.removeWhere((r) => r.id == salaryId);
    _persist();
    notifyListeners();
  }

  // ==================== PROFIT & WEEKLY REVENUE ====================

  int get totalExpensesPaid =>
      totalLabsPaid + totalSupplyPurchasesPaid + totalExternalExpenses + (canViewSalaries ? totalNurseSalariesPaid : 0);

  int get netCashProfit => totalRevenuePaid - totalExpensesPaid;

  List<WeeklyRevenuePoint> computeWeeklyRevenue() {
    const dayNames = ['اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'];
    final points = <WeeklyRevenuePoint>[];
    for (int offset = -6; offset <= 0; offset++) {
      final d = DateTime.now().add(Duration(days: offset));
      final iso = formatIsoDate(offset);
      int sum = 0;
      for (final inv in invoices) {
        if (inv.payments.isNotEmpty) {
          for (final pay in inv.payments) {
            if (pay.date.startsWith(iso)) sum += pay.amount;
          }
        } else if (inv.date == iso) {
          sum += inv.paid;
        }
      }
      points.add(WeeklyRevenuePoint(dayNames[d.weekday - 1], sum));
    }
    return points;
  }

  // ==================== CLINIC SERVICES & STAFF ====================

  void toggleDoctorAvailability(String id) {
    if (!canManageClinic) return;
    final d = staff.firstWhere((s) => s.id == id);
    d.available = !d.available;
    _persist();
    notifyListeners();
  }

  void addService({
    required String name,
    required int price,
    String duration = '30 د',
    String category = 'عام',
  }) {
    if (!canManageClinic) return;
    services.add(
      DentalService(
        id: 's${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        price: price < 0 ? 0 : price,
        duration: duration.trim().isEmpty ? '30 د' : duration.trim(),
        category: category.trim().isEmpty ? 'عام' : category.trim(),
      ),
    );
    _persist();
    notifyListeners();
  }

  void updateServicePrice(String id, int newPrice) {
    if (!canManageClinic) return;
    final s = services.firstWhere((e) => e.id == id);
    if (newPrice >= 0) {
      s.price = newPrice;
      _persist();
      notifyListeners();
    }
  }

  void deleteService(String id) {
    if (!canManageClinic) return;
    services.removeWhere((e) => e.id == id);
    _persist();
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (final n in notifications) {
      n.read = true;
    }
    _persist();
    notifyListeners();
  }

  // ==================== CHAT ====================

  List<ChatMessage> messagesForPatient(String patientId) =>
      messages.where((m) => m.patientId == patientId).toList();

  void sendMessage({required String patientId, required String text}) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final now = TimeOfDay.now();
    final period = now.hour >= 12 ? 'م' : 'ص';
    final h = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final m = now.minute.toString().padLeft(2, '0');
    final stamp = '$h:$m $period';
    final fromPatient = isPatient;
    final senderName = fromPatient
        ? (findPatientById(patientId)?.name ?? 'مريض')
        : (activeStaff?.name ?? 'العيادة');

    messages.add(
      ChatMessage(
        id: 'm${DateTime.now().millisecondsSinceEpoch}',
        patientId: patientId,
        fromPatient: fromPatient,
        senderName: senderName,
        text: clean,
        time: stamp,
      ),
    );
    if (fromPatient) {
      notifications.insert(
        0,
        ClinicNotification(
          id: 'n${DateTime.now().millisecondsSinceEpoch}',
          text: 'رسالة جديدة من $senderName: $clean',
          timeAgo: stamp,
        ),
      );
    }
    _persist();
    notifyListeners();
  }

  // ==================== BACKUP & RESTORE ====================

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'abdelhafiz_dental_clinic',
      'exportedAt': formatNowStamp(),
      // Salaries are only included when Dr. Ahmed Abdelhafiz (d1) exports!
      'data': _toDataMap(includeSalaries: canViewSalaries),
    });
  }

  Future<BackupSnapshot> createBackupSnapshot([String? label]) async {
    final jsonStr = const JsonEncoder.withIndent('  ').convert({
      'app': 'abdelhafiz_dental_clinic',
      'exportedAt': formatNowStamp(),
      'data': _toDataMap(includeSalaries: true),
    });
    final snap = BackupSnapshot(
      id: 'bk${DateTime.now().millisecondsSinceEpoch}',
      label: (label != null && label.trim().isNotEmpty)
          ? label.trim()
          : 'نسخة احتياطية ${formatNowStamp()}',
      createdAt: formatNowStamp(),
      patientsCount: patients.length,
      appointmentsCount: appointments.length,
      invoicesCount: invoices.length,
      payloadJson: jsonStr,
    );
    backups.insert(0, snap);
    if (backups.length > 10) {
      backups = backups.take(10).toList();
    }
    await _persistBackups();
    notifyListeners();
    return snap;
  }

  bool restoreFromSnapshot(String snapshotId) {
    final snap = backups.cast<BackupSnapshot?>().firstWhere(
          (b) => b?.id == snapshotId,
          orElse: () => null,
        );
    if (snap == null) return false;
    return importBackupJson(snap.payloadJson, forceIncludeSalaries: canViewSalaries);
  }

  Future<void> deleteSnapshot(String snapshotId) async {
    backups.removeWhere((b) => b.id == snapshotId);
    await _persistBackups();
    notifyListeners();
  }

  bool importBackupJson(String jsonText, {bool? forceIncludeSalaries}) {
    try {
      final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
      final dataMap = decoded.containsKey('data') && decoded['data'] is Map<String, dynamic>
          ? decoded['data'] as Map<String, dynamic>
          : decoded;
      _applyDataMap(
        dataMap,
        keepStaffIfMissing: true,
        includeSalaries: forceIncludeSalaries ?? canViewSalaries,
      );
      _persist();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> clearAllRecords() async {
    if (!isOwnerDoctor) return;
    if (patients.isNotEmpty ||
        appointments.isNotEmpty ||
        invoices.isNotEmpty ||
        labs.isNotEmpty ||
        labOrders.isNotEmpty ||
        supplyPurchases.isNotEmpty ||
        externalExpenses.isNotEmpty ||
        _nurseSalaries.isNotEmpty) {
      await createBackupSnapshot('نسخة تلقائية قبل المسح');
    }
    patients = [];
    appointments = [];
    invoices = [];
    inventory = [];
    labs = [];
    labOrders = [];
    supplyPurchases = [];
    externalExpenses = [];
    _nurseSalaries = [];
    notifications = [];
    messages = [];
    selectedDoctorPatientId = null;
    await _persist();
    notifyListeners();
  }
}
