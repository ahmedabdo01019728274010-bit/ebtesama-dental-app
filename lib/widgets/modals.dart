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
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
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
  String? preServiceId,
}) {
  String patientId = store.role == UserRole.patient ? store.currentPatientId : store.selectedDoctorPatientId;
  String branchId = store.branches.first.id;
  String serviceId = preServiceId ?? store.services.first.id;
  String doctorId = preDoctorId ?? store.doctors.first.id;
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
            if (store.role == UserRole.doctor) ...[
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
            DropdownButtonFormField<String>(
              initialValue: branchId,
              decoration: const InputDecoration(labelText: 'الفرع'),
              items: store.branches
                  .map((b) => DropdownMenuItem(value: b.id, child: Text(b.name)))
                  .toList(),
              onChanged: (v) => setLocal(() => branchId = v!),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: serviceId,
              decoration: const InputDecoration(labelText: 'الخدمة المطلوبة'),
              items: store.services
                  .map((s) => DropdownMenuItem(value: s.id, child: Text('${s.name} — ${formatMoney(s.price)}')))
                  .toList(),
              onChanged: (v) => setLocal(() => serviceId = v!),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: doctorId,
              decoration: const InputDecoration(labelText: 'الطبيب'),
              items: store.doctors
                  .map((d) => DropdownMenuItem(value: d.id, child: Text('${d.name} (${d.specialty})')))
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
                        lastDate: DateTime.now().add(const Duration(days: 120)),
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
                hintText: 'مثال: ألم مع المشروبات الباردة...',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                store.bookAppointment(
                  patientId: patientId,
                  branchId: branchId,
                  serviceId: serviceId,
                  doctorId: doctorId,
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
                lastDate: DateTime.now().add(const Duration(days: 120)),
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
                Text(existing?.note.isNotEmpty == true ? existing!.note : 'لا توجد ملاحظات مسجلة، السن بصحة جيدة.'),
                if (existing?.date.isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text('آخر تحديث: ${existing!.date}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              openBookingSheet(context, store);
            },
            child: const Text('حجز فحص لهذا السن'),
          ),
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
            decoration: const InputDecoration(
              labelText: 'ملاحظة طبية / خطة العلاج',
            ),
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
  String method = 'إنستاباي';

  _showRtlSheet(
    context,
    'سداد الفاتورة #${inv.id}',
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
            items: const ['إنستاباي', 'فودافون كاش', 'فيزا', 'كاش']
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
            child: const Text('تأكيد الدفع'),
          ),
        ],
      ),
    ),
  );
}

void openReceiptSheet(BuildContext context, ClinicStore store, Invoice inv) {
  final p = store.getPatient(inv.patientId);
  _showRtlSheet(
    context,
    'إيصال #${inv.id}',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Column(
            children: [
              Text(store.clinicName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text('إيصال سداد • ${inv.date}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('المريض'), Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700))]),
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

void openChatSheet(BuildContext context, ClinicStore store) {
  final msgCtrl = TextEditingController();
  _showRtlSheet(
    context,
    'المحادثة المباشرة مع العيادة',
    AnimatedBuilder(
      animation: store,
      builder: (ctx, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 260,
            child: ListView.separated(
              itemCount: store.messages.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, idx) {
                final m = store.messages[idx];
                return Align(
                  alignment: m.fromPatient ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 270),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: m.fromPatient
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
                            color: m.fromPatient
                                ? Theme.of(ctx).colorScheme.onPrimary
                                : Theme.of(ctx).colorScheme.onSurface,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          m.time,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: (m.fromPatient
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
                  store.sendMessage(msgCtrl.text);
                  msgCtrl.clear();
                },
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

void openOffersSheet(BuildContext context, ClinicStore store) {
  _showRtlSheet(
    context,
    'نقاط الولاء والعروض',
    AnimatedBuilder(
      animation: store,
      builder: (ctx, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('رصيدك الحالي: ${store.currentPatient.points} نقطة', style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.warningAmber)),
          const SizedBox(height: 10),
          ...store.offers.map((o) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(o.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                        StatusPill(label: '${o.costPoints} نقطة', color: AppTheme.warningAmber),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(o.description, style: TextStyle(fontSize: 12, color: Theme.of(ctx).colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    if (o.redeemed)
                      Text('تم الاستبدال — الكود: ${o.code}', style: const TextStyle(color: AppTheme.successGreen, fontWeight: FontWeight.w700))
                    else
                      FilledButton.tonal(
                        onPressed: () {
                          final ok = store.redeemOffer(o.id);
                          showSnack(context, ok ? 'تم استبدال العرض! الكود: ${o.code}' : 'نقاطك غير كافية حالياً', isError: !ok);
                        },
                        child: const Text('استبدال النقاط'),
                      ),
                  ],
                ),
              ),
            ),
          )),
        ],
      ),
    ),
  );
}

void openEmergencySheet(BuildContext context, ClinicStore store) {
  _showRtlSheet(
    context,
    'طوارئ الأسنان (24 ساعة)',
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
              Text('إسعافات سريعة قبل الوصول:', style: TextStyle(color: AppTheme.errorRed, fontWeight: FontWeight.w800)),
              SizedBox(height: 6),
              Text('• ألم شديد: مضمضة بمياه دافئة وملح بدون وضع أسبرين على اللثة.'),
              Text('• تورم أو خراج: كمادات ثلج خارجية 15 دقيقة.'),
              Text('• سن مكسور أو سقط: احفظه في كوب لبن بارد وتوجه فوراً للعيادة.'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
                onPressed: () {
                  Navigator.pop(context);
                  showSnack(context, 'خط الطوارئ المباشر: 16890');
                },
                child: const Text('اتصال 16890'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  openBookingSheet(context, store);
                },
                child: const Text('حجز كشف عاجل'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

void openNotificationsSheet(BuildContext context, ClinicStore store) {
  store.markAllNotificationsRead();
  _showRtlSheet(
    context,
    'الإشعارات والتذكيرات',
    Column(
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
  String blood = 'O+';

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
                  items: const ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-']
                      .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                      .toList(),
                  onChanged: (v) => setLocal(() => blood = v!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(controller: allergyCtrl, decoration: const InputDecoration(labelText: 'حساسية من أدوية (اختياري)')),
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
                age: int.tryParse(ageCtrl.text) ?? 30,
                bloodType: blood,
                allergy: allergyCtrl.text,
              );
              Navigator.pop(ctx);
              showSnack(context, 'تم إنشاء ملف المريض بنجاح');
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
            showSnack(context, 'تم إصدار الروشتة');
          },
          child: const Text('إصدار الروشتة'),
        ),
      ],
    ),
  );
}

void openAddInvoiceSheet(BuildContext context, ClinicStore store, String prePatientId) {
  String patientId = prePatientId;
  String serviceId = store.services.first.id;
  String method = 'كاش';
  final paidCtrl = TextEditingController();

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
          DropdownButtonFormField<String>(
            initialValue: serviceId,
            decoration: const InputDecoration(labelText: 'الخدمة'),
            items: store.services
                .map((s) => DropdownMenuItem(value: s.id, child: Text('${s.name} — ${formatMoney(s.price)}')))
                .toList(),
            onChanged: (v) => setLocal(() => serviceId = v!),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: paidCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'المدفوع الآن (اتركه فارغاً للسداد الكامل)'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'طريقة الدفع'),
            items: const ['كاش', 'إنستاباي', 'فيزا', 'فودافون كاش']
                .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                .toList(),
            onChanged: (v) => setLocal(() => method = v!),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final svc = store.getService(serviceId);
              final paid = paidCtrl.text.trim().isEmpty ? svc.price : (int.tryParse(paidCtrl.text) ?? 0);
              store.addInvoice(patientId: patientId, serviceId: serviceId, paid: paid, method: method);
              Navigator.pop(ctx);
              showSnack(context, 'تم إنشاء الفاتورة بنجاح');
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
        FilledButton(
          onPressed: () {
            final p = int.tryParse(priceCtrl.text.trim());
            if (p == null || p < 0) return;
            store.updateServicePrice(service.id, p);
            Navigator.pop(context);
            showSnack(context, 'تم تحديث السعر بنجاح');
          },
          child: const Text('حفظ السعر'),
        ),
      ],
    ),
  );
}

void openBackupDialog(BuildContext context, ClinicStore store) {
  final jsonText = store.exportBackupJson();
  _showRtlSheet(
    context,
    'نسخة احتياطية JSON',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 240,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: SingleChildScrollView(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                jsonText,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
