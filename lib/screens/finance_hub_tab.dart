import 'package:material_ui/material_ui.dart';
import '../models/clinic_models.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/management_modals.dart';
import '../widgets/modals.dart';

class FinanceHubTab extends StatefulWidget {
  const FinanceHubTab({super.key, required this.store});
  final ClinicStore store;

  @override
  State<FinanceHubTab> createState() => _FinanceHubTabState();
}

class _FinanceHubTabState extends State<FinanceHubTab> {
  String _section = 'summary';
  String _debtFilter = 'owing'; // 'owing' | 'all' | 'paid'
  String _patientQuery = '';
  String _expenseFilter = 'الكل';

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    // Enforce: salaries section is ONLY accessible by Dr. Ahmed Abdelhafiz (d1)
    if (_section == 'salaries' && !store.canViewSalaries) {
      _section = 'summary';
    }

    final sections = <(String, String, IconData)>[
      ('summary', 'ملخص', Icons.analytics_outlined),
      ('patients', 'المرضى', Icons.people_outline),
      ('labs', 'المعامل', Icons.biotech_outlined),
      ('supplies', 'المستلزمات', Icons.medical_services_outlined),
      ('expenses', 'مصاريف', Icons.coffee_outlined),
      if (store.canViewSalaries) ('salaries', 'المرتبات', Icons.lock_person_outlined),
    ];

    return Column(
      children: [
        // Horizontal Section Strip
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.35))),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: sections.map((sec) {
                final active = _section == sec.$1;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    avatar: Icon(
                      sec.$3,
                      size: 16,
                      color: active ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.primary,
                    ),
                    label: Text(sec.$2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    selected: active,
                    selectedColor: Theme.of(context).colorScheme.primary,
                    labelStyle: TextStyle(
                      color: active ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.onSurface,
                    ),
                    onSelected: (_) => setState(() => _section = sec.$1),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          child: switch (_section) {
            'patients' => _buildPatientsBalances(store),
            'labs' => _buildLabsSection(store),
            'supplies' => _buildSuppliesSection(store),
            'expenses' => _buildExpensesSection(store),
            'salaries' when store.canViewSalaries => _buildSalariesSection(store),
            _ => _buildSummary(store),
          },
        ),
      ],
    );
  }

  // ==================== 1) SUMMARY / PROFIT & LOSS ====================

  Widget _buildSummary(ClinicStore store) {
    final profit = store.netCashProfit;
    final totalOwedToUs = store.totalPatientsDue;
    final totalWeOwe = store.totalLabsDue + store.totalSupplyPurchasesDue + (store.canViewSalaries ? store.totalNurseSalariesDue : 0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero Net Profit Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: profit >= 0 ? Theme.of(context).colorScheme.primary : AppTheme.errorRed,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                store.canViewSalaries ? 'صافي الربح الفعلي (شامل المرتبات)' : 'صافي الدخل (بعد المعامل والمصاريف)',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              Text(
                formatMoney(profit),
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _HeroMiniStat(label: 'الإيراد المحصل', value: formatMoney(store.totalRevenuePaid)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _HeroMiniStat(label: 'إجمالي المصروفات', value: formatMoney(store.totalExpensesPaid)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Smart Balances Row
        Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => setState(() {
                  _section = 'patients';
                  _debtFilter = 'owing';
                }),
                child: StatCard(
                  title: 'لنا عند المرضى',
                  value: formatMoney(totalOwedToUs),
                  valueColor: totalOwedToUs > 0 ? AppTheme.warningAmber : AppTheme.successGreen,
                  subtitle: '${store.debtorPatients.length} مريض عليه فلوس',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                title: 'علينا (معامل وموردين)',
                value: formatMoney(totalWeOwe),
                valueColor: totalWeOwe > 0 ? AppTheme.errorRed : AppTheme.successGreen,
                subtitle: 'اضغط على القسم للتفاصيل',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Breakdown Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('تفصيل المصروفات المدفوعة', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                const SizedBox(height: 10),
                _BreakdownRow(label: 'معامل الأسنان', amount: store.totalLabsPaid, due: store.totalLabsDue, color: AppTheme.infoBlue, onTap: () => setState(() => _section = 'labs')),
                const Divider(height: 16),
                _BreakdownRow(label: 'مستلزمات الأسنان', amount: store.totalSupplyPurchasesPaid, due: store.totalSupplyPurchasesDue, color: AppTheme.primaryTeal, onTap: () => setState(() => _section = 'supplies')),
                const Divider(height: 16),
                _BreakdownRow(label: 'مشتريات خارجية (قهوة، صابون...)', amount: store.totalExternalExpenses, due: 0, color: AppTheme.warningAmber, onTap: () => setState(() => _section = 'expenses')),
                if (store.canViewSalaries) ...[
                  const Divider(height: 16),
                  _BreakdownRow(
                    label: 'مرتبات الممرضين (سري لك فقط)',
                    amount: store.totalNurseSalariesPaid,
                    due: store.totalNurseSalariesDue,
                    color: AppTheme.crownIndigo,
                    onTap: () => setState(() => _section = 'salaries'),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Quick Add Actions
        const SectionHeader(title: 'إضافة سريعة'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () => openAddInvoiceSheet(context, store, prePatientId: store.selectedDoctorPatientId),
              icon: const Icon(Icons.receipt_long, size: 17),
              label: const Text('فاتورة مريض'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => openAddLabOrderSheet(context, store),
              icon: const Icon(Icons.biotech, size: 17),
              label: const Text('شغل معمل'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => openAddSupplyPurchaseSheet(context, store),
              icon: const Icon(Icons.shopping_bag_outlined, size: 17),
              label: const Text('مستلزمات'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => openAddExpenseSheet(context, store),
              icon: const Icon(Icons.coffee_outlined, size: 17),
              label: const Text('مصروف خارجي'),
            ),
            if (store.canViewSalaries)
              FilledButton.tonalIcon(
                onPressed: () => openAddSalarySheet(context, store),
                icon: const Icon(Icons.lock_person_outlined, size: 17),
                label: const Text('راتب ممرض'),
              ),
          ],
        ),
      ],
    );
  }

  // ==================== 2) PATIENTS BALANCES & INVOICES ====================

  Widget _buildPatientsBalances(ClinicStore store) {
    final q = _patientQuery.trim().toLowerCase();
    final list = store.patients.where((p) {
      if (q.isNotEmpty && !p.name.toLowerCase().contains(q) && !p.phone.contains(q)) return false;
      final due = store.patientTotalDue(p.id);
      if (_debtFilter == 'owing') return due > 0;
      if (_debtFilter == 'paid') return due == 0 && store.patientTotalBilled(p.id) > 0;
      return true;
    }).toList()
      ..sort((a, b) => store.patientTotalDue(b.id).compareTo(store.patientTotalDue(a.id)));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('فواتير ومديونيات المرضى', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            FilledButton.icon(
              onPressed: () => openAddInvoiceSheet(context, store, prePatientId: store.selectedDoctorPatientId),
              icon: const Icon(Icons.add, size: 17),
              label: const Text('فاتورة'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          onChanged: (v) => setState(() => _patientQuery = v),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'ابحث باسم المريض أو الهاتف...',
          ),
        ),
        const SizedBox(height: 10),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: 'owing', label: Text('عليه فلوس (${store.debtorPatients.length})')),
            const ButtonSegment(value: 'all', label: Text('الكل')),
            const ButtonSegment(value: 'paid', label: Text('خالص')),
          ],
          selected: {_debtFilter},
          onSelectionChanged: (v) => setState(() => _debtFilter = v.first),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  _debtFilter == 'owing' ? 'ممتاز! مفيش مرضى عليهم مبالغ متبقية 🎉' : 'لا توجد سجلات مطابقة',
                ),
              ),
            ),
          )
        else
          ...list.map((p) {
            final billed = store.patientTotalBilled(p.id);
            final paid = store.patientTotalPaid(p.id);
            final due = store.patientTotalDue(p.id);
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
                                Text(p.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                                Text(p.phone, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          StatusPill(
                            label: due > 0 ? 'عليه ${formatMoney(due)}' : (billed > 0 ? 'خالص' : 'بدون فواتير'),
                            color: due > 0 ? AppTheme.errorRed : AppTheme.successGreen,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('الإجمالي: ${formatMoney(billed)}', style: const TextStyle(fontSize: 12)),
                          Text('دفع: ${formatMoney(paid)}', style: const TextStyle(fontSize: 12, color: AppTheme.successGreen, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonal(
                              onPressed: () => openPatientAccountLedgerSheet(context, store, p),
                              child: const Text('كشف الحساب والسجل', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                          if (due > 0) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: () => openDeductPatientPaymentSheet(context, store, p),
                                child: const Text('تنزيل دفعة', style: TextStyle(fontSize: 12)),
                              ),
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
      ],
    );
  }

  // ==================== 3) DENTAL LABS & ORDERS ====================

  Widget _buildLabsSection(ClinicStore store) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: StatCard(title: 'إجمالي شغل المعامل', value: formatMoney(store.totalLabsCost))),
            const SizedBox(width: 8),
            Expanded(child: StatCard(title: 'متبقي للمعامل', value: formatMoney(store.totalLabsDue), valueColor: store.totalLabsDue > 0 ? AppTheme.errorRed : AppTheme.successGreen)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () => openAddLabSheet(context, store),
                icon: const Icon(Icons.add_business_outlined, size: 18),
                label: const Text('إضافة معمل'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => openAddLabOrderSheet(context, store),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('شغل معمل'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionHeader(title: 'معامل الأسنان (${store.labs.length})'),
        const SizedBox(height: 8),
        if (store.labs.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(20), child: Center(child: Text('لم تتم إضافة معامل أسنان بعد'))))
        else
          ...store.labs.map((lab) {
            final due = store.labTotalDue(lab.id);
            final ordersCount = store.labOrders.where((o) => o.labId == lab.id).length;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.biotech_outlined)),
                  title: Text(lab.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                  subtitle: Text('${lab.specialty}${lab.phone.isNotEmpty ? ' • ${lab.phone}' : ''}\n$ordersCount طلبات'),
                  isThreeLine: true,
                  trailing: StatusPill(
                    label: due > 0 ? 'له ${formatMoney(due)}' : 'خالص',
                    color: due > 0 ? AppTheme.warningAmber : AppTheme.successGreen,
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        SectionHeader(title: 'حالات وشغل المعامل (${store.labOrders.length})'),
        const SizedBox(height: 8),
        if (store.labOrders.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(20), child: Center(child: Text('لا توجد حالات مسجلة في المعامل بعد'))))
        else
          ...store.labOrders.map((ord) {
            final lab = store.findLabById(ord.labId);
            final pat = ord.patientId != null ? store.findPatientById(ord.patientId!) : null;
            LabOrderStatus? nextSt;
            String? nextLabel;
            if (ord.status == LabOrderStatus.inProgress) {
              nextSt = LabOrderStatus.received;
              nextLabel = 'تم الاستلام';
            } else if (ord.status == LabOrderStatus.received) {
              nextSt = LabOrderStatus.delivered;
              nextLabel = 'تم التسليم للمريض';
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
                                Text(ord.workType, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                                Text('${lab?.name ?? 'معمل'}${pat != null ? ' • المريض: ${pat.name}' : ''}',
                                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          StatusPill(label: ord.status.label, color: ord.status.color),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('التكلفة: ${formatMoney(ord.totalCost)} • مدفوع: ${formatMoney(ord.paidAmount)}', style: const TextStyle(fontSize: 12)),
                          if (ord.dueDate.isNotEmpty) Text('تسليم: ${ord.dueDate}', style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (nextSt != null) ...[
                            Expanded(
                              child: FilledButton.tonal(
                                onPressed: () {
                                  store.updateLabOrderStatus(ord.id, nextSt!);
                                  showSnack(context, 'تم تحديث حالة الشغل: ${nextSt.label}');
                                },
                                child: Text(nextLabel!, style: const TextStyle(fontSize: 12)),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (!ord.isPaid)
                            Expanded(
                              child: FilledButton(
                                onPressed: () => openPayLabOrderSheet(context, store, ord),
                                child: Text('سداد ${formatMoney(ord.remaining)}', style: const TextStyle(fontSize: 12)),
                              ),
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

  // ==================== 4) DENTAL SUPPLIES PURCHASES ====================

  Widget _buildSuppliesSection(ClinicStore store) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: StatCard(title: 'إجمالي المشتريات', value: formatMoney(store.totalSupplyPurchasesCost))),
            const SizedBox(width: 8),
            Expanded(child: StatCard(title: 'متبقي للموردين', value: formatMoney(store.totalSupplyPurchasesDue), valueColor: store.totalSupplyPurchasesDue > 0 ? AppTheme.errorRed : AppTheme.successGreen)),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => openAddSupplyPurchaseSheet(context, store),
          icon: const Icon(Icons.add_shopping_cart),
          label: const Text('تسجيل شراء مستلزمات أسنان'),
        ),
        const SizedBox(height: 14),
        if (store.supplyPurchases.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('لا توجد مشتريات مستلزمات مسجلة بعد')),
            ),
          )
        else
          ...store.supplyPurchases.map((sp) => Padding(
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
                                  Text('${sp.itemName} (${sp.qty} ${sp.unit})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                                  Text('${sp.supplier.isNotEmpty ? '${sp.supplier} • ' : ''}${sp.date} • ${sp.method}',
                                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            StatusPill(
                              label: sp.isPaid ? 'مدفوع' : 'متبقي ${formatMoney(sp.remaining)}',
                              color: sp.isPaid ? AppTheme.successGreen : AppTheme.warningAmber,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('الإجمالي: ${formatMoney(sp.totalCost)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                            if (!sp.isPaid)
                              FilledButton(
                                onPressed: () => openPaySupplyPurchaseSheet(context, store, sp),
                                child: const Text('سداد للمورد', style: TextStyle(fontSize: 12)),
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

  // ==================== 5) EXTERNAL EXPENSES (COFFEE, SOAP, ETC.) ====================

  Widget _buildExpensesSection(ClinicStore store) {
    final cats = ['الكل', ...kExpenseCategories];
    final list = store.externalExpenses
        .where((e) => _expenseFilter == 'الكل' || e.category == _expenseFilter)
        .toList();
    final filteredTotal = list.fold<int>(0, (s, e) => s + e.amount);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: StatCard(title: 'إجمالي المصروفات الخارجية', value: formatMoney(store.totalExternalExpenses), valueColor: AppTheme.warningAmber)),
            const SizedBox(width: 8),
            Expanded(child: StatCard(title: 'ضمن الفلتر الحالي', value: formatMoney(filteredTotal), subtitle: '${list.length} بند')),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => openAddExpenseSheet(context, store),
          icon: const Icon(Icons.add),
          label: const Text('إضافة مصروف (قهوة، صابون، مرافق...)'),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: cats
                .map((c) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ChoiceChip(
                        label: Text(c, style: const TextStyle(fontSize: 11.5)),
                        selected: _expenseFilter == c,
                        onSelected: (_) => setState(() => _expenseFilter = c),
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('لا توجد مصروفات خارجية مسجلة')),
            ),
          )
        else
          ...list.map((ex) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.warningAmber.withValues(alpha: 0.14),
                      foregroundColor: AppTheme.warningAmber,
                      child: const Icon(Icons.receipt_outlined, size: 20),
                    ),
                    title: Text(ex.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text('${ex.category} • ${ex.date} • ${ex.method}${ex.notes.isNotEmpty ? '\n${ex.notes}' : ''}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(formatMoney(ex.amount), style: const TextStyle(fontWeight: FontWeight.w800)),
                        IconButton(
                          tooltip: 'حذف',
                          color: AppTheme.errorRed,
                          icon: const Icon(Icons.delete_outline, size: 19),
                          onPressed: () {
                            store.deleteExternalExpense(ex.id);
                            showSnack(context, 'تم حذف المصروف', isError: true);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              )),
      ],
    );
  }

  // ==================== 6) NURSE SALARIES (STRICTLY d1 ONLY!) ====================

  Widget _buildSalariesSection(ClinicStore store) {
    final salaries = store.nurseSalaries;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.crownIndigo.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.crownIndigo.withValues(alpha: 0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.lock_person_outlined, color: AppTheme.crownIndigo),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'قسم سري خاص بـ د. أحمد عبد الحفيظ فقط — غير ظاهر للدكتور الثاني ولا للممرضين ولا للمرضى.',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.crownIndigo),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: StatCard(title: 'المصروف فعلياً', value: formatMoney(store.totalNurseSalariesPaid), valueColor: AppTheme.successGreen)),
            const SizedBox(width: 8),
            Expanded(child: StatCard(title: 'المتبقي صرفه', value: formatMoney(store.totalNurseSalariesDue), valueColor: store.totalNurseSalariesDue > 0 ? AppTheme.warningAmber : AppTheme.successGreen)),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => openAddSalarySheet(context, store),
          icon: const Icon(Icons.add),
          label: const Text('تسجيل راتب ممرض / ممرضة'),
        ),
        const SizedBox(height: 14),
        if (salaries.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('لا توجد رواتب مسجلة بعد')),
            ),
          )
        else
          ...salaries.map((rec) => Padding(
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
                                  Text('${rec.nurseName} — ${rec.monthLabel}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                  Text(
                                    'أساسي: ${formatMoney(rec.baseSalary)} | مكافأة: ${formatMoney(rec.bonus)} | خصم: ${formatMoney(rec.deduction)}',
                                    style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            StatusPill(
                              label: rec.isFullyPaid ? 'تم الصرف' : 'متبقي ${formatMoney(rec.remaining)}',
                              color: rec.isFullyPaid ? AppTheme.successGreen : AppTheme.warningAmber,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('الصافي: ${formatMoney(rec.netSalary)} • المدفوع: ${formatMoney(rec.paidAmount)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (!rec.isFullyPaid) ...[
                              Expanded(
                                child: FilledButton(
                                  onPressed: () => openPaySalarySheet(context, store, rec),
                                  child: const Text('صرف دفعة / باقي الراتب', style: TextStyle(fontSize: 12)),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            IconButton.outlined(
                              color: AppTheme.errorRed,
                              tooltip: 'حذف السجل',
                              onPressed: () {
                                store.deleteNurseSalary(rec.id);
                                showSnack(context, 'تم حذف سجل الراتب', isError: true);
                              },
                              icon: const Icon(Icons.delete_outline, size: 19),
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

class _HeroMiniStat extends StatelessWidget {
  const _HeroMiniStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.amount,
    required this.due,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int amount;
  final int due;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  if (due > 0) Text('متبقي غير مدفوع: ${formatMoney(due)}', style: const TextStyle(fontSize: 11, color: AppTheme.errorRed)),
                ],
              ),
            ),
            Text(formatMoney(amount), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
