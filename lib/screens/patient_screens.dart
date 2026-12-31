import 'package:material_ui/material_ui.dart';
import '../models/clinic_models.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/modals.dart';

class PatientHomeTab extends StatelessWidget {
  const PatientHomeTab({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final p = store.currentPatient;
    final upcoming = store.appointments
        .where((a) =>
            a.patientId == p.id &&
            (a.status == AppointmentStatus.pending ||
                a.status == AppointmentStatus.confirmed ||
                a.status == AppointmentStatus.arrived ||
                a.status == AppointmentStatus.inChair))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final nextAppt = upcoming.isNotEmpty ? upcoming.first : null;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (nextAppt != null) ...[
          () {
            final doc = store.getDoctor(nextAppt.doctorId);
            final svc = store.getService(nextAppt.serviceId);
            final br = store.getBranch(nextAppt.branchId);
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('موعدك القادم', style: TextStyle(color: theme.colorScheme.onPrimary.withValues(alpha: 0.85), fontSize: 12)),
                          const SizedBox(height: 2),
                          Text(svc.name, style: TextStyle(color: theme.colorScheme.onPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(nextAppt.status.label, style: TextStyle(color: theme.colorScheme.onPrimary, fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        foregroundColor: theme.colorScheme.onPrimary,
                        child: Text(doc.initials, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(doc.name, style: TextStyle(color: theme.colorScheme.onPrimary, fontWeight: FontWeight.w700)),
                            Text('${nextAppt.date} • ${nextAppt.time} • ${br.name}', style: TextStyle(color: theme.colorScheme.onPrimary.withValues(alpha: 0.9), fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.colorScheme.onPrimary,
                            side: BorderSide(color: theme.colorScheme.onPrimary.withValues(alpha: 0.5)),
                          ),
                          onPressed: () => openRescheduleSheet(context, store, nextAppt),
                          child: const Text('تغيير الموعد'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.colorScheme.surface,
                            foregroundColor: theme.colorScheme.onSurface,
                          ),
                          onPressed: () => store.setTab(1),
                          child: const Text('كل المواعيد'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }(),
        ] else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text('مفيش مواعيد قادمة حالياً', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('احجز كشفك الدوري في أقل من دقيقة', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12.5)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => openBookingSheet(context, store),
                    child: const Text('احجز موعد الآن'),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),

        // Quick Actions
        Row(
          children: [
            _QuickAction(icon: Icons.calendar_month, label: 'احجز', color: AppTheme.primaryTeal, onTap: () => openBookingSheet(context, store)),
            const SizedBox(width: 8),
            _QuickAction(icon: Icons.medical_information_outlined, label: 'الأسنان', color: AppTheme.infoBlue, onTap: () => store.setTab(2)),
            const SizedBox(width: 8),
            _QuickAction(icon: Icons.chat_bubble_outline, label: 'استشارة', color: AppTheme.successGreen, onTap: () => openChatSheet(context, store)),
            const SizedBox(width: 8),
            _QuickAction(icon: Icons.emergency_outlined, label: 'طوارئ', color: AppTheme.errorRed, onTap: () => openEmergencySheet(context, store)),
          ],
        ),
        const SizedBox(height: 14),

        // Loyalty Card
        Card(
          child: ListTile(
            onTap: () => openOffersSheet(context, store),
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppTheme.warningAmber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.card_giftcard, color: AppTheme.warningAmber),
            ),
            title: Text('معاك ${p.points} نقطة ولاء', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
            subtitle: const Text('استبدلها بخصومات تصل لـ 500 ج.م', style: TextStyle(fontSize: 12)),
            trailing: Text('العروض', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(height: 18),

        // Doctors Horizontal List
        SectionHeader(
          title: 'أطباء العيادة',
          trailing: Text('${store.doctors.length} أطباء', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 158,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: store.doctors.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, idx) {
              final d = store.doctors[idx];
              return SizedBox(
                width: 220,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(child: Text(d.initials, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                  Text(d.specialty, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurfaceVariant)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.star, size: 15, color: AppTheme.warningAmber),
                                const SizedBox(width: 3),
                                Text('${d.rating}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                              ],
                            ),
                            Text(
                              d.available ? 'متاح اليوم' : 'إجازة',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: d.available ? AppTheme.successGreen : theme.colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonal(
                            onPressed: () => openBookingSheet(context, store, preDoctorId: d.id),
                            child: Text('احجز • ${d.nextSlot}', style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        // Services & Prices
        const SectionHeader(title: 'الخدمات والأسعار'),
        const SizedBox(height: 10),
        ...store.services.take(6).map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            Text('${s.category} • ${s.duration}', style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      Text(formatMoney(s.price), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(0, 34),
                        ),
                        onPressed: () => openBookingSheet(context, store, preServiceId: s.id),
                        child: const Text('حجز', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ),
            )),
        const SizedBox(height: 12),

        // Branches
        const SectionHeader(title: 'فروعنا'),
        const SizedBox(height: 10),
        ...store.branches.map((b) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: Icon(Icons.location_on_outlined, color: theme.colorScheme.primary),
                  title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: Text('${b.address}\nالمواعيد: ${b.hours}', style: const TextStyle(fontSize: 12)),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.phone_outlined),
                    onPressed: () => showSnack(context, 'اتصال بـ ${b.name}: ${b.phone}'),
                  ),
                ),
              ),
            )),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(height: 6),
                Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PatientAppointmentsTab extends StatelessWidget {
  const PatientAppointmentsTab({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final p = store.currentPatient;
    final list = store.appointments.where((a) {
      if (a.patientId != p.id) return false;
      if (store.apptFilter == 'upcoming') {
        return a.status == AppointmentStatus.pending ||
            a.status == AppointmentStatus.confirmed ||
            a.status == AppointmentStatus.arrived ||
            a.status == AppointmentStatus.inChair;
      }
      if (store.apptFilter == 'completed') return a.status == AppointmentStatus.completed;
      return a.status == AppointmentStatus.cancelled;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('مواعيدي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            FilledButton.icon(
              onPressed: () => openBookingSheet(context, store),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('حجز موعد'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'upcoming', label: Text('القادمة')),
            ButtonSegment(value: 'completed', label: Text('السابقة')),
            ButtonSegment(value: 'cancelled', label: Text('الملغاة')),
          ],
          selected: {store.apptFilter},
          onSelectionChanged: (v) => store.setApptFilter(v.first),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Center(child: Text('لا توجد مواعيد في هذه القائمة')),
            ),
          )
        else
          ...list.map((a) {
            final d = store.getDoctor(a.doctorId);
            final s = store.getService(a.serviceId);
            final b = store.getBranch(a.branchId);
            final editable = a.status == AppointmentStatus.pending || a.status == AppointmentStatus.confirmed;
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
                                Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                Text('${d.name} • ${b.name}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          StatusPill(label: a.status.label, color: a.status.color),
                        ],
                      ),
                      const Divider(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${a.date} • ${a.time}', style: const TextStyle(fontSize: 12.5)),
                          Text(formatMoney(s.price), style: const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                      if (a.note.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(a.note, style: const TextStyle(fontSize: 12)),
                        ),
                      ],
                      if (editable) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  store.toggleAppointmentReminder(a.id);
                                  showSnack(context, a.remind ? 'تم تفعيل التذكير' : 'تم إيقاف التذكير');
                                },
                                child: Text(a.remind ? 'التذكير مفعل' : 'تذكير', style: const TextStyle(fontSize: 12)),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: FilledButton.tonal(
                                onPressed: () => openRescheduleSheet(context, store, a),
                                child: const Text('تأجيل', style: TextStyle(fontSize: 12)),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed.withValues(alpha: 0.14), foregroundColor: AppTheme.errorRed),
                                onPressed: () {
                                  store.updateAppointmentStatus(a.id, AppointmentStatus.cancelled);
                                  showSnack(context, 'تم إلغاء الموعد', isError: true);
                                },
                                child: const Text('إلغاء', style: TextStyle(fontSize: 12)),
                              ),
                            ),
                          ],
                        ),
                      ],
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

class PatientRecordTab extends StatelessWidget {
  const PatientRecordTab({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final p = store.currentPatient;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      Text('العمر: ${p.age} • فصيلة الدم: ${p.bloodType}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 4,
                  children: p.allergies
                      .map((a) => StatusPill(label: 'حساسية: $a', color: a == 'لا توجد' ? AppTheme.primaryTeal : AppTheme.errorRed))
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        DentalChartWidget(
          patient: p,
          editable: false,
          onToothTap: (toothNum) => openToothSheet(context, store, p, toothNum, false),
        ),
        const SizedBox(height: 16),
        SectionHeader(title: 'الروشتات والأدوية (${p.prescriptions.length})'),
        const SizedBox(height: 8),
        if (p.prescriptions.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(16), child: Center(child: Text('لا توجد روشتات مسجلة'))))
        else
          ...p.prescriptions.map((rx) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.medication_outlined, color: AppTheme.primaryTeal),
                    title: Text(rx.medication, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    subtitle: Text('${rx.dose} • ${rx.duration}\n${rx.doctorName} • ${rx.date}'),
                    isThreeLine: true,
                  ),
                ),
              )),
        const SizedBox(height: 14),
        SectionHeader(title: 'الأشعة والتقارير (${p.xrays.length})'),
        const SizedBox(height: 8),
        if (p.xrays.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(16), child: Center(child: Text('لا توجد أشعة مرفوعة'))))
        else
          ...p.xrays.map((xr) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    onTap: () => openXraySheet(context, xr),
                    leading: const Icon(Icons.image_outlined, color: AppTheme.infoBlue),
                    title: Text(xr.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    subtitle: Text('${xr.doctorName} • ${xr.date}'),
                    trailing: const Text('عرض', style: TextStyle(color: AppTheme.primaryTeal, fontWeight: FontWeight.w700)),
                  ),
                ),
              )),
      ],
    );
  }
}

class PatientBillingTab extends StatelessWidget {
  const PatientBillingTab({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final p = store.currentPatient;
    final invs = store.invoices.where((i) => i.patientId == p.id).toList();
    final total = invs.fold<int>(0, (s, i) => s + i.total);
    final paid = invs.fold<int>(0, (s, i) => s + i.paid);
    final due = (total - paid).clamp(0, total);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ملخص الحساب', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _MiniMoney(label: 'الإجمالي', value: formatMoney(total))),
                    const SizedBox(width: 6),
                    Expanded(child: _MiniMoney(label: 'المدفوع', value: formatMoney(paid), color: AppTheme.successGreen)),
                    const SizedBox(width: 6),
                    Expanded(child: _MiniMoney(label: 'المتبقي', value: formatMoney(due), color: due > 0 ? AppTheme.warningAmber : null)),
                  ],
                ),
                if (total > 0) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: paid / total,
                      minHeight: 8,
                      color: AppTheme.successGreen,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const SectionHeader(title: 'الفواتير والإيصالات'),
        const SizedBox(height: 8),
        ...invs.map((inv) => Padding(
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
                              Text('#${inv.id}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text('${inv.date} • ${inv.method}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                            ],
                          ),
                          StatusPill(
                            label: inv.isPaid ? 'مدفوعة' : 'متبقي ${formatMoney(inv.remaining)}',
                            color: inv.isPaid ? AppTheme.successGreen : AppTheme.warningAmber,
                          ),
                        ],
                      ),
                      const Divider(height: 18),
                      ...inv.items.map((it) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [Text(it.name, style: const TextStyle(fontSize: 12.5)), Text(formatMoney(it.price), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5))],
                            ),
                          )),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonal(
                              onPressed: () => openReceiptSheet(context, store, inv),
                              child: const Text('الإيصال'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: inv.isPaid
                                ? const Center(child: Text('✓ تم السداد', style: TextStyle(color: AppTheme.successGreen, fontWeight: FontWeight.w700)))
                                : FilledButton(
                                    onPressed: () => openPaySheet(context, store, inv),
                                    child: const Text('ادفع الآن'),
                                  ),
                          ),
                        ],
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

class _MiniMoney extends StatelessWidget {
  const _MiniMoney({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: (color ?? Theme.of(context).colorScheme.primary).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: color ?? Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 3),
          Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

class PatientMoreTab extends StatelessWidget {
  const PatientMoreTab({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final p = store.currentPatient;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              child: Text(p.name.substring(0, 1), style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(p.phone),
            trailing: StatusPill(label: '${p.points} نقطة', color: AppTheme.warningAmber),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.chat_outlined, color: AppTheme.successGreen),
                title: const Text('المحادثة المباشرة مع العيادة', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => openChatSheet(context, store),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.card_giftcard, color: AppTheme.warningAmber),
                title: const Text('نقاط الولاء والعروض', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => openOffersSheet(context, store),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.emergency_outlined, color: AppTheme.errorRed),
                title: const Text('دليل الطوارئ وحجز حالة عاجلة', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => openEmergencySheet(context, store),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.notifications_outlined, color: AppTheme.infoBlue),
                title: const Text('الإشعارات والتذكيرات', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => openNotificationsSheet(context, store),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('تبديل حساب المريض (للتجربة)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: store.patients.map((pt) {
                    return ChoiceChip(
                      label: Text(pt.name.split(' ').first),
                      selected: pt.id == store.currentPatientId,
                      onSelected: (_) {
                        store.setCurrentPatient(pt.id);
                        showSnack(context, 'عرض حساب: ${pt.name}');
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () => store.switchRole(UserRole.doctor),
          icon: const Icon(Icons.admin_panel_settings_outlined),
          label: const Text('الانتقال إلى لوحة الدكتور والإدارة'),
        ),
      ],
    );
  }
}
