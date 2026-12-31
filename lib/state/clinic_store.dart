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
  final s = value.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final posFromEnd = s.length - i;
    buf.write(s[i]);
    if (posFromEnd > 1 && posFromEnd % 3 == 1) {
      buf.write(',');
    }
  }
  return '${buf.toString()} ج.م';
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

const String _kStorageKey = 'abdelhafiz_dental_clinic_data_v1';
const String _kBackupsKey = 'abdelhafiz_dental_clinic_backups_v1';

class ClinicStore extends ChangeNotifier {
  ClinicStore() {
    _initDefaults();
  }

  static const String defaultClinicName = 'عيادة الدكتور احمد عبدالحفيظ';
  static const String defaultClinicAddress = 'ديرب نجم خلف مسجد النصر عمارات الحاج عرفه الدور الثاني';
  static const String defaultStaffPassword = 'admin';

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
  late List<ClinicNotification> notifications;
  late List<ChatMessage> messages;
  List<BackupSnapshot> backups = [];

  void _initDefaults() {
    staff = [
      StaffAccount(
        id: 'd1',
        name: 'د. أحمد عبد الحفيظ',
        title: 'طبيب وجراح الفم والأسنان',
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
    notifications = [];
    messages = [];
  }

  Future<void> loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStorageKey);
      if (raw != null && raw.isNotEmpty) {
        _applyDataMap(jsonDecode(raw) as Map<String, dynamic>, keepStaffIfMissing: true);
      }
      final rawBackups = prefs.getString(_kBackupsKey);
      if (rawBackups != null && rawBackups.isNotEmpty) {
        final decoded = jsonDecode(rawBackups) as List<dynamic>;
        backups = decoded
            .whereType<Map<String, dynamic>>()
            .map(BackupSnapshot.fromJson)
            .toList();
      }
    } catch (_) {
      // Fall back to clean defaults if storage is empty or corrupted.
    }
    initialized = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kStorageKey, jsonEncode(_toDataMap()));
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

  Map<String, dynamic> _toDataMap() => {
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
        'notifications': notifications.map((e) => e.toJson()).toList(),
        'messages': messages.map((e) => e.toJson()).toList(),
      };

  void _applyDataMap(Map<String, dynamic> j, {bool keepStaffIfMissing = false}) {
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

  // ==================== AUTH & RBAC ====================

  bool get isLoggedIn => activeRole != null;
  bool get isPatient => activeRole == UserRole.patient;
  bool get isDoctor => activeRole == UserRole.doctor;
  bool get isNurse => activeRole == UserRole.nurse;
  bool get isStaff => isDoctor || isNurse;

  bool get canEditMedical => isDoctor;
  bool get canViewFinance => isDoctor;
  bool get canManageClinic => isDoctor;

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
    if (!canManageClinic) return;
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

  // ==================== FINANCE & INVENTORY ====================

  void addInvoice({
    required String patientId,
    required String itemName,
    required int total,
    required int paid,
    required String method,
  }) {
    if (!canViewFinance) return;
    final safeTotal = total < 0 ? 0 : total;
    final safePaid = paid.clamp(0, safeTotal);
    invoices.add(
      Invoice(
        id: 'INV-${1001 + invoices.length}',
        patientId: patientId,
        date: formatIsoDate(),
        items: [InvoiceItem(name: itemName.trim().isEmpty ? 'كشف وعلاج' : itemName.trim(), price: safeTotal)],
        total: safeTotal,
        paid: safePaid,
        method: method,
      ),
    );
    _persist();
    notifyListeners();
  }

  void payInvoice(String invoiceId, int amount, String method) {
    if (!canViewFinance) return;
    final inv = invoices.firstWhere((i) => i.id == invoiceId);
    final add = amount.clamp(0, inv.remaining);
    inv.paid += add;
    inv.method = method;
    _persist();
    notifyListeners();
  }

  List<WeeklyRevenuePoint> computeWeeklyRevenue() {
    const dayNames = ['اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'];
    final points = <WeeklyRevenuePoint>[];
    for (int offset = -6; offset <= 0; offset++) {
      final d = DateTime.now().add(Duration(days: offset));
      final iso = formatIsoDate(offset);
      final sum = invoices
          .where((inv) => inv.date == iso)
          .fold<int>(0, (s, inv) => s + inv.paid);
      points.add(WeeklyRevenuePoint(dayNames[d.weekday - 1], sum));
    }
    return points;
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
      'data': _toDataMap(),
    });
  }

  Future<BackupSnapshot> createBackupSnapshot([String? label]) async {
    final jsonStr = exportBackupJson();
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
    return importBackupJson(snap.payloadJson);
  }

  Future<void> deleteSnapshot(String snapshotId) async {
    backups.removeWhere((b) => b.id == snapshotId);
    await _persistBackups();
    notifyListeners();
  }

  bool importBackupJson(String jsonText) {
    try {
      final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
      final dataMap = decoded.containsKey('data') && decoded['data'] is Map<String, dynamic>
          ? decoded['data'] as Map<String, dynamic>
          : decoded;
      _applyDataMap(dataMap, keepStaffIfMissing: true);
      _persist();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> clearAllRecords() async {
    if (!canManageClinic) return;
    // Save a safety snapshot automatically before clearing!
    if (patients.isNotEmpty || appointments.isNotEmpty || invoices.isNotEmpty) {
      await createBackupSnapshot('نسخة تلقائية قبل المسح');
    }
    patients = [];
    appointments = [];
    invoices = [];
    inventory = [];
    notifications = [];
    messages = [];
    selectedDoctorPatientId = null;
    await _persist();
    notifyListeners();
  }
}
