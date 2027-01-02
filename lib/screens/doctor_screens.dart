import 'package:material_ui/material_ui.dart';
import '../models/clinic_models.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/management_modals.dart';
import '../widgets/modals.dart';

class DoctorTodayTab extends StatelessWidget {
  const DoctorTodayTab({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final today = formatIsoDate(0);
    final todayList = store.appointments.where((a) => a.date == today).toList();
    final pendingList = store.appointments.where((a) => a.status == AppointmentStatus.pending).toList();
    final paidToday = store.invoices.where((i) => i.date == today).fold<int>(0, (s, i) => s + i.paid);
    final inQueue = todayList
        .where((a) =>
            a.status == AppointmentStatus.confirmed ||
            a.status == AppointmentStatus.arrived ||
            a.status == AppointmentStatus.inChair)
        .length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'مواعيد اليوم',
                value: '${todayList.length}',
                subtitle: '$inQueue في الانتظار/الكشف',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: store.canViewFinance
                  ? StatCard(
                      title: 'إيراد اليوم',
                      value: formatMoney(paidToday),
                      valueColor: AppTheme.successGreen,
                      subtitle: '${pendingList.length} بانتظار التأكيد',
                    )
                  : StatCard(
                      title: 'إجمالي المرضى',
                      value: '${store.patients.length}',
                      subtitle: '${pendingList.length} حجز جديد للتأكيد',
                    ),
            ),
          ],
        ),
        if (store.canViewFinance) ...[
          const SizedBox(height: 12),
          WeeklyRevenueChart(points: store.computeWeeklyRevenue()),
        ],
        const SizedBox(height: 16),
        SectionHeader(
          title: 'جدول اليوم والحالات',
          trailing: FilledButton.icon(
            onPressed: () => openBookingSheet(context, store),
            icon: const Icon(Icons.add, size: 17),
            label: const Text('حجز جديد', style: TextStyle(fontSize: 12)),
          ),
        ),
        const SizedBox(height: 10),
        if (todayList.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Center(child: Text('لا توجد مواعيد مسجلة اليوم بعد')),
            ),
          )
        else
          ...todayList.map((a) {
            final p = store.findPatientById(a.patientId);
            final d = store.getDoctorById(a.doctorId);
            AppointmentStatus? nextStatus;
            String? nextLabel;
            switch (a.status) {
              case AppointmentStatus.pending:
                nextStatus = AppointmentStatus.confirmed;
                nextLabel = 'تأكيد';
              case AppointmentStatus.confirmed:
                nextStatus = AppointmentStatus.arrived;
                nextLabel = 'تسجيل وصول';
              case AppointmentStatus.arrived:
                nextStatus = AppointmentStatus.inChair;
                nextLabel = 'دخول الكشف';
              case AppointmentStatus.inChair:
                if (store.canEditMedical) {
                  nextStatus = AppointmentStatus.completed;
                  nextLabel = 'إنهاء الكشف';
                }
              case AppointmentStatus.completed:
              case AppointmentStatus.cancelled:
                break;
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p?.name ?? 'مريض', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                Text('${a.serviceName} • ${a.time} • ${d.name}',
                                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          StatusPill(label: a.status.label, color: a.status.color),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (nextStatus != null) ...[
                            Expanded(
                              child: FilledButton(
                                onPressed: () {
                                  store.updateAppointmentStatus(a.id, nextStatus!);
                                  showSnack(context, 'تم تحديث الحالة: ${nextStatus.label}');
                                },
                                child: Text(nextLabel!),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          if (p != null)
                            FilledButton.tonal(
                              onPressed: () {
                                store.setSelectedDoctorPatient(p.id);
                                store.setTab(1);
                              },
                              child: const Text('الملف'),
                            ),
                          if (a.status != AppointmentStatus.completed && a.status != AppointmentStatus.cancelled) ...[
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'إلغاء',
                              color: AppTheme.errorRed,
                              onPressed: () => store.updateAppointmentStatus(a.id, AppointmentStatus.cancelled),
                              icon: const Icon(Icons.cancel_outlined),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        if (pendingList.isNotEmpty) ...[
          const SizedBox(height: 10),
          SectionHeader(title: 'حجوزات قادمة تنتظر التأكيد (${pendingList.length})'),
          const SizedBox(height: 8),
          ...pendingList.map((a) {
            final p = store.findPatientById(a.patientId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text('${p?.name ?? 'مريض'} — ${a.serviceName}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  subtitle: Text('${a.date} • ${a.time}'),
                  trailing: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.successGreen),
                    onPressed: () {
                      store.updateAppointmentStatus(a.id, AppointmentStatus.confirmed);
                      showSnack(context, 'تم تأكيد الحجز');
                    },
                    child: const Text('تأكيد'),
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class DoctorPatientsTab extends StatelessWidget {
  const DoctorPatientsTab({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final q = store.patientSearch.trim().toLowerCase();
    final filtered = store.patients
        .where((p) => q.isEmpty || p.name.toLowerCase().contains(q) || p.phone.contains(q))
        .toList();
    final selected = store.selectedDoctorPatient;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: store.setPatientSearch,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'ابحث بالاسم أو الهاتف...',
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => openAddPatientSheet(context, store),
              icon: const Icon(Icons.person_add_outlined, size: 18),
              label: const Text('مريض'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (store.patients.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  const Text('لا يوجد مرضى مسجلون بعد', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text('اضغط على زر «+ مريض» لإضافة أول ملف مريض.',
                      style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          )
        else ...[
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final p = filtered[idx];
                return ChoiceChip(
                  label: Text(p.name),
                  selected: p.id == selected?.id,
                  onSelected: (_) => store.setSelectedDoctorPatient(p.id),
                );
              },
            ),
          ),
          if (selected != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(selected.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                              Text(
                                '${selected.phone}${selected.age > 0 ? ' • ${selected.age} سنة' : ''} • فصيلة ${selected.bloodType}',
                                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'محادثة المريض',
                          onPressed: () => openChatSheet(context, store, selected.id),
                          icon: const Icon(Icons.chat_outlined),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ...selected.allergies.map((a) => StatusPill(label: 'حساسية: $a', color: a == 'لا توجد' ? AppTheme.primaryTeal : AppTheme.errorRed)),
                        ...selected.conditions.map((c) => StatusPill(label: c, color: AppTheme.infoBlue)),
                      ],
                    ),
                    if (store.canEditMedical) ...[
                      const SizedBox(height: 10),
                      Builder(
                        builder: (ctx) {
                          final due = store.patientTotalDue(selected.id);
                          final paid = store.patientTotalPaid(selected.id);
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: (due > 0 ? AppTheme.warningAmber : AppTheme.successGreen).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('دفع: ${formatMoney(paid)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.successGreen)),
                                Text(
                                  due > 0 ? 'عليه: ${formatMoney(due)}' : 'الحساب خالص',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: due > 0 ? AppTheme.errorRed : AppTheme.successGreen),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonal(
                              onPressed: () => openAddRxSheet(context, store, selected),
                              child: const Text('+ روشتة', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: FilledButton(
                              onPressed: () => openAddInvoiceSheet(context, store, prePatientId: selected.id),
                              child: const Text('+ فاتورة', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => openPatientAccountLedgerSheet(context, store, selected),
                              icon: const Icon(Icons.receipt_long_outlined, size: 16),
                              label: const Text('كشف الحساب', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                          if (store.patientTotalDue(selected.id) > 0) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: () => openDeductPatientPaymentSheet(context, store, selected),
                                icon: const Icon(Icons.payments_outlined, size: 16),
                                label: const Text('تنزيل دفعة', style: TextStyle(fontSize: 12)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            DentalChartWidget(
              patient: selected,
              editable: store.canEditMedical,
              onToothTap: (toothNum) => openToothSheet(context, store, selected, toothNum, store.canEditMedical),
            ),
            const SizedBox(height: 14),
            SectionHeader(title: 'الروشتات المسجلة (${selected.prescriptions.length})'),
            const SizedBox(height: 8),
            if (selected.prescriptions.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(16), child: Center(child: Text('لا توجد روشتات بعد'))))
            else
              ...selected.prescriptions.map((rx) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(rx.medication, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        subtitle: Text('${rx.dose} • ${rx.duration}\n${rx.doctorName} • ${rx.date}'),
                        isThreeLine: true,
                      ),
                    ),
                  )),
          ],
        ],
      ],
    );
  }
}

class DoctorFinanceTab extends StatelessWidget {
  const DoctorFinanceTab({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final totalBilled = store.invoices.fold<int>(0, (s, i) => s + i.total);
    final totalPaid = store.invoices.fold<int>(0, (s, i) => s + i.paid);
    final totalDue = (totalBilled - totalPaid).clamp(0, totalBilled);

    final byMethod = <String, int>{};
    for (final inv in store.invoices) {
      byMethod[inv.method] = (byMethod[inv.method] ?? 0) + inv.paid;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('المالية والفواتير', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            FilledButton.icon(
              onPressed: () => openAddInvoiceSheet(context, store, prePatientId: store.selectedDoctorPatientId),
              icon: const Icon(Icons.add, size: 17),
              label: const Text('فاتورة'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: StatCard(title: 'الفواتير', value: formatMoney(totalBilled))),
            const SizedBox(width: 6),
            Expanded(child: StatCard(title: 'المحصل', value: formatMoney(totalPaid), valueColor: AppTheme.successGreen)),
            const SizedBox(width: 6),
            Expanded(child: StatCard(title: 'آجل', value: formatMoney(totalDue), valueColor: AppTheme.warningAmber)),
          ],
        ),
        if (byMethod.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('توزيع التحصيل حسب طريقة الدفع', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 10),
                  ...byMethod.entries.map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            SizedBox(width: 84, child: Text(e.key, style: const TextStyle(fontSize: 12))),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: totalPaid > 0 ? e.value / totalPaid : 0,
                                  minHeight: 8,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(formatMoney(e.value), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (store.invoices.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('لا توجد فواتير مسجلة بعد')),
            ),
          )
        else
          ...store.invoices.reversed.map((inv) {
            final p = store.findPatientById(inv.patientId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${p?.name ?? 'مريض'} • #${inv.id}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                              Text('${inv.date} • ${inv.method}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                            ],
                          ),
                          StatusPill(
                            label: inv.isPaid ? 'مكتمل' : 'متبقي ${formatMoney(inv.remaining)}',
                            color: inv.isPaid ? AppTheme.successGreen : AppTheme.warningAmber,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('الإجمالي: ${formatMoney(inv.total)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                          Row(
                            children: [
                              FilledButton.tonal(
                                onPressed: () => openReceiptSheet(context, store, inv),
                                child: const Text('إيصال', style: TextStyle(fontSize: 12)),
                              ),
                              if (!inv.isPaid) ...[
                                const SizedBox(width: 6),
                                FilledButton(
                                  onPressed: () => openPaySheet(context, store, inv),
                                  child: const Text('تحصيل', style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class DoctorInventoryTab extends StatelessWidget {
  const DoctorInventoryTab({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final lowCount = store.inventory.where((i) => i.isLow).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('المخزون والمستلزمات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text(
                  store.inventory.isEmpty
                      ? 'أضف مستلزمات العيادة لمتابعتها'
                      : (lowCount > 0 ? 'يوجد $lowCount أصناف قاربت على النفاد' : 'كل الأصناف بكمية آمنة'),
                  style: TextStyle(fontSize: 12, color: lowCount > 0 ? AppTheme.warningAmber : Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: () => openAddInventorySheet(context, store),
              icon: const Icon(Icons.add, size: 17),
              label: const Text('صنف'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (store.inventory.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('المخزون فارغ حالياً — اضغط «+ صنف» للإضافة')),
            ),
          )
        else
          ...store.inventory.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: item.isLow ? AppTheme.warningAmber : Theme.of(context).dividerColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                              Text(
                                '${item.isLow ? 'نقص مخزون • ' : ''}الحد الأدنى: ${item.minQty} ${item.unit}',
                                style: TextStyle(fontSize: 12, color: item.isLow ? AppTheme.warningAmber : Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: () => store.adjustStock(item.id, -1),
                          icon: const Icon(Icons.remove, size: 18),
                        ),
                        SizedBox(
                          width: 34,
                          child: Center(
                            child: Text('${item.qty}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          ),
                        ),
                        IconButton.filled(
                          onPressed: () => store.adjustStock(item.id, 1),
                          icon: const Icon(Icons.add, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
      ],
    );
  }
}

class DoctorClinicTab extends StatelessWidget {
  const DoctorClinicTab({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Clinic Info Card
        Card(
          child: ListTile(
            leading: Icon(Icons.location_on_outlined, color: Theme.of(context).colorScheme.primary),
            title: Text(store.clinicName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            subtitle: Text(
              '${store.clinicAddress}\nالمواعيد: ${store.clinicHours}${store.clinicPhone.isNotEmpty ? '\nهاتف: ${store.clinicPhone}' : ''}',
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
            isThreeLine: true,
            trailing: store.canManageClinic
                ? IconButton(
                    tooltip: 'تعديل رقم الهاتف والمواعيد',
                    onPressed: () => openClinicInfoSheet(context, store),
                    icon: const Icon(Icons.edit_outlined),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 14),

        // Staff List
        const SectionHeader(title: 'الفريق الطبي والتمريض'),
        const SizedBox(height: 8),
        ...store.staff.map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text(s.initials)),
                  title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: Text(s.title),
                  trailing: store.canManageClinic && s.role == UserRole.doctor
                      ? ActionChip(
                          label: Text(s.available ? 'متاح' : 'إجازة'),
                          backgroundColor: (s.available ? AppTheme.successGreen : Colors.grey).withValues(alpha: 0.16),
                          onPressed: () {
                            store.toggleDoctorAvailability(s.id);
                            showSnack(context, '${s.name}: ${s.available ? 'متاح' : 'إجازة'}');
                          },
                        )
                      : StatusPill(
                          label: s.role == UserRole.doctor ? 'طبيب' : 'تمريض',
                          color: s.role == UserRole.doctor ? AppTheme.primaryTeal : AppTheme.infoBlue,
                        ),
                ),
              ),
            )),
        const SizedBox(height: 14),

        // Services (Doctor can add/edit, Nurse read-only)
        SectionHeader(
          title: 'الخدمات والأسعار (${store.services.length})',
          trailing: store.canManageClinic
              ? FilledButton.tonalIcon(
                  onPressed: () => openAddServiceSheet(context, store),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('إضافة خدمة', style: TextStyle(fontSize: 12)),
                )
              : null,
        ),
        const SizedBox(height: 8),
        if (store.services.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: Text('لم تتم إضافة خدمات بأسعار ثابتة بعد')),
            ),
          )
        else
          ...store.services.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    onTap: store.canManageClinic ? () => openEditServicePriceSheet(context, store, s) : null,
                    title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    subtitle: Text('${s.category} • ${s.duration}'),
                    trailing: Text(formatMoney(s.price), style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.primaryTeal)),
                  ),
                ),
              )),
        const SizedBox(height: 14),

        // Data Backup & Security
        const SectionHeader(title: 'النسخ الاحتياطي والأمان'),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.backup_outlined, color: AppTheme.successGreen),
                title: const Text('النسخ الاحتياطي واستعادة البيانات', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                subtitle: Text('النسخ المحفوظة: ${store.backups.length} • حفظ تلقائي مفعل'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => openBackupManagerSheet(context, store),
              ),
              if (store.isOwnerDoctor) ...[
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.lock_person_outlined, color: AppTheme.crownIndigo),
                  title: const Text('مرتبات الممرضين (سري لك فقط)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: Text('المصروف: ${formatMoney(store.totalNurseSalariesPaid)} • المتبقي: ${formatMoney(store.totalNurseSalariesDue)}'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => store.setTab(2),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.password_outlined, color: AppTheme.primaryTeal),
                  title: const Text('تغيير كلمات المرور', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: const Text('للدكاترة والممرض/ة (حصري لمدير العيادة)'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => openChangePasswordsSheet(context, store),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined, color: AppTheme.errorRed),
                  title: const Text('مسح كل السجلات والبدء من جديد', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppTheme.errorRed)),
                  subtitle: const Text('يأخذ نسخة احتياطية تلقائية قبل المسح'),
                  trailing: const Icon(Icons.chevron_left, color: AppTheme.errorRed),
                  onTap: () => openClearDataConfirmSheet(context, store),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.errorRed,
            side: const BorderSide(color: AppTheme.errorRed),
          ),
          onPressed: store.logout,
          icon: const Icon(Icons.logout),
          label: const Text('تسجيل الخروج'),
        ),
      ],
    );
  }
}
