import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

enum UserRole { patient, doctor, nurse }

enum ToothStatus {
  healthy('سليم', AppTheme.primaryTeal),
  cavity('تسوس', AppTheme.errorRed),
  filled('حشو تجميلي', AppTheme.infoBlue),
  rootCanal('علاج عصب', AppTheme.warningAmber),
  crown('تاج / تركيبة', AppTheme.crownIndigo),
  implant('زراعة', AppTheme.successGreen),
  missing('مفقود / خلع', Color(0xFF64748B));

  const ToothStatus(this.label, this.color);
  final String label;
  final Color color;

  static ToothStatus fromName(String? name) =>
      ToothStatus.values.firstWhere((e) => e.name == name, orElse: () => ToothStatus.healthy);
}

enum AppointmentStatus {
  pending('قيد التأكيد', AppTheme.warningAmber),
  confirmed('مؤكد', AppTheme.infoBlue),
  arrived('وصل العيادة', AppTheme.accentMint),
  inChair('في الكشف', AppTheme.primaryTeal),
  completed('مكتمل', AppTheme.successGreen),
  cancelled('ملغي', AppTheme.errorRed);

  const AppointmentStatus(this.label, this.color);
  final String label;
  final Color color;

  static AppointmentStatus fromName(String? name) =>
      AppointmentStatus.values.firstWhere((e) => e.name == name, orElse: () => AppointmentStatus.pending);
}

enum LabOrderStatus {
  inProgress('قيد التصنيع', AppTheme.warningAmber),
  received('تم الاستلام', AppTheme.infoBlue),
  delivered('تم التسليم للمريض', AppTheme.successGreen);

  const LabOrderStatus(this.label, this.color);
  final String label;
  final Color color;

  static LabOrderStatus fromName(String? name) =>
      LabOrderStatus.values.firstWhere((e) => e.name == name, orElse: () => LabOrderStatus.inProgress);
}

class PaymentEntry {
  PaymentEntry({
    required this.id,
    required this.amount,
    required this.date,
    required this.method,
    this.receivedBy = '',
    this.note = '',
  });

  final String id;
  final int amount;
  final String date;
  final String method;
  final String receivedBy;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'date': date,
        'method': method,
        'receivedBy': receivedBy,
        'note': note,
      };

  factory PaymentEntry.fromJson(Map<String, dynamic> j) => PaymentEntry(
        id: (j['id'] as String?) ?? 'pay_${DateTime.now().millisecondsSinceEpoch}',
        amount: (j['amount'] as num?)?.toInt() ?? 0,
        date: (j['date'] as String?) ?? '',
        method: (j['method'] as String?) ?? 'كاش',
        receivedBy: (j['receivedBy'] as String?) ?? '',
        note: (j['note'] as String?) ?? '',
      );
}

class DentalLab {
  DentalLab({
    required this.id,
    required this.name,
    required this.phone,
    this.address = '',
    this.specialty = 'تركيبات ثابتة ومتحركة',
    this.notes = '',
  });

  final String id;
  String name;
  String phone;
  String address;
  String specialty;
  String notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'specialty': specialty,
        'notes': notes,
      };

  factory DentalLab.fromJson(Map<String, dynamic> j) => DentalLab(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: (j['phone'] as String?) ?? '',
        address: (j['address'] as String?) ?? '',
        specialty: (j['specialty'] as String?) ?? 'تركيبات',
        notes: (j['notes'] as String?) ?? '',
      );
}

class LabOrder {
  LabOrder({
    required this.id,
    required this.labId,
    this.patientId,
    required this.workType,
    required this.totalCost,
    required this.paidAmount,
    required this.orderDate,
    this.dueDate = '',
    this.status = LabOrderStatus.inProgress,
    this.notes = '',
    List<PaymentEntry>? payments,
  }) : payments = payments ?? [];

  final String id;
  final String labId;
  final String? patientId;
  final String workType;
  final int totalCost;
  int paidAmount;
  final String orderDate;
  final String dueDate;
  LabOrderStatus status;
  final String notes;
  final List<PaymentEntry> payments;

  int get remaining => (totalCost - paidAmount).clamp(0, totalCost);
  bool get isPaid => remaining == 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'labId': labId,
        'patientId': patientId,
        'workType': workType,
        'totalCost': totalCost,
        'paidAmount': paidAmount,
        'orderDate': orderDate,
        'dueDate': dueDate,
        'status': status.name,
        'notes': notes,
        'payments': payments.map((e) => e.toJson()).toList(),
      };

  factory LabOrder.fromJson(Map<String, dynamic> j) => LabOrder(
        id: j['id'] as String,
        labId: j['labId'] as String,
        patientId: j['patientId'] as String?,
        workType: (j['workType'] as String?) ?? 'تركيبة',
        totalCost: (j['totalCost'] as num?)?.toInt() ?? 0,
        paidAmount: (j['paidAmount'] as num?)?.toInt() ?? 0,
        orderDate: (j['orderDate'] as String?) ?? '',
        dueDate: (j['dueDate'] as String?) ?? '',
        status: LabOrderStatus.fromName(j['status'] as String?),
        notes: (j['notes'] as String?) ?? '',
        payments: ((j['payments'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(PaymentEntry.fromJson)
            .toList(),
      );
}

class SupplyPurchase {
  SupplyPurchase({
    required this.id,
    required this.itemName,
    this.supplier = '',
    required this.qty,
    this.unit = 'علبة',
    required this.totalCost,
    required this.paidAmount,
    required this.date,
    this.method = 'كاش',
    this.notes = '',
  });

  final String id;
  final String itemName;
  final String supplier;
  final int qty;
  final String unit;
  final int totalCost;
  int paidAmount;
  final String date;
  String method;
  final String notes;

  int get remaining => (totalCost - paidAmount).clamp(0, totalCost);
  bool get isPaid => remaining == 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemName': itemName,
        'supplier': supplier,
        'qty': qty,
        'unit': unit,
        'totalCost': totalCost,
        'paidAmount': paidAmount,
        'date': date,
        'method': method,
        'notes': notes,
      };

  factory SupplyPurchase.fromJson(Map<String, dynamic> j) => SupplyPurchase(
        id: j['id'] as String,
        itemName: j['itemName'] as String,
        supplier: (j['supplier'] as String?) ?? '',
        qty: (j['qty'] as num?)?.toInt() ?? 1,
        unit: (j['unit'] as String?) ?? 'علبة',
        totalCost: (j['totalCost'] as num?)?.toInt() ?? 0,
        paidAmount: (j['paidAmount'] as num?)?.toInt() ?? 0,
        date: (j['date'] as String?) ?? '',
        method: (j['method'] as String?) ?? 'كاش',
        notes: (j['notes'] as String?) ?? '',
      );
}

class ExternalExpense {
  ExternalExpense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    this.method = 'كاش',
    this.notes = '',
  });

  final String id;
  final String title;
  final String category;
  final int amount;
  final String date;
  final String method;
  final String notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'amount': amount,
        'date': date,
        'method': method,
        'notes': notes,
      };

  factory ExternalExpense.fromJson(Map<String, dynamic> j) => ExternalExpense(
        id: j['id'] as String,
        title: j['title'] as String,
        category: (j['category'] as String?) ?? 'أخرى',
        amount: (j['amount'] as num?)?.toInt() ?? 0,
        date: (j['date'] as String?) ?? '',
        method: (j['method'] as String?) ?? 'كاش',
        notes: (j['notes'] as String?) ?? '',
      );
}

class NurseSalaryRecord {
  NurseSalaryRecord({
    required this.id,
    required this.nurseName,
    required this.monthLabel,
    required this.baseSalary,
    this.bonus = 0,
    this.deduction = 0,
    required this.paidAmount,
    required this.date,
    this.notes = '',
    List<PaymentEntry>? payments,
  }) : payments = payments ?? [];

  final String id;
  String nurseName;
  String monthLabel;
  int baseSalary;
  int bonus;
  int deduction;
  int paidAmount;
  String date;
  String notes;
  final List<PaymentEntry> payments;

  int get netSalary => (baseSalary + bonus - deduction).clamp(0, 10000000);
  int get remaining => (netSalary - paidAmount).clamp(0, netSalary);
  bool get isFullyPaid => remaining == 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nurseName': nurseName,
        'monthLabel': monthLabel,
        'baseSalary': baseSalary,
        'bonus': bonus,
        'deduction': deduction,
        'paidAmount': paidAmount,
        'date': date,
        'notes': notes,
        'payments': payments.map((e) => e.toJson()).toList(),
      };

  factory NurseSalaryRecord.fromJson(Map<String, dynamic> j) => NurseSalaryRecord(
        id: j['id'] as String,
        nurseName: (j['nurseName'] as String?) ?? 'ممرض/ة',
        monthLabel: (j['monthLabel'] as String?) ?? '',
        baseSalary: (j['baseSalary'] as num?)?.toInt() ?? 0,
        bonus: (j['bonus'] as num?)?.toInt() ?? 0,
        deduction: (j['deduction'] as num?)?.toInt() ?? 0,
        paidAmount: (j['paidAmount'] as num?)?.toInt() ?? 0,
        date: (j['date'] as String?) ?? '',
        notes: (j['notes'] as String?) ?? '',
        payments: ((j['payments'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(PaymentEntry.fromJson)
            .toList(),
      );
}

class StaffAccount {
  StaffAccount({
    required this.id,
    required this.name,
    required this.title,
    required this.role,
    required this.password,
    required this.initials,
    this.available = true,
  });

  final String id;
  final String name;
  final String title;
  final UserRole role;
  String password;
  final String initials;
  bool available;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'title': title,
        'role': role.name,
        'password': password,
        'initials': initials,
        'available': available,
      };

  factory StaffAccount.fromJson(Map<String, dynamic> j) => StaffAccount(
        id: j['id'] as String,
        name: j['name'] as String,
        title: (j['title'] as String?) ?? '',
        role: UserRole.values.firstWhere((e) => e.name == j['role'], orElse: () => UserRole.doctor),
        password: (j['password'] as String?) ?? 'admin',
        initials: (j['initials'] as String?) ?? 'د',
        available: (j['available'] as bool?) ?? true,
      );
}

class DentalService {
  DentalService({
    required this.id,
    required this.name,
    required this.duration,
    required this.price,
    required this.category,
  });

  final String id;
  String name;
  String duration;
  int price;
  String category;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'duration': duration,
        'price': price,
        'category': category,
      };

  factory DentalService.fromJson(Map<String, dynamic> j) => DentalService(
        id: j['id'] as String,
        name: j['name'] as String,
        duration: (j['duration'] as String?) ?? '30 د',
        price: (j['price'] as num?)?.toInt() ?? 0,
        category: (j['category'] as String?) ?? 'عام',
      );
}

class ToothRecord {
  ToothRecord({
    required this.status,
    this.note = '',
    required this.date,
  });

  ToothStatus status;
  String note;
  String date;

  Map<String, dynamic> toJson() => {
        'status': status.name,
        'note': note,
        'date': date,
      };

  factory ToothRecord.fromJson(Map<String, dynamic> j) => ToothRecord(
        status: ToothStatus.fromName(j['status'] as String?),
        note: (j['note'] as String?) ?? '',
        date: (j['date'] as String?) ?? '',
      );
}

class Prescription {
  Prescription({
    required this.id,
    required this.medication,
    required this.dose,
    required this.duration,
    required this.date,
    required this.doctorName,
    this.note = '',
  });

  final String id;
  final String medication;
  final String dose;
  final String duration;
  final String date;
  final String doctorName;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'medication': medication,
        'dose': dose,
        'duration': duration,
        'date': date,
        'doctorName': doctorName,
        'note': note,
      };

  factory Prescription.fromJson(Map<String, dynamic> j) => Prescription(
        id: j['id'] as String,
        medication: j['medication'] as String,
        dose: (j['dose'] as String?) ?? '',
        duration: (j['duration'] as String?) ?? '',
        date: (j['date'] as String?) ?? '',
        doctorName: (j['doctorName'] as String?) ?? '',
        note: (j['note'] as String?) ?? '',
      );
}

class XrayReport {
  XrayReport({
    required this.id,
    required this.title,
    required this.date,
    required this.doctorName,
    required this.note,
  });

  final String id;
  final String title;
  final String date;
  final String doctorName;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date,
        'doctorName': doctorName,
        'note': note,
      };

  factory XrayReport.fromJson(Map<String, dynamic> j) => XrayReport(
        id: j['id'] as String,
        title: j['title'] as String,
        date: (j['date'] as String?) ?? '',
        doctorName: (j['doctorName'] as String?) ?? '',
        note: (j['note'] as String?) ?? '',
      );
}

class Patient {
  Patient({
    required this.id,
    required this.name,
    required this.phone,
    required this.age,
    required this.bloodType,
    required this.allergies,
    required this.conditions,
    required this.points,
    required this.lastVisit,
    required this.teeth,
    required this.prescriptions,
    required this.xrays,
  });

  final String id;
  String name;
  String phone;
  int age;
  String bloodType;
  final List<String> allergies;
  final List<String> conditions;
  int points;
  String lastVisit;
  final Map<int, ToothRecord> teeth;
  final List<Prescription> prescriptions;
  final List<XrayReport> xrays;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'age': age,
        'bloodType': bloodType,
        'allergies': allergies,
        'conditions': conditions,
        'points': points,
        'lastVisit': lastVisit,
        'teeth': teeth.map((k, v) => MapEntry('$k', v.toJson())),
        'prescriptions': prescriptions.map((e) => e.toJson()).toList(),
        'xrays': xrays.map((e) => e.toJson()).toList(),
      };

  factory Patient.fromJson(Map<String, dynamic> j) {
    final rawTeeth = (j['teeth'] as Map<String, dynamic>?) ?? {};
    final parsedTeeth = <int, ToothRecord>{};
    rawTeeth.forEach((k, v) {
      final numKey = int.tryParse(k);
      if (numKey != null && v is Map<String, dynamic>) {
        parsedTeeth[numKey] = ToothRecord.fromJson(v);
      }
    });
    return Patient(
      id: j['id'] as String,
      name: j['name'] as String,
      phone: (j['phone'] as String?) ?? '',
      age: (j['age'] as num?)?.toInt() ?? 0,
      bloodType: (j['bloodType'] as String?) ?? 'غير محدد',
      allergies: List<String>.from((j['allergies'] as List?) ?? const ['لا توجد']),
      conditions: List<String>.from((j['conditions'] as List?) ?? const ['لا توجد']),
      points: (j['points'] as num?)?.toInt() ?? 0,
      lastVisit: (j['lastVisit'] as String?) ?? '',
      teeth: parsedTeeth,
      prescriptions: ((j['prescriptions'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Prescription.fromJson)
          .toList(),
      xrays: ((j['xrays'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(XrayReport.fromJson)
          .toList(),
    );
  }
}

class Appointment {
  Appointment({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.serviceName,
    required this.price,
    required this.date,
    required this.time,
    required this.status,
    this.note = '',
    this.remind = true,
  });

  final String id;
  final String patientId;
  final String doctorId;
  final String serviceName;
  final int price;
  String date;
  String time;
  AppointmentStatus status;
  String note;
  bool remind;

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'doctorId': doctorId,
        'serviceName': serviceName,
        'price': price,
        'date': date,
        'time': time,
        'status': status.name,
        'note': note,
        'remind': remind,
      };

  factory Appointment.fromJson(Map<String, dynamic> j) => Appointment(
        id: j['id'] as String,
        patientId: j['patientId'] as String,
        doctorId: j['doctorId'] as String,
        serviceName: (j['serviceName'] as String?) ?? 'كشف عام',
        price: (j['price'] as num?)?.toInt() ?? 0,
        date: (j['date'] as String?) ?? '',
        time: (j['time'] as String?) ?? '',
        status: AppointmentStatus.fromName(j['status'] as String?),
        note: (j['note'] as String?) ?? '',
        remind: (j['remind'] as bool?) ?? true,
      );
}

class InvoiceItem {
  InvoiceItem({required this.name, required this.price});
  final String name;
  final int price;

  Map<String, dynamic> toJson() => {'name': name, 'price': price};
  factory InvoiceItem.fromJson(Map<String, dynamic> j) => InvoiceItem(
        name: (j['name'] as String?) ?? '',
        price: (j['price'] as num?)?.toInt() ?? 0,
      );
}

class Invoice {
  Invoice({
    required this.id,
    required this.patientId,
    required this.date,
    required this.items,
    required this.total,
    required this.paid,
    required this.method,
    List<PaymentEntry>? payments,
  }) : payments = payments ?? [];

  final String id;
  final String patientId;
  final String date;
  final List<InvoiceItem> items;
  final int total;
  int paid;
  String method;
  final List<PaymentEntry> payments;

  int get remaining => (total - paid).clamp(0, total);
  bool get isPaid => remaining == 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'date': date,
        'items': items.map((e) => e.toJson()).toList(),
        'total': total,
        'paid': paid,
        'method': method,
        'payments': payments.map((e) => e.toJson()).toList(),
      };

  factory Invoice.fromJson(Map<String, dynamic> j) {
    final paid = (j['paid'] as num?)?.toInt() ?? 0;
    final date = (j['date'] as String?) ?? '';
    final method = (j['method'] as String?) ?? 'كاش';
    final rawPays = (j['payments'] as List?) ?? const [];
    final parsedPays = rawPays
        .whereType<Map<String, dynamic>>()
        .map(PaymentEntry.fromJson)
        .toList();
    if (parsedPays.isEmpty && paid > 0) {
      parsedPays.add(PaymentEntry(
        id: 'pay_init_${j['id']}',
        amount: paid,
        date: date,
        method: method,
        note: 'دفعة أولية',
      ));
    }
    return Invoice(
      id: j['id'] as String,
      patientId: j['patientId'] as String,
      date: date,
      items: ((j['items'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(InvoiceItem.fromJson)
          .toList(),
      total: (j['total'] as num?)?.toInt() ?? 0,
      paid: paid,
      method: method,
      payments: parsedPays,
    );
  }
}

class InventoryItem {
  InventoryItem({
    required this.id,
    required this.name,
    required this.unit,
    required this.qty,
    required this.minQty,
  });

  final String id;
  final String name;
  final String unit;
  int qty;
  final int minQty;

  bool get isLow => qty <= minQty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'unit': unit,
        'qty': qty,
        'minQty': minQty,
      };

  factory InventoryItem.fromJson(Map<String, dynamic> j) => InventoryItem(
        id: j['id'] as String,
        name: j['name'] as String,
        unit: (j['unit'] as String?) ?? 'علبة',
        qty: (j['qty'] as num?)?.toInt() ?? 0,
        minQty: (j['minQty'] as num?)?.toInt() ?? 1,
      );
}

class ClinicNotification {
  ClinicNotification({
    required this.id,
    required this.text,
    required this.timeAgo,
    this.read = false,
  });

  final String id;
  final String text;
  final String timeAgo;
  bool read;

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'timeAgo': timeAgo,
        'read': read,
      };

  factory ClinicNotification.fromJson(Map<String, dynamic> j) => ClinicNotification(
        id: j['id'] as String,
        text: (j['text'] as String?) ?? '',
        timeAgo: (j['timeAgo'] as String?) ?? '',
        read: (j['read'] as bool?) ?? false,
      );
}

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.patientId,
    required this.fromPatient,
    required this.senderName,
    required this.text,
    required this.time,
  });

  final String id;
  final String patientId;
  final bool fromPatient;
  final String senderName;
  final String text;
  final String time;

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'fromPatient': fromPatient,
        'senderName': senderName,
        'text': text,
        'time': time,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String,
        patientId: (j['patientId'] as String?) ?? '',
        fromPatient: (j['fromPatient'] as bool?) ?? true,
        senderName: (j['senderName'] as String?) ?? '',
        text: (j['text'] as String?) ?? '',
        time: (j['time'] as String?) ?? '',
      );
}

class BackupSnapshot {
  BackupSnapshot({
    required this.id,
    required this.label,
    required this.createdAt,
    required this.patientsCount,
    required this.appointmentsCount,
    required this.invoicesCount,
    required this.payloadJson,
  });

  final String id;
  final String label;
  final String createdAt;
  final int patientsCount;
  final int appointmentsCount;
  final int invoicesCount;
  final String payloadJson;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'createdAt': createdAt,
        'patientsCount': patientsCount,
        'appointmentsCount': appointmentsCount,
        'invoicesCount': invoicesCount,
        'payloadJson': payloadJson,
      };

  factory BackupSnapshot.fromJson(Map<String, dynamic> j) => BackupSnapshot(
        id: j['id'] as String,
        label: (j['label'] as String?) ?? 'نسخة احتياطية',
        createdAt: (j['createdAt'] as String?) ?? '',
        patientsCount: (j['patientsCount'] as num?)?.toInt() ?? 0,
        appointmentsCount: (j['appointmentsCount'] as num?)?.toInt() ?? 0,
        invoicesCount: (j['invoicesCount'] as num?)?.toInt() ?? 0,
        payloadJson: (j['payloadJson'] as String?) ?? '{}',
      );
}

class WeeklyRevenuePoint {
  const WeeklyRevenuePoint(this.dayLabel, this.amount);
  final String dayLabel;
  final int amount;
}
