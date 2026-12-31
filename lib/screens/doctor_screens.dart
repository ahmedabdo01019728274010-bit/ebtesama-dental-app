import 'package:material_ui/material_ui.dart';
import '../models/clinic_models.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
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
              child: StatCard(
                title: 'إيراد اليوم',
                value: formatMoney(paidToday),
                valueColor: AppTheme.successGreen,
                subtitle: '${pendingList.length} بانتظار التأكيد',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        WeeklyRevenueChart(points: store.weeklyRevenue),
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
          const Card(child: Padding(padding: EdgeInsets.all(20), child: Center(child: Text('لا توجد مواعيد اليوم'))))
        else
          ...todayList.map((a) {
            final p = store.getPatient(a.patientId);
            final d = store.getDoctor(a.doctorId);
            final s = store.getService(a.serviceId);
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
                nextStatus = AppointmentStatus.completed;
                nextLabel = 'إنهاء الكشف';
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
                                Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                Text('${s.name} • ${a.time} • ${d.name}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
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
            final p = store.getPatient(a.patientId);
            final s = store.getService(a.serviceId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text('${p.name} — ${s.name}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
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
        const SizedBox(height: 10),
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
                selected: p.id == selected.id,
                onSelected: (_) => store.setSelectedDoctorPatient(p.id),
              );
            },
          ),
        ),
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
                          Text('${selected.age} سنة • فصيلة ${selected.bloodType} • آخر زيارة ${selected.lastVisit}',
                              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    StatusPill(label: '${selected.points} نقطة', color: AppTheme.warningAmber),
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
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () => openAddRxSheet(context, store, selected),
                        child: const Text('+ إضافة روشتة'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => openAddInvoiceSheet(context, store, selected.id),
                        child: const Text('+ إنشاء فاتورة'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        DentalChartWidget(
          patient: selected,
          editable: true,
          onToothTap: (toothNum) => openToothSheet(context, store, selected, toothNum, true),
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
                    subtitle: Text('${rx.dose} • ${rx.duration}'),
                  ),
                ),
              )),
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
              onPressed: () => openAddInvoiceSheet(context, store, store.selectedDoctorPatientId),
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
        const SizedBox(height: 12),
        ...store.invoices.reversed.map((inv) {
          final p = store.getPatient(inv.patientId);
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
                            Text('${p.name} • #${inv.id}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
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
                  lowCount > 0 ? 'يوجد $lowCount أصناف قاربت على النفاد' : 'كل الأصناف بكمية آمنة',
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
        const SectionHeader(title: 'الفريق الطبي'),
        const SizedBox(height: 8),
        ...store.doctors.map((d) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text(d.initials)),
                  title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: Text('${d.specialty} • ${d.experience}'),
                  trailing: ActionChip(
                    label: Text(d.available ? 'متاح' : 'إجازة'),
                    backgroundColor: (d.available ? AppTheme.successGreen : Colors.grey).withValues(alpha: 0.16),
                    onPressed: () {
                      store.toggleDoctorAvailability(d.id);
                      showSnack(context, '${d.name}: ${d.available ? 'متاح' : 'إجازة'}');
                    },
                  ),
                ),
              ),
            )),
        const SizedBox(height: 14),
        const SectionHeader(title: 'قائمة الأسعار (اضغط للتعديل)'),
        const SizedBox(height: 8),
        ...store.services.map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  onTap: () => openEditServicePriceSheet(context, store, s),
                  title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  subtitle: Text('${s.category} • ${s.duration}'),
                  trailing: Text(formatMoney(s.price), style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.primaryTeal)),
                ),
              ),
            )),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () => openBackupDialog(context, store),
                icon: const Icon(Icons.download_outlined),
                label: const Text('نسخة JSON'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => store.switchRole(UserRole.patient),
                icon: const Icon(Icons.person_outline),
                label: const Text('حساب المريض'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
