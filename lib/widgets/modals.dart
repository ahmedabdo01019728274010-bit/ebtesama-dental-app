import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/clinic_models.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

void showSnack(BuildContext context, String text, {bool isError = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text, textDirection: TextDirection.rtl),
      backgroundColor: isError ? AppTheme.errorRed : AppTheme.primaryTeal,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

Future<void> _showRtlSheet(BuildContext context, String title, Widget child) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).dividerColor,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                child,
              ],
            ),
          ),
        ),
      );
    },
  );
}

void openBookingSheet(
  BuildContext context,
  ClinicStore store, {
  String? preDoctorId,
  String? preServiceName,
  int? prePrice,
}) {
  if (store.isStaff && store.patients.isEmpty) {
    showSnack(context, 'أضف مريضاً أولاً قبل تسجيل حجز', isError: true);
    openAddPatientSheet(context, store);
    return;
  }

  String patientId = store.isPatient
      ? store.currentPatientId!
      : (store.selectedDoctorPatientId ?? store.patients.first.id);
  String doctorId = preDoctorId ?? store.doctors.first.id;
  String? selectedServiceId = store.services.isNotEmpty ? store.services.first.id : null;
  final customServiceCtrl = TextEditingController(text: preServiceName ?? 'كشف عام');
  String date = formatIsoDate(0);
  String time = kTimeSlots[4];
  final noteCtrl = TextEditingController();

  _showRtlSheet(
    context,
    'حجز موعد جديد',
    StatefulBuilder(
      builder: (ctx, setLocal) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (store.isStaff) ...[
              DropdownButtonFormField<String>(
                initialValue: patientId,
                decoration: const InputDecoration(labelText: 'المريض'),
                items: store.patients
                    .map((p) => DropdownMenuItem(value: p.id, child: Text('${p.name} — ${p.phone}')))
                    .toList(),
                onChanged: (v) => setLocal(() => patientId = v!),
              ),
              const SizedBox(height: 10),
            ],
            if (store.services.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue: selectedServiceId,
                decoration: const InputDecoration(labelText: 'الخدمة المطلوبة'),
                items: [
                  ...store.services.map((s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(s.price > 0 ? '${s.name} — ${formatMoney(s.price)}' : s.name),
                      )),
                  const DropdownMenuItem(value: '__custom__', child: Text('خدمة أخرى (اكتبها يدوياً)')),
                ],
                onChanged: (v) => setLocal(() => selectedServiceId = v),
              ),
              const SizedBox(height: 10),
            ],
            if (store.services.isEmpty || selectedServiceId == '__custom__') ...[
              TextField(
                controller: customServiceCtrl,
                decoration: const InputDecoration(labelText: 'نوع الكشف / الخدمة المطلوبة'),
              ),
              const SizedBox(height: 10),
            ],
            DropdownButtonFormField<String>(
              initialValue: doctorId,
              decoration: const InputDecoration(labelText: 'الطبيب'),
              items: store.doctors
                  .map((d) => DropdownMenuItem(value: d.id, child: Text(d.name)))
                  .toList(),
              onChanged: (v) => setLocal(() => doctorId = v!),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 180)),
                      );
                      if (picked != null) {
                        setLocal(() {
                          date = '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                        });
                      }
                    },
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(date),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: time,
                    decoration: const InputDecoration(labelText: 'الوقت'),
                    items: kTimeSlots.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (v) => setLocal(() => time = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'ملاحظات أو وصف الألم (اختياري)',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                String svcName = customServiceCtrl.text.trim();
                int price = prePrice ?? 0;
                if (selectedServiceId != null && selectedServiceId != '__custom__') {
                  final svc = store.services.firstWhere((e) => e.id == selectedServiceId);
                  svcName = svc.name;
                  price = svc.price;
                }
                if (svcName.isEmpty) svcName = 'كشف عام';
                store.bookAppointment(
                  patientId: patientId,
                  doctorId: doctorId,
                  serviceName: svcName,
                  price: price,
                  date: date,
                  time: time,
                  note: noteCtrl.text,
                );
                Navigator.pop(ctx);
                showSnack(context, 'تم حجز الموعد بنجاح!');
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('تأكيد الحجز', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        );
      },
    ),
  );
}

void openRescheduleSheet(BuildContext context, ClinicStore store, Appointment appt) {
  String date = appt.date;
  String time = kTimeSlots.contains(appt.time) ? appt.time : kTimeSlots.first;

  _showRtlSheet(
    context,
    'تغيير موعد الحجز',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: ctx,
                initialDate: DateTime.now().add(const Duration(days: 1)),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 180)),
              );
              if (picked != null) {
                setLocal(() {
                  date = '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                });
              }
            },
            icon: const Icon(Icons.event),
            label: Text('التاريخ الجديد: $date'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: time,
            decoration: const InputDecoration(labelText: 'الوقت الجديد'),
            items: kTimeSlots.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
            onChanged: (v) => setLocal(() => time = v!),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              store.rescheduleAppointment(appt.id, date, time);
              Navigator.pop(ctx);
              showSnack(context, 'تم تعديل الموعد بنجاح');
            },
            child: const Text('حفظ الموعد الجديد'),
          ),
        ],
      ),
    ),
  );
}

void openToothSheet(
  BuildContext context,
  ClinicStore store,
  Patient patient,
  int toothNumber,
  bool editable,
) {
  final existing = patient.teeth[toothNumber];
  ToothStatus status = existing?.status ?? ToothStatus.healthy;
  final noteCtrl = TextEditingController(text: existing?.note ?? '');

  if (!editable) {
    _showRtlSheet(
      context,
      'السن رقم $toothNumber',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('الحالة الحالية', style: TextStyle(fontWeight: FontWeight.w600)),
                StatusPill(label: status.label, color: status.color),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ملاحظات الطبيب', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(existing?.note.isNotEmpty == true ? existing!.note : 'لا توجد ملاحظات مسجلة.'),
                if (existing?.date.isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text('آخر تحديث: ${existing!.date}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ],
            ),
          ),
          if (store.isPatient) ...[
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                openBookingSheet(context, store, preServiceName: 'فحص السن رقم $toothNumber');
              },
              child: const Text('حجز فحص لهذا السن'),
            ),
          ],
        ],
      ),
    );
    return;
  }

  _showRtlSheet(
    context,
    'تحديث حالة السن $toothNumber — ${patient.name}',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ToothStatus.values.map((st) {
              final selected = st == status;
              return ChoiceChip(
                label: Text(st.label),
                selected: selected,
                selectedColor: st.color.withValues(alpha: 0.2),
                onSelected: (_) => setLocal(() => status = st),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: noteCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'ملاحظة طبية / خطة العلاج'),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              store.updateTooth(patient.id, toothNumber, status, noteCtrl.text);
              Navigator.pop(ctx);
              showSnack(context, 'تم تحديث السن رقم $toothNumber');
            },
            child: const Text('حفظ التحديث'),
          ),
        ],
      ),
    ),
  );
}

void openXraySheet(BuildContext context, XrayReport xr) {
  _showRtlSheet(
    context,
    xr.title,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        XrayPreviewWidget(date: xr.date),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تقرير ${xr.doctorName}', style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(xr.note),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

void openPaySheet(BuildContext context, ClinicStore store, Invoice inv) {
  final amtCtrl = TextEditingController(text: '${inv.remaining}');
  String method = 'كاش';

  _showRtlSheet(
    context,
    'تحصيل الفاتورة #${inv.id}',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('المبلغ المتبقي'),
              Text(formatMoney(inv.remaining), style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: amtCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'المبلغ المدفوع (ج.م)'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'طريقة الدفع'),
            items: const ['كاش', 'إنستاباي', 'فودافون كاش', 'فيزا']
                .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                .toList(),
            onChanged: (v) => setLocal(() => method = v!),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
              if (amt <= 0) {
                showSnack(context, 'أدخل مبلغاً صحيحاً', isError: true);
                return;
              }
              store.payInvoice(inv.id, amt, method);
              Navigator.pop(ctx);
              showSnack(context, 'تم تسجيل دفع ${formatMoney(amt)} عبر $method');
            },
            child: const Text('تأكيد السداد'),
          ),
        ],
      ),
    ),
  );
}

void openReceiptSheet(BuildContext context, ClinicStore store, Invoice inv) {
  final p = store.findPatientById(inv.patientId);
  _showRtlSheet(
    context,
    'إيصال #${inv.id}',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Column(
            children: [
              Text(store.clinicName, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(store.clinicAddress, textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              Text('إيصال سداد • ${inv.date}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('المريض'), Text(p?.name ?? '-', style: const TextStyle(fontWeight: FontWeight.w700))]),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('طريقة الدفع'), Text(inv.method, style: const TextStyle(fontWeight: FontWeight.w700))]),
        const Divider(height: 22),
        ...inv.items.map((it) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(it.name), Text(formatMoney(it.price))]),
        )),
        const Divider(height: 22),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.w800)), Text(formatMoney(inv.total), style: const TextStyle(fontWeight: FontWeight.w800))]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('المدفوع', style: TextStyle(color: AppTheme.successGreen)), Text(formatMoney(inv.paid), style: const TextStyle(color: AppTheme.successGreen, fontWeight: FontWeight.w700))]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('المتبقي', style: TextStyle(color: AppTheme.warningAmber)), Text(formatMoney(inv.remaining), style: const TextStyle(color: AppTheme.warningAmber, fontWeight: FontWeight.w700))]),
      ],
    ),
  );
}

void openChatSheet(BuildContext context, ClinicStore store, String patientId) {
  final msgCtrl = TextEditingController();
  final patient = store.findPatientById(patientId);
  _showRtlSheet(
    context,
    store.isPatient ? 'التواصل مع العيادة' : 'محادثة: ${patient?.name ?? 'مريض'}',
    AnimatedBuilder(
      animation: store,
      builder: (ctx, _) {
        final list = store.messagesForPatient(patientId);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 240,
              child: list.isEmpty
                  ? Center(
                      child: Text(
                        'لا توجد رسائل بعد. ابدأ المحادثة الآن.',
                        style: TextStyle(color: Theme.of(ctx).colorScheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final m = list[idx];
                        final isMine = store.isPatient ? m.fromPatient : !m.fromPatient;
                        return Align(
                          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 270),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: isMine
                                  ? Theme.of(ctx).colorScheme.primary
                                  : Theme.of(ctx).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.text,
                                  style: TextStyle(
                                    color: isMine
                                        ? Theme.of(ctx).colorScheme.onPrimary
                                        : Theme.of(ctx).colorScheme.onSurface,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${m.senderName} • ${m.time}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: (isMine
                                            ? Theme.of(ctx).colorScheme.onPrimary
                                            : Theme.of(ctx).colorScheme.onSurfaceVariant)
                                        .withValues(alpha: 0.78),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: msgCtrl,
                    decoration: const InputDecoration(hintText: 'اكتب رسالتك...'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () {
                    if (msgCtrl.text.trim().isEmpty) return;
                    store.sendMessage(patientId: patientId, text: msgCtrl.text);
                    msgCtrl.clear();
                  },
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

void openEmergencySheet(BuildContext context, ClinicStore store) {
  _showRtlSheet(
    context,
    'طوارئ الأسنان وإرشادات سريعة',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.errorRed.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.errorRed.withValues(alpha: 0.35)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('إسعافات سريعة قبل الوصول للعيادة:', style: TextStyle(color: AppTheme.errorRed, fontWeight: FontWeight.w800)),
              SizedBox(height: 6),
              Text('• ألم شديد: مضمضة بمياه دافئة وملح بدون وضع أسبرين على اللثة.'),
              Text('• تورم أو خراج: كمادات ثلج خارجية 15 دقيقة.'),
              Text('• سن مكسور أو سقط: احفظه في كوب لبن بارد وتوجه فوراً للعيادة.'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: const Icon(Icons.location_on_outlined, color: AppTheme.primaryTeal),
            title: Text(store.clinicName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            subtitle: Text(store.clinicAddress),
          ),
        ),
        if (store.clinicPhone.isNotEmpty) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: store.clinicPhone));
              showSnack(context, 'تم نسخ رقم العيادة: ${store.clinicPhone}');
            },
            icon: const Icon(Icons.phone),
            label: Text('نسخ رقم العيادة: ${store.clinicPhone}'),
          ),
        ],
      ],
    ),
  );
}

void openNotificationsSheet(BuildContext context, ClinicStore store) {
  store.markAllNotificationsRead();
  _showRtlSheet(
    context,
    'الإشعارات والتنبيهات',
    store.notifications.isEmpty
        ? const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('لا توجد إشعارات حالياً')),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: store.notifications
                .map((n) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: const Icon(Icons.notifications_active_outlined, color: AppTheme.primaryTeal),
                          title: Text(n.text, style: const TextStyle(fontSize: 13)),
                          subtitle: Text(n.timeAgo, style: const TextStyle(fontSize: 11.5)),
                        ),
                      ),
                    ))
                .toList(),
          ),
  );
}

void openAddPatientSheet(BuildContext context, ClinicStore store) {
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final ageCtrl = TextEditingController(text: '30');
  final allergyCtrl = TextEditingController();
  final condCtrl = TextEditingController();
  String blood = 'غير محدد';

  _showRtlSheet(
    context,
    'إضافة مريض جديد',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم ثلاثي')),
          const SizedBox(height: 10),
          TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الهاتف')),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: ageCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العمر'))),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: blood,
                  decoration: const InputDecoration(labelText: 'فصيلة الدم'),
                  items: const ['غير محدد', 'O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-']
                      .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                      .toList(),
                  onChanged: (v) => setLocal(() => blood = v!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(controller: allergyCtrl, decoration: const InputDecoration(labelText: 'حساسية من أدوية (اختياري)')),
          const SizedBox(height: 10),
          TextField(controller: condCtrl, decoration: const InputDecoration(labelText: 'أمراض مزمنة (اختياري)')),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) {
                showSnack(context, 'أدخل الاسم ورقم الهاتف', isError: true);
                return;
              }
              store.addPatient(
                name: nameCtrl.text,
                phone: phoneCtrl.text,
                age: int.tryParse(ageCtrl.text) ?? 0,
                bloodType: blood,
                allergy: allergyCtrl.text,
                condition: condCtrl.text,
              );
              Navigator.pop(ctx);
              showSnack(context, 'تم إنشاء ملف المريض وحفظه');
            },
            child: const Text('حفظ ملف المريض'),
          ),
        ],
      ),
    ),
  );
}

void openAddRxSheet(BuildContext context, ClinicStore store, Patient patient) {
  final medCtrl = TextEditingController();
  final doseCtrl = TextEditingController();
  final durCtrl = TextEditingController(text: '5 أيام');
  final noteCtrl = TextEditingController();

  _showRtlSheet(
    context,
    'إضافة روشتة — ${patient.name}',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(controller: medCtrl, decoration: const InputDecoration(labelText: 'اسم الدواء والتركيز')),
        const SizedBox(height: 10),
        TextField(controller: doseCtrl, decoration: const InputDecoration(labelText: 'الجرعة (مثال: قرص كل 12 ساعة)')),
        const SizedBox(height: 10),
        TextField(controller: durCtrl, decoration: const InputDecoration(labelText: 'المدة')),
        const SizedBox(height: 10),
        TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)')),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () {
            if (medCtrl.text.trim().isEmpty || doseCtrl.text.trim().isEmpty) {
              showSnack(context, 'أدخل اسم الدواء والجرعة', isError: true);
              return;
            }
            store.addPrescription(
              patientId: patient.id,
              medication: medCtrl.text,
              dose: doseCtrl.text,
              duration: durCtrl.text,
              note: noteCtrl.text,
            );
            Navigator.pop(context);
            showSnack(context, 'تم إصدار الروشتة وحفظها');
          },
          child: const Text('إصدار الروشتة'),
        ),
      ],
    ),
  );
}

void openAddInvoiceSheet(BuildContext context, ClinicStore store, {String? prePatientId}) {
  if (store.patients.isEmpty) {
    showSnack(context, 'أضف مريضاً أولاً قبل إنشاء فاتورة', isError: true);
    return;
  }
  String patientId = prePatientId ?? store.patients.first.id;
  final itemCtrl = TextEditingController(text: store.services.isNotEmpty ? store.services.first.name : 'كشف وعلاج');
  final totalCtrl = TextEditingController(text: store.services.isNotEmpty ? '${store.services.first.price}' : '');
  final paidCtrl = TextEditingController();
  String method = 'كاش';

  _showRtlSheet(
    context,
    'إنشاء فاتورة جديدة',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: patientId,
            decoration: const InputDecoration(labelText: 'المريض'),
            items: store.patients.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
            onChanged: (v) => setLocal(() => patientId = v!),
          ),
          const SizedBox(height: 10),
          TextField(controller: itemCtrl, decoration: const InputDecoration(labelText: 'الخدمة / البيان')),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: totalCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'الإجمالي (ج.م)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: paidCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'المدفوع (اختياري)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'طريقة الدفع'),
            items: const ['كاش', 'إنستاباي', 'فودافون كاش', 'فيزا']
                .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                .toList(),
            onChanged: (v) => setLocal(() => method = v!),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final total = int.tryParse(totalCtrl.text.trim()) ?? 0;
              if (total <= 0) {
                showSnack(context, 'أدخل مبلغ الفاتورة الصحيح', isError: true);
                return;
              }
              final paid = paidCtrl.text.trim().isEmpty ? total : (int.tryParse(paidCtrl.text.trim()) ?? 0);
              store.addInvoice(
                patientId: patientId,
                itemName: itemCtrl.text,
                total: total,
                paid: paid,
                method: method,
              );
              Navigator.pop(ctx);
              showSnack(context, 'تم إنشاء الفاتورة وحفظها');
            },
            child: const Text('حفظ الفاتورة'),
          ),
        ],
      ),
    ),
  );
}

void openAddInventorySheet(BuildContext context, ClinicStore store) {
  final nameCtrl = TextEditingController();
  final unitCtrl = TextEditingController(text: 'علبة');
  final qtyCtrl = TextEditingController(text: '10');
  final minCtrl = TextEditingController(text: '3');

  _showRtlSheet(
    context,
    'إضافة صنف للمخزون',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الصنف')),
        const SizedBox(height: 10),
        TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'الوحدة')),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية'))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: minCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الحد الأدنى'))),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () {
            if (nameCtrl.text.trim().isEmpty) return;
            store.addInventoryItem(
              name: nameCtrl.text,
              unit: unitCtrl.text,
              qty: int.tryParse(qtyCtrl.text) ?? 0,
              minQty: int.tryParse(minCtrl.text) ?? 1,
            );
            Navigator.pop(context);
            showSnack(context, 'تم إضافة الصنف للمخزون');
          },
          child: const Text('إضافة'),
        ),
      ],
    ),
  );
}

void openAddServiceSheet(BuildContext context, ClinicStore store) {
  final nameCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  final durCtrl = TextEditingController(text: '30 د');
  final catCtrl = TextEditingController(text: 'عام');

  _showRtlSheet(
    context,
    'إضافة خدمة وسعر',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الخدمة')),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر (ج.م)'))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: durCtrl, decoration: const InputDecoration(labelText: 'المدة'))),
          ],
        ),
        const SizedBox(height: 10),
        TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'التصنيف')),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () {
            if (nameCtrl.text.trim().isEmpty) return;
            store.addService(
              name: nameCtrl.text,
              price: int.tryParse(priceCtrl.text.trim()) ?? 0,
              duration: durCtrl.text,
              category: catCtrl.text,
            );
            Navigator.pop(context);
            showSnack(context, 'تم إضافة الخدمة');
          },
          child: const Text('إضافة الخدمة'),
        ),
      ],
    ),
  );
}

void openEditServicePriceSheet(BuildContext context, ClinicStore store, DentalService service) {
  final priceCtrl = TextEditingController(text: '${service.price}');
  _showRtlSheet(
    context,
    'تعديل سعر: ${service.name}',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر الجديد (ج.م)')),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () {
                  final p = int.tryParse(priceCtrl.text.trim());
                  if (p == null || p < 0) return;
                  store.updateServicePrice(service.id, p);
                  Navigator.pop(context);
                  showSnack(context, 'تم تحديث السعر');
                },
                child: const Text('حفظ السعر'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              color: AppTheme.errorRed,
              onPressed: () {
                store.deleteService(service.id);
                Navigator.pop(context);
                showSnack(context, 'تم حذف الخدمة', isError: true);
              },
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ],
    ),
  );
}

void openClinicInfoSheet(BuildContext context, ClinicStore store) {
  final phoneCtrl = TextEditingController(text: store.clinicPhone);
  final hoursCtrl = TextEditingController(text: store.clinicHours);
  _showRtlSheet(
    context,
    'بيانات التواصل والمواعيد',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم هاتف العيادة')),
        const SizedBox(height: 10),
        TextField(controller: hoursCtrl, decoration: const InputDecoration(labelText: 'مواعيد العمل')),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () {
            store.updateClinicInfo(phone: phoneCtrl.text, hours: hoursCtrl.text);
            Navigator.pop(context);
            showSnack(context, 'تم حفظ بيانات العيادة');
          },
          child: const Text('حفظ'),
        ),
      ],
    ),
  );
}

void openChangePasswordsSheet(BuildContext context, ClinicStore store) {
  String staffId = store.staff.first.id;
  final newPassCtrl = TextEditingController();
  _showRtlSheet(
    context,
    'تغيير كلمات المرور',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: staffId,
            decoration: const InputDecoration(labelText: 'اختر الحساب'),
            items: store.staff.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
            onChanged: (v) => setLocal(() => staffId = v!),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: newPassCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة'),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              if (newPassCtrl.text.trim().length < 3) {
                showSnack(context, 'كلمة المرور لازم تكون 3 أحرف على الأقل', isError: true);
                return;
              }
              store.updateStaffPassword(staffId, newPassCtrl.text);
              Navigator.pop(ctx);
              showSnack(context, 'تم تغيير كلمة المرور بنجاح');
            },
            child: const Text('حفظ كلمة المرور'),
          ),
        ],
      ),
    ),
  );
}

void openBackupManagerSheet(BuildContext context, ClinicStore store) {
  final importCtrl = TextEditingController();
  final labelCtrl = TextEditingController();
  _showRtlSheet(
    context,
    'النسخ الاحتياطي وحفظ البيانات',
    AnimatedBuilder(
      animation: store,
      builder: (ctx, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.successGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'يتم حفظ كل بيانات العيادة تلقائياً على الهاتف، وتقدر كمان تحفظ نسخ احتياطية يدوية أو تنسخ ملف JSON خارجياً.',
              style: TextStyle(fontSize: 12, color: AppTheme.successGreen, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: labelCtrl,
                  decoration: const InputDecoration(hintText: 'اسم النسخة (اختياري)'),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () async {
                  await store.createBackupSnapshot(labelCtrl.text);
                  labelCtrl.clear();
                  if (context.mounted) showSnack(context, 'تم حفظ نسخة احتياطية جديدة');
                },
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('حفظ نسخة'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              final jsonText = store.exportBackupJson();
              Clipboard.setData(ClipboardData(text: jsonText));
              showSnack(context, 'تم نسخ بيانات الباكب JSON للحافظة — احفظها في واتساب أو ملاحظاتك!');
            },
            icon: const Icon(Icons.copy_all_outlined),
            label: const Text('نسخ ملف الباكب (JSON) للحافظة'),
          ),
          const SizedBox(height: 14),
          Text('النسخ المحفوظة (${store.backups.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 6),
          if (store.backups.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('لا توجد نسخ محفوظة بعد', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
            )
          else
            ...store.backups.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      title: Text(b.label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${b.createdAt} • ${b.patientsCount} مريض • ${b.appointmentsCount} حجز • ${b.invoicesCount} فاتورة',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'استعادة',
                            color: AppTheme.primaryTeal,
                            onPressed: () {
                              final ok = store.restoreFromSnapshot(b.id);
                              showSnack(context, ok ? 'تمت استعادة النسخة بنجاح' : 'تعذر استعادة النسخة', isError: !ok);
                            },
                            icon: const Icon(Icons.restore),
                          ),
                          if (store.canManageClinic)
                            IconButton(
                              tooltip: 'حذف',
                              color: AppTheme.errorRed,
                              onPressed: () => store.deleteSnapshot(b.id),
                              icon: const Icon(Icons.delete_outline, size: 20),
                            ),
                        ],
                      ),
                    ),
                  ),
                )),
          if (store.canManageClinic) ...[
            const Divider(height: 24),
            const Text('استعادة من نص باكب (JSON)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 6),
            TextField(
              controller: importCtrl,
              maxLines: 3,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(hintText: 'الصق محتوى الباكب JSON هنا...'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: () {
                final ok = store.importBackupJson(importCtrl.text.trim());
                if (ok) {
                  importCtrl.clear();
                  showSnack(context, 'تمت استعادة البيانات من الباكب بنجاح!');
                } else {
                  showSnack(context, 'ملف JSON غير صالح', isError: true);
                }
              },
              child: const Text('استعادة البيانات'),
            ),
          ],
        ],
      ),
    ),
  );
}

void openClearDataConfirmSheet(BuildContext context, ClinicStore store) {
  _showRtlSheet(
    context,
    'مسح جميع السجلات',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'سيتم مسح جميع المرضى والحجوزات والفواتير والمخزون والرسائل (مع حفظ نسخة احتياطية تلقائية قبل المسح للرجوع لها عند الحاجة). ستبقى بيانات العيادة والدكاترة وكلمات المرور كما هي.',
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
          onPressed: () async {
            await store.clearAllRecords();
            if (context.mounted) {
              Navigator.pop(context);
              showSnack(context, 'تم مسح السجلات وحفظ نسخة تلقائية في الباكب');
            }
          },
          child: const Text('تأكيد المسح'),
        ),
      ],
    ),
  );
}
