import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../models/clinic_models.dart';

String formatIsoDate([int offsetDays = 0]) {
  final d = DateTime.now().add(Duration(days: offsetDays));
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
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

class ClinicStore extends ChangeNotifier {
  ClinicStore() {
    seed();
  }

  final String clinicName = 'عيادة ابتسامة';

  UserRole role = UserRole.patient;
  bool darkMode = false;
  int tabIndex = 0;
  String currentPatientId = 'p1';
  String selectedDoctorPatientId = 'p1';
  String apptFilter = 'upcoming';
  String patientSearch = '';

  late List<Branch> branches;
  late List<Doctor> doctors;
  late List<DentalService> services;
  late List<Patient> patients;
  late List<Appointment> appointments;
  late List<Invoice> invoices;
  late List<InventoryItem> inventory;
  late List<ClinicNotification> notifications;
  late List<ChatMessage> messages;
  late List<LoyaltyOffer> offers;
  late List<WeeklyRevenuePoint> weeklyRevenue;

  void seed() {
    branches = [
      Branch(id: 'b1', name: 'فرع المعادي', address: 'شارع 9، بجوار محطة المعادي', hours: '10 ص – 10 م', phone: '01001234567'),
      Branch(id: 'b2', name: 'فرع التجمع الخامس', address: 'الحي الأول، مول سيلفر ستار', hours: '11 ص – 11 م', phone: '01009876543'),
      Branch(id: 'b3', name: 'فرع الشيخ زايد', address: 'ميدان جهينة، ميديكال بارك', hours: '10 ص – 9 م', phone: '01223344556'),
    ];
    doctors = [
      Doctor(id: 'd1', name: 'د. أحمد الشريف', specialty: 'جراحة وزراعة الأسنان', rating: 4.9, reviews: 214, experience: '12 سنة', branchId: 'b1', available: true, nextSlot: 'اليوم 4:30 م', initials: 'أش'),
      Doctor(id: 'd2', name: 'د. سارة منصور', specialty: 'تجميل وتبييض الأسنان', rating: 4.9, reviews: 186, experience: '9 سنوات', branchId: 'b2', available: true, nextSlot: 'اليوم 6:00 م', initials: 'سم'),
      Doctor(id: 'd3', name: 'د. كريم حسن', specialty: 'تقويم الأسنان', rating: 4.8, reviews: 142, experience: '10 سنوات', branchId: 'b1', available: true, nextSlot: 'غداً 11:30 ص', initials: 'كح'),
      Doctor(id: 'd4', name: 'د. نورهان علي', specialty: 'علاج العصب والأطفال', rating: 4.8, reviews: 163, experience: '8 سنوات', branchId: 'b3', available: false, nextSlot: 'بعد غد 2:00 م', initials: 'نع'),
    ];
    services = [
      DentalService(id: 's1', name: 'كشف واستشارة شاملة', duration: '30 د', price: 300, category: 'عام'),
      DentalService(id: 's2', name: 'تنظيف جير وتلميع', duration: '45 د', price: 750, category: 'وقائي'),
      DentalService(id: 's3', name: 'حشو تجميلي كومبوزيت', duration: '45 د', price: 1100, category: 'علاجي'),
      DentalService(id: 's4', name: 'علاج عصب بالروتاري', duration: '60 د', price: 2400, category: 'علاجي'),
      DentalService(id: 's5', name: 'تبييض بالليزر (جلسة)', duration: '60 د', price: 3200, category: 'تجميل'),
      DentalService(id: 's6', name: 'تاج زيركون ألماني', duration: '60 د', price: 4500, category: 'تركيبات'),
      DentalService(id: 's7', name: 'زراعة سن تيتانيوم', duration: '90 د', price: 12000, category: 'جراحة'),
      DentalService(id: 's8', name: 'متابعة تقويم شهري', duration: '30 د', price: 900, category: 'تقويم'),
    ];
    patients = [
      Patient(
        id: 'p1',
        name: 'مريم عبد الله',
        phone: '01015552233',
        age: 29,
        bloodType: 'O+',
        allergies: ['البنسلين'],
        conditions: ['لا توجد'],
        points: 420,
        lastVisit: formatIsoDate(-14),
        teeth: {
          16: ToothRecord(status: ToothStatus.filled, note: 'حشو تجميلي للسطح الطاحن', date: formatIsoDate(-90)),
          11: ToothRecord(status: ToothStatus.crown, note: 'تاج زيركون درجة A1', date: formatIsoDate(-180)),
          26: ToothRecord(status: ToothStatus.cavity, note: 'تسوس متوسط يحتاج حشو', date: formatIsoDate(-14)),
          36: ToothRecord(status: ToothStatus.rootCanal, note: 'تم حشو العصب، متبقي التركيبة', date: formatIsoDate(-20)),
          46: ToothRecord(status: ToothStatus.implant, note: 'غرسة تيتانيوم تلتئم بنجاح', date: formatIsoDate(-60)),
          48: ToothRecord(status: ToothStatus.missing, note: 'خلع ضرس عقل مدفون', date: formatIsoDate(-300)),
        },
        prescriptions: [
          Prescription(id: 'rx1', medication: 'أزيثرومايسين 500 مجم', dose: 'قرص واحد يومياً بعد الأكل', duration: '3 أيام', date: formatIsoDate(-14), doctorName: 'د. أحمد الشريف', note: 'بديل آمن لحساسية البنسلين'),
          Prescription(id: 'rx2', medication: 'إيبوبروفين 400 مجم', dose: 'قرص كل 8 ساعات عند اللزوم', duration: '5 أيام', date: formatIsoDate(-14), doctorName: 'د. أحمد الشريف', note: 'بعد الأكل'),
        ],
        xrays: [
          XrayReport(id: 'xr1', title: 'أشعة بانوراما كاملة', date: formatIsoDate(-30), doctorName: 'د. أحمد الشريف', note: 'ثبات ممتاز للغرسة في الضرس 46، وتسوس سطحي في 26.'),
          XrayReport(id: 'xr2', title: 'أشعة سينية ضرس 36', date: formatIsoDate(-20), doctorName: 'د. نورهان علي', note: 'قنوات الجذور ممتلئة تماماً بدون التهاب.'),
        ],
      ),
      Patient(
        id: 'p2',
        name: 'عمر فتحي',
        phone: '01124448899',
        age: 36,
        bloodType: 'A+',
        allergies: ['لا توجد'],
        conditions: ['ارتفاع ضغط بسيط'],
        points: 180,
        lastVisit: formatIsoDate(-7),
        teeth: {
          14: ToothRecord(status: ToothStatus.cavity, note: 'تسوس جانبي يحتاج حشو', date: formatIsoDate(-7)),
          24: ToothRecord(status: ToothStatus.filled, note: 'حشو قديم سليم', date: formatIsoDate(-200)),
          37: ToothRecord(status: ToothStatus.rootCanal, note: 'متابعة علاج عصب', date: formatIsoDate(-7)),
        },
        prescriptions: [
          Prescription(id: 'rx3', medication: 'مضمضة كلورهيكسيدين 0.12%', dose: 'مرتين يومياً لمدة دقيقة', duration: '7 أيام', date: formatIsoDate(-7), doctorName: 'د. سارة منصور'),
        ],
        xrays: [
          XrayReport(id: 'xr3', title: 'أشعة ذروية ضرس 37', date: formatIsoDate(-7), doctorName: 'د. نورهان علي', note: 'جاري استكمال تنظيف القنوات.'),
        ],
      ),
      Patient(
        id: 'p3',
        name: 'سلمى حسام',
        phone: '01277773311',
        age: 23,
        bloodType: 'B+',
        allergies: ['لا توجد'],
        conditions: ['لا توجد'],
        points: 650,
        lastVisit: formatIsoDate(-30),
        teeth: {
          12: ToothRecord(status: ToothStatus.crown, note: 'فينير تجميلي', date: formatIsoDate(-120)),
          22: ToothRecord(status: ToothStatus.crown, note: 'فينير تجميلي', date: formatIsoDate(-120)),
        },
        prescriptions: [],
        xrays: [],
      ),
    ];
    appointments = [
      Appointment(id: 'a1', patientId: 'p1', doctorId: 'd2', serviceId: 's3', branchId: 'b1', date: formatIsoDate(1), time: '4:30 م', status: AppointmentStatus.confirmed, note: 'حشو تجميلي للضرس العلوي 26'),
      Appointment(id: 'a2', patientId: 'p2', doctorId: 'd1', serviceId: 's4', branchId: 'b1', date: formatIsoDate(0), time: '2:00 م', status: AppointmentStatus.inChair, note: 'جلسة ثانية علاج عصب 37'),
      Appointment(id: 'a3', patientId: 'p3', doctorId: 'd3', serviceId: 's8', branchId: 'b1', date: formatIsoDate(0), time: '3:00 م', status: AppointmentStatus.arrived, note: 'شد وتغيير مطاطات التقويم'),
      Appointment(id: 'a4', patientId: 'p1', doctorId: 'd1', serviceId: 's2', branchId: 'b1', date: formatIsoDate(-14), time: '6:00 م', status: AppointmentStatus.completed, note: 'تنظيف جير دوري', remind: false),
      Appointment(id: 'a5', patientId: 'p2', doctorId: 'd2', serviceId: 's5', branchId: 'b2', date: formatIsoDate(0), time: '6:00 م', status: AppointmentStatus.confirmed, note: 'جلسة تبييض ليزر'),
      Appointment(id: 'a6', patientId: 'p3', doctorId: 'd2', serviceId: 's1', branchId: 'b2', date: formatIsoDate(2), time: '11:30 ص', status: AppointmentStatus.pending, note: 'استشارة ابتسامة هوليوود'),
    ];
    invoices = [
      Invoice(id: 'INV-1041', patientId: 'p1', date: formatIsoDate(-14), items: [InvoiceItem(name: 'تنظيف جير وتلميع', price: 750), InvoiceItem(name: 'أشعة بانوراما', price: 250)], total: 1000, paid: 1000, method: 'إنستاباي'),
      Invoice(id: 'INV-1042', patientId: 'p1', date: formatIsoDate(-20), items: [InvoiceItem(name: 'علاج عصب بالروتاري', price: 2400), InvoiceItem(name: 'تاج زيركون ألماني', price: 4500)], total: 6900, paid: 3900, method: 'فيزا'),
      Invoice(id: 'INV-1043', patientId: 'p2', date: formatIsoDate(-7), items: [InvoiceItem(name: 'كشف واستشارة شاملة', price: 300), InvoiceItem(name: 'علاج عصب بالروتاري', price: 2400)], total: 2700, paid: 1200, method: 'كاش'),
      Invoice(id: 'INV-1044', patientId: 'p3', date: formatIsoDate(0), items: [InvoiceItem(name: 'متابعة تقويم شهري', price: 900)], total: 900, paid: 900, method: 'فودافون كاش'),
    ];
    inventory = [
      InventoryItem(id: 'i1', name: 'أمبولات بنج أرتيكائين', unit: 'علبة', qty: 6, minQty: 5),
      InventoryItem(id: 'i2', name: 'سرنجات حشو كومبوزيت A2', unit: 'سرنجة', qty: 3, minQty: 6),
      InventoryItem(id: 'i3', name: 'قفازات فحص نيتريل (M)', unit: 'علبة', qty: 14, minQty: 5),
      InventoryItem(id: 'i4', name: 'أكياس تعقيم أوتوكلاف', unit: 'لفة', qty: 2, minQty: 4),
      InventoryItem(id: 'i5', name: 'مادة طبعة سيليكون', unit: 'طقم', qty: 8, minQty: 3),
    ];
    notifications = [
      ClinicNotification(id: 'n1', text: 'تذكير بموعدك غداً 4:30 م مع د. سارة منصور (فرع المعادي)', timeAgo: 'منذ ساعة'),
      ClinicNotification(id: 'n2', text: 'تم إضافة الروشتة الطبية والأشعة الجديدة لملفك الطبي', timeAgo: 'منذ 3 ساعات'),
      ClinicNotification(id: 'n3', text: 'تنبيه مخزون: سرنجات حشو كومبوزيت A2 أقل من الحد الأدنى', timeAgo: 'منذ 5 ساعات', read: true),
    ];
    messages = [
      ChatMessage(id: 'm1', fromPatient: false, text: 'أهلاً بحضرتك في عيادة ابتسامة 😊 إزاي نقدر نساعدك النهاردة؟', time: '10:02 ص'),
      ChatMessage(id: 'm2', fromPatient: true, text: 'مساء الخير، كنت عايزة أتأكد إن معاد بكرة الساعة 4:30 م مؤكد؟', time: '10:15 ص'),
      ChatMessage(id: 'm3', fromPatient: false, text: 'أيوه يا أستاذة مريم، الموعد مؤكد مع د. سارة منصور في فرع المعادي. مستنيينك!', time: '10:17 ص'),
    ];
    offers = [
      LoyaltyOffer(id: 'o1', title: 'خصم 20% على تنظيف الجير والتلميع', description: 'صالح في جميع الفروع لمدة 30 يوم', costPoints: 200, code: 'SMILE20'),
      LoyaltyOffer(id: 'o2', title: 'كشف واستشارة مجانية لعائلتك', description: 'احصل على كشف مجاني لفرد من الأسرة', costPoints: 350, code: 'FAMFREE'),
      LoyaltyOffer(id: 'o3', title: 'خصم 500 ج.م على تبييض الليزر', description: 'تبييض احترافي بأحدث جهاز ليزر', costPoints: 500, code: 'WHITE500'),
    ];
    weeklyRevenue = const [
      WeeklyRevenuePoint('سبت', 8400),
      WeeklyRevenuePoint('أحد', 6200),
      WeeklyRevenuePoint('اثنين', 9800),
      WeeklyRevenuePoint('ثلاثاء', 11500),
      WeeklyRevenuePoint('أربعاء', 7900),
      WeeklyRevenuePoint('خميس', 13200),
      WeeklyRevenuePoint('جمعة', 5400),
    ];
  }

  Patient get currentPatient => getPatient(currentPatientId);
  Patient get selectedDoctorPatient => getPatient(selectedDoctorPatientId);

  Patient getPatient(String id) => patients.firstWhere((p) => p.id == id, orElse: () => patients.first);
  Doctor getDoctor(String id) => doctors.firstWhere((d) => d.id == id, orElse: () => doctors.first);
  DentalService getService(String id) => services.firstWhere((s) => s.id == id, orElse: () => services.first);
  Branch getBranch(String id) => branches.firstWhere((b) => b.id == id, orElse: () => branches.first);

  int get unreadNotificationsCount => notifications.where((n) => !n.read).length;

  void switchRole(UserRole next) {
    role = next;
    tabIndex = 0;
    notifyListeners();
  }

  void toggleRole() {
    switchRole(role == UserRole.patient ? UserRole.doctor : UserRole.patient);
  }

  void setTab(int idx) {
    tabIndex = idx;
    notifyListeners();
  }

  void toggleDarkMode() {
    darkMode = !darkMode;
    notifyListeners();
  }

  void setApptFilter(String filter) {
    apptFilter = filter;
    notifyListeners();
  }

  void setCurrentPatient(String id) {
    currentPatientId = id;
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

  void bookAppointment({
    required String patientId,
    required String branchId,
    required String serviceId,
    required String doctorId,
    required String date,
    required String time,
    String note = '',
  }) {
    final status = role == UserRole.doctor ? AppointmentStatus.confirmed : AppointmentStatus.pending;
    appointments.insert(
      0,
      Appointment(
        id: 'a${DateTime.now().millisecondsSinceEpoch}',
        patientId: patientId,
        doctorId: doctorId,
        serviceId: serviceId,
        branchId: branchId,
        date: date,
        time: time,
        status: status,
        note: note,
      ),
    );
    final p = getPatient(patientId);
    final s = getService(serviceId);
    notifications.insert(
      0,
      ClinicNotification(
        id: 'n${DateTime.now().millisecondsSinceEpoch}',
        text: 'تم تسجيل حجز ${p.name} (${s.name}) بتاريخ $date الساعة $time',
        timeAgo: 'الآن',
      ),
    );
    notifyListeners();
  }

  void rescheduleAppointment(String id, String date, String time) {
    final a = appointments.firstWhere((e) => e.id == id);
    a.date = date;
    a.time = time;
    notifyListeners();
  }

  void toggleAppointmentReminder(String id) {
    final a = appointments.firstWhere((e) => e.id == id);
    a.remind = !a.remind;
    notifyListeners();
  }

  void updateAppointmentStatus(String id, AppointmentStatus status) {
    final a = appointments.firstWhere((e) => e.id == id);
    a.status = status;
    if (status == AppointmentStatus.completed) {
      final p = getPatient(a.patientId);
      p.points += 50;
      p.lastVisit = formatIsoDate();
    }
    notifyListeners();
  }

  void updateTooth(String patientId, int toothNumber, ToothStatus status, String note) {
    final p = getPatient(patientId);
    if (status == ToothStatus.healthy && note.trim().isEmpty) {
      p.teeth.remove(toothNumber);
    } else {
      p.teeth[toothNumber] = ToothRecord(
        status: status,
        note: note.trim(),
        date: formatIsoDate(),
      );
    }
    notifyListeners();
  }

  void addPatient({
    required String name,
    required String phone,
    required int age,
    required String bloodType,
    String allergy = '',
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
        conditions: ['لا توجد'],
        points: 100,
        lastVisit: formatIsoDate(),
        teeth: {},
        prescriptions: [],
        xrays: [],
      ),
    );
    selectedDoctorPatientId = id;
    notifyListeners();
  }

  void addPrescription({
    required String patientId,
    required String medication,
    required String dose,
    required String duration,
    String note = '',
  }) {
    final p = getPatient(patientId);
    p.prescriptions.insert(
      0,
      Prescription(
        id: 'rx${DateTime.now().millisecondsSinceEpoch}',
        medication: medication.trim(),
        dose: dose.trim(),
        duration: duration.trim(),
        note: note.trim(),
        date: formatIsoDate(),
        doctorName: doctors.first.name,
      ),
    );
    notifyListeners();
  }

  void addInvoice({
    required String patientId,
    required String serviceId,
    required int paid,
    required String method,
  }) {
    final s = getService(serviceId);
    final safePaid = paid.clamp(0, s.price);
    invoices.add(
      Invoice(
        id: 'INV-${1045 + invoices.length}',
        patientId: patientId,
        date: formatIsoDate(),
        items: [InvoiceItem(name: s.name, price: s.price)],
        total: s.price,
        paid: safePaid,
        method: method,
      ),
    );
    notifyListeners();
  }

  void payInvoice(String invoiceId, int amount, String method) {
    final inv = invoices.firstWhere((i) => i.id == invoiceId);
    final add = amount.clamp(0, inv.remaining);
    inv.paid += add;
    inv.method = method;
    notifyListeners();
  }

  void adjustStock(String id, int delta) {
    final item = inventory.firstWhere((i) => i.id == id);
    final next = item.qty + delta;
    item.qty = next < 0 ? 0 : next;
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
        unit: unit.trim(),
        qty: qty < 0 ? 0 : qty,
        minQty: minQty < 1 ? 1 : minQty,
      ),
    );
    notifyListeners();
  }

  void toggleDoctorAvailability(String id) {
    final d = getDoctor(id);
    d.available = !d.available;
    notifyListeners();
  }

  void updateServicePrice(String id, int newPrice) {
    final s = getService(id);
    if (newPrice >= 0) {
      s.price = newPrice;
      notifyListeners();
    }
  }

  void markAllNotificationsRead() {
    for (final n in notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  void sendMessage(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final now = TimeOfDay.now();
    final period = now.hour >= 12 ? 'م' : 'ص';
    final h = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final m = now.minute.toString().padLeft(2, '0');
    final stamp = '$h:$m $period';

    messages.add(ChatMessage(id: 'm${DateTime.now().millisecondsSinceEpoch}', fromPatient: true, text: clean, time: stamp));
    messages.add(ChatMessage(id: 'm${DateTime.now().millisecondsSinceEpoch + 1}', fromPatient: false, text: 'وصلتنا رسالتك يا فندم، فريق الاستقبال هيرد عليك حالاً أو تقدر تحجز مباشرة من التطبيق.', time: stamp));
    notifyListeners();
  }

  bool redeemOffer(String offerId) {
    final p = currentPatient;
    final offer = offers.firstWhere((o) => o.id == offerId);
    if (offer.redeemed || p.points < offer.costPoints) return false;
    p.points -= offer.costPoints;
    offer.redeemed = true;
    notifyListeners();
    return true;
  }

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'clinicName': clinicName,
      'exportedAt': formatIsoDate(),
      'patients': patients.map((e) => e.toJson()).toList(),
      'appointments': appointments.map((e) => e.toJson()).toList(),
      'invoices': invoices.map((e) => e.toJson()).toList(),
      'services': services.map((e) => e.toJson()).toList(),
      'doctors': doctors.map((e) => e.toJson()).toList(),
    });
  }
}
