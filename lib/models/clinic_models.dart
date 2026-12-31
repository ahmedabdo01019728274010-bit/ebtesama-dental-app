import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

enum UserRole { patient, doctor }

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
}

class Branch {
  Branch({
    required this.id,
    required this.name,
    required this.address,
    required this.hours,
    required this.phone,
  });

  final String id;
  final String name;
  final String address;
  final String hours;
  final String phone;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'hours': hours,
    'phone': phone,
  };
}

class Doctor {
  Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.rating,
    required this.reviews,
    required this.experience,
    required this.branchId,
    required this.available,
    required this.nextSlot,
    required this.initials,
  });

  final String id;
  final String name;
  final String specialty;
  final double rating;
  final int reviews;
  final String experience;
  final String branchId;
  bool available;
  final String nextSlot;
  final String initials;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'specialty': specialty,
    'rating': rating,
    'available': available,
  };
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
  final String name;
  final String duration;
  int price;
  final String category;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'duration': duration,
    'price': price,
    'category': category,
  };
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
  final String name;
  final String phone;
  final int age;
  final String bloodType;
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
    'points': points,
    'teeth': teeth.map((k, v) => MapEntry('$k', v.toJson())),
  };
}

class Appointment {
  Appointment({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.serviceId,
    required this.branchId,
    required this.date,
    required this.time,
    required this.status,
    this.note = '',
    this.remind = true,
  });

  final String id;
  final String patientId;
  final String doctorId;
  final String serviceId;
  final String branchId;
  String date;
  String time;
  AppointmentStatus status;
  String note;
  bool remind;

  Map<String, dynamic> toJson() => {
    'id': id,
    'patientId': patientId,
    'doctorId': doctorId,
    'serviceId': serviceId,
    'branchId': branchId,
    'date': date,
    'time': time,
    'status': status.name,
  };
}

class InvoiceItem {
  InvoiceItem({required this.name, required this.price});
  final String name;
  final int price;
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
  });

  final String id;
  final String patientId;
  final String date;
  final List<InvoiceItem> items;
  final int total;
  int paid;
  String method;

  int get remaining => (total - paid).clamp(0, total);
  bool get isPaid => remaining == 0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'patientId': patientId,
    'date': date,
    'total': total,
    'paid': paid,
    'method': method,
  };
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
}

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.fromPatient,
    required this.text,
    required this.time,
  });

  final String id;
  final bool fromPatient;
  final String text;
  final String time;
}

class LoyaltyOffer {
  LoyaltyOffer({
    required this.id,
    required this.title,
    required this.description,
    required this.costPoints,
    required this.code,
    this.redeemed = false,
  });

  final String id;
  final String title;
  final String description;
  final int costPoints;
  final String code;
  bool redeemed;
}

class WeeklyRevenuePoint {
  const WeeklyRevenuePoint(this.dayLabel, this.amount);
  final String dayLabel;
  final int amount;
}
