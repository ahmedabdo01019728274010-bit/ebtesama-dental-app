import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/clinic_models.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';
import 'modals.dart';

Future<void> _showMgmtSheet(BuildContext context, String title, Widget child) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Directionality(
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
                  Flexible(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                  IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),
              child,
            ],
          ),
        ),
      ),
    ),
  );
}

// ==================== PATIENT ACCOUNT LEDGER & PAYMENT ====================

void openDeductPatientPaymentSheet(BuildContext context, ClinicStore store, Patient patient) {
  final due = store.patientTotalDue(patient.id);
  if (due <= 0) {
    showSnack(context, 'المريض ليس عليه مبالغ متبقية');
    return;
  }
  final amtCtrl = TextEditingController(text: '$due');
  final noteCtrl = TextEditingController();
  String method = 'كاش';

  _showMgmtSheet(
    context,
    'تنزيل دفعة — ${patient.name}',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.warningAmber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('إجمالي المتبقي عليه', style: TextStyle(fontWeight: FontWeight.w700)),
                Text(formatMoney(due), style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.warningAmber)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: amtCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'المبلغ المدفوع الآن (ج.م)'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'طريقة الدفع'),
            items: kPaymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
            onChanged: (v) => setLocal(() => method = v!),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: noteCtrl,
            decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)'),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
              if (amt <= 0) {
                showSnack(context, 'أدخل مبلغاً صحيحاً', isError: true);
                return;
              }
              final applied = store.deductFromPatientBalance(
                patientId: patient.id,
                amount: amt,
                method: method,
                note: noteCtrl.text,
              );
              Navigator.pop(ctx);
              showSnack(context, 'تم تنزيل ${formatMoney(applied)} من حساب ${patient.name}');
            },
            child: const Text('تأكيد وتنزيل من الحساب'),
          ),
        ],
      ),
    ),
  );
}

void openPatientAccountLedgerSheet(BuildContext context, ClinicStore store, Patient patient) {
  _showMgmtSheet(
    context,
    'كشف حساب: ${patient.name}',
    AnimatedBuilder(
      animation: store,
      builder: (ctx, _) {
        final billed = store.patientTotalBilled(patient.id);
        final paid = store.patientTotalPaid(patient.id);
        final due = store.patientTotalDue(patient.id);
        final invs = store.invoicesForPatient(patient.id).reversed.toList();
        final allPayments = <PaymentEntry>[];
        for (final inv in invs) {
          allPayments.addAll(inv.payments);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: StatCard(title: 'الإجمالي', value: formatMoney(billed))),
                const SizedBox(width: 6),
                Expanded(child: StatCard(title: 'دفع', value: formatMoney(paid), valueColor: AppTheme.successGreen)),
                const SizedBox(width: 6),
                Expanded(child: StatCard(title: 'عليه', value: formatMoney(due), valueColor: due > 0 ? AppTheme.errorRed : AppTheme.successGreen)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (due > 0) ...[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        openDeductPatientPaymentSheet(context, store, patient);
                      },
                      icon: const Icon(Icons.payments_outlined, size: 18),
                      label: const Text('تنزيل دفعة'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: store.buildPatientStatementText(patient.id)));
                      showSnack(context, 'تم نسخ كشف الحساب — جاهز لإرساله على واتساب');
                    },
                    icon: const Icon(Icons.copy_outlined, size: 18),
                    label: const Text('نسخ للواتساب'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('الفواتير (${invs.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            const SizedBox(height: 6),
            if (invs.isEmpty)
              const Padding(padding: EdgeInsets.all(12), child: Text('لا توجد فواتير بعد', textAlign: TextAlign.center))
            else
              ...invs.map((inv) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          '#${inv.id} — ${inv.items.map((e) => e.name).join('، ')}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                        subtitle: Text(
                          '${inv.date} • إجمالي: ${formatMoney(inv.total)} • مدفوع: ${formatMoney(inv.paid)}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: StatusPill(
                          label: inv.isPaid ? 'خالص' : formatMoney(inv.remaining),
                          color: inv.isPaid ? AppTheme.successGreen : AppTheme.errorRed,
                        ),
                      ),
                    ),
                  )),
            const SizedBox(height: 10),
            Text('سجل الدفعات (${allPayments.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            const SizedBox(height: 6),
            if (allPayments.isEmpty)
              const Padding(padding: EdgeInsets.all(12), child: Text('لم يتم تسجيل أي دفعات بعد', textAlign: TextAlign.center))
            else
              ...allPayments.map((pay) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Card(
                      child: ListTile(
                        dense: true,
                        leading: const Icon(Icons.check_circle_outline, color: AppTheme.successGreen),
                        title: Text(formatMoney(pay.amount), style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.successGreen)),
                        subtitle: Text(
                          '${pay.date} • ${pay.method}${pay.receivedBy.isNotEmpty ? ' • استلمها: ${pay.receivedBy}' : ''}${pay.note.isNotEmpty ? '\n${pay.note}' : ''}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                  )),
          ],
        );
      },
    ),
  );
}

// ==================== DENTAL LABS & ORDERS ====================

void openAddLabSheet(BuildContext context, ClinicStore store) {
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final specCtrl = TextEditingController(text: 'تركيبات ثابتة ومتحركة');
  final notesCtrl = TextEditingController();

  _showMgmtSheet(
    context,
    'إضافة معمل أسنان جديد',
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم المعمل')),
        const SizedBox(height: 10),
        TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم هاتف المعمل')),
        const SizedBox(height: 10),
        TextField(controller: addressCtrl, decoration: const InputDecoration(labelText: 'العنوان (اختياري)')),
        const SizedBox(height: 10),
        TextField(controller: specCtrl, decoration: const InputDecoration(labelText: 'التخصص (زيركون / إيماكس / تقويم...)')),
        const SizedBox(height: 10),
        TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () {
            if (nameCtrl.text.trim().isEmpty) {
              showSnack(context, 'أدخل اسم المعمل', isError: true);
              return;
            }
            store.addLab(
              name: nameCtrl.text,
              phone: phoneCtrl.text,
              address: addressCtrl.text,
              specialty: specCtrl.text,
              notes: notesCtrl.text,
            );
            Navigator.pop(context);
            showSnack(context, 'تم إضافة المعمل بنجاح');
          },
          child: const Text('حفظ المعمل'),
        ),
      ],
    ),
  );
}

void openAddLabOrderSheet(BuildContext context, ClinicStore store, {String? preLabId}) {
  if (store.labs.isEmpty) {
    showSnack(context, 'أضف معمل أسنان أولاً', isError: true);
    openAddLabSheet(context, store);
    return;
  }
  String labId = preLabId ?? store.labs.first.id;
  String? patientId;
  String method = 'كاش';
  final workCtrl = TextEditingController();
  final costCtrl = TextEditingController();
  final paidCtrl = TextEditingController();
  final dueCtrl = TextEditingController();
  final notesCtrl = TextEditingController();

  _showMgmtSheet(
    context,
    'تسجيل حالة / شغل معمل',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: labId,
            decoration: const InputDecoration(labelText: 'المعمل'),
            items: store.labs.map((l) => DropdownMenuItem(value: l.id, child: Text(l.name))).toList(),
            onChanged: (v) => setLocal(() => labId = v!),
          ),
          const SizedBox(height: 10),
          if (store.patients.isNotEmpty) ...[
            DropdownButtonFormField<String?>(
              initialValue: patientId,
              decoration: const InputDecoration(labelText: 'المريض (اختياري)'),
              items: [
                const DropdownMenuItem(value: null, child: Text('بدون ربط بمريض')),
                ...store.patients.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))),
              ],
              onChanged: (v) => setLocal(() => patientId = v),
            ),
            const SizedBox(height: 10),
          ],
          TextField(controller: workCtrl, decoration: const InputDecoration(labelText: 'نوع الشغل (مثال: تاج زيركون ضرس 16)')),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'التكلفة (ج.م)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المدفوع للمعمل'))),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(labelText: 'طريقة الدفع'),
                  items: kPaymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (v) => setLocal(() => method = v!),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: dueCtrl, decoration: const InputDecoration(labelText: 'موعد التسليم'))),
            ],
          ),
          const SizedBox(height: 10),
          TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final cost = int.tryParse(costCtrl.text.trim()) ?? 0;
              if (workCtrl.text.trim().isEmpty || cost <= 0) {
                showSnack(context, 'أدخل نوع الشغل والتكلفة الصحيحة', isError: true);
                return;
              }
              final paid = int.tryParse(paidCtrl.text.trim()) ?? 0;
              store.addLabOrder(
                labId: labId,
                patientId: patientId,
                workType: workCtrl.text,
                totalCost: cost,
                paidAmount: paid,
                dueDate: dueCtrl.text,
                notes: notesCtrl.text,
                method: method,
              );
              Navigator.pop(ctx);
              showSnack(context, 'تم تسجيل شغل المعمل بنجاح');
            },
            child: const Text('حفظ الطلب'),
          ),
        ],
      ),
    ),
  );
}

void openPayLabOrderSheet(BuildContext context, ClinicStore store, LabOrder order) {
  final amtCtrl = TextEditingController(text: '${order.remaining}');
  String method = 'كاش';

  _showMgmtSheet(
    context,
    'سداد للمعمل — ${order.workType}',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('المتبقي للمعمل'),
              Text(formatMoney(order.remaining), style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.warningAmber)),
            ],
          ),
          const SizedBox(height: 10),
          TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ المدفوع (ج.م)')),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'طريقة الدفع'),
            items: kPaymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
            onChanged: (v) => setLocal(() => method = v!),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              store.payLabOrder(order.id, amt, method);
              Navigator.pop(ctx);
              showSnack(context, 'تم تسجيل سداد ${formatMoney(amt)} للمعمل');
            },
            child: const Text('تأكيد السداد'),
          ),
        ],
      ),
    ),
  );
}

// ==================== DENTAL SUPPLY PURCHASES ====================

void openAddSupplyPurchaseSheet(BuildContext context, ClinicStore store) {
  final nameCtrl = TextEditingController();
  final supplierCtrl = TextEditingController();
  final qtyCtrl = TextEditingController(text: '1');
  final unitCtrl = TextEditingController(text: 'علبة');
  final costCtrl = TextEditingController();
  final paidCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  String method = 'كاش';
  bool addToInv = true;

  _showMgmtSheet(
    context,
    'تسجيل شراء مستلزمات أسنان',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم المستلزم (بنج، كومبوزيت، قفازات...)')),
          const SizedBox(height: 10),
          TextField(controller: supplierCtrl, decoration: const InputDecoration(labelText: 'الشركة / المورد (اختياري)')),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'الوحدة'))),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الإجمالي (ج.م)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المدفوع (اختياري)'))),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'طريقة الدفع'),
            items: kPaymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
            onChanged: (v) => setLocal(() => method = v!),
          ),
          const SizedBox(height: 6),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: addToInv,
            onChanged: (v) => setLocal(() => addToInv = v ?? true),
            title: const Text('إضافة الكمية تلقائياً للمخزون', style: TextStyle(fontSize: 13)),
          ),
          TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final cost = int.tryParse(costCtrl.text.trim()) ?? 0;
              if (nameCtrl.text.trim().isEmpty || cost <= 0) {
                showSnack(context, 'أدخل اسم المستلزم والتكلفة', isError: true);
                return;
              }
              final paid = paidCtrl.text.trim().isEmpty ? cost : (int.tryParse(paidCtrl.text.trim()) ?? 0);
              store.addSupplyPurchase(
                itemName: nameCtrl.text,
                supplier: supplierCtrl.text,
                qty: int.tryParse(qtyCtrl.text.trim()) ?? 1,
                unit: unitCtrl.text,
                totalCost: cost,
                paidAmount: paid,
                method: method,
                notes: notesCtrl.text,
                addToInventory: addToInv,
              );
              Navigator.pop(ctx);
              showSnack(context, addToInv ? 'تم تسجيل الشراء وإضافته للمخزون' : 'تم تسجيل شراء المستلزمات');
            },
            child: const Text('حفظ عملية الشراء'),
          ),
        ],
      ),
    ),
  );
}

void openPaySupplyPurchaseSheet(BuildContext context, ClinicStore store, SupplyPurchase sp) {
  final amtCtrl = TextEditingController(text: '${sp.remaining}');
  String method = 'كاش';
  _showMgmtSheet(
    context,
    'سداد للمورد — ${sp.itemName}',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('المتبقي للمورد'),
              Text(formatMoney(sp.remaining), style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.warningAmber)),
            ],
          ),
          const SizedBox(height: 10),
          TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ المدفوع (ج.م)')),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'طريقة الدفع'),
            items: kPaymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
            onChanged: (v) => setLocal(() => method = v!),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              store.paySupplyPurchase(sp.id, amt, method);
              Navigator.pop(ctx);
              showSnack(context, 'تم تسجيل السداد للمورد');
            },
            child: const Text('تأكيد السداد'),
          ),
        ],
      ),
    ),
  );
}

// ==================== EXTERNAL EXPENSES (COFFEE, SOAP, ETC.) ====================

void openAddExpenseSheet(BuildContext context, ClinicStore store) {
  final titleCtrl = TextEditingController();
  final amtCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  String category = kExpenseCategories.first;
  String method = 'كاش';

  _showMgmtSheet(
    context,
    'إضافة مصروف / مشتريات خارجية',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(labelText: 'التصنيف'),
            items: kExpenseCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) => setLocal(() => category = v!),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: titleCtrl,
            decoration: const InputDecoration(
              labelText: 'البيان (مثال: قهوة وسكر، صابون ومناديل، فاتورة كهرباء...)',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ (ج.م)'))),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(labelText: 'طريقة الدفع'),
                  items: kPaymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (v) => setLocal(() => method = v!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
              if (titleCtrl.text.trim().isEmpty || amt <= 0) {
                showSnack(context, 'أدخل البيان والمبلغ الصحيح', isError: true);
                return;
              }
              store.addExternalExpense(
                title: titleCtrl.text,
                category: category,
                amount: amt,
                method: method,
                notes: notesCtrl.text,
              );
              Navigator.pop(ctx);
              showSnack(context, 'تم تسجيل المصروف بنجاح');
            },
            child: const Text('حفظ المصروف'),
          ),
        ],
      ),
    ),
  );
}

// ==================== NURSE SALARIES (STRICTLY d1 ONLY!) ====================

void openAddSalarySheet(BuildContext context, ClinicStore store) {
  if (!store.canViewSalaries) return;
  final nameCtrl = TextEditingController();
  final now = DateTime.now();
  final monthCtrl = TextEditingController(text: '${now.year}-${now.month.toString().padLeft(2, '0')}');
  final baseCtrl = TextEditingController();
  final bonusCtrl = TextEditingController(text: '0');
  final deductCtrl = TextEditingController(text: '0');
  final paidCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  String method = 'كاش';

  _showMgmtSheet(
    context,
    'إضافة راتب ممرض / ممرضة (سري)',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الممرض / الممرضة')),
          const SizedBox(height: 10),
          TextField(controller: monthCtrl, decoration: const InputDecoration(labelText: 'الشهر (مثال: 2026-12)')),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: baseCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الراتب الأساسي'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المدفوع / سلفة'))),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: bonusCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مكافأة (+)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: deductCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'خصم (-)'))),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'طريقة الصرف'),
            items: kPaymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
            onChanged: (v) => setLocal(() => method = v!),
          ),
          const SizedBox(height: 10),
          TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final base = int.tryParse(baseCtrl.text.trim()) ?? 0;
              if (nameCtrl.text.trim().isEmpty || base <= 0) {
                showSnack(context, 'أدخل الاسم والراتب الأساسي', isError: true);
                return;
              }
              store.addNurseSalary(
                nurseName: nameCtrl.text,
                monthLabel: monthCtrl.text,
                baseSalary: base,
                bonus: int.tryParse(bonusCtrl.text.trim()) ?? 0,
                deduction: int.tryParse(deductCtrl.text.trim()) ?? 0,
                paidAmount: int.tryParse(paidCtrl.text.trim()) ?? 0,
                method: method,
                notes: notesCtrl.text,
              );
              Navigator.pop(ctx);
              showSnack(context, 'تم تسجيل الراتب بنجاح');
            },
            child: const Text('حفظ الراتب'),
          ),
        ],
      ),
    ),
  );
}

void openPaySalarySheet(BuildContext context, ClinicStore store, NurseSalaryRecord rec) {
  if (!store.canViewSalaries) return;
  final amtCtrl = TextEditingController(text: '${rec.remaining}');
  final noteCtrl = TextEditingController();
  String method = 'كاش';

  _showMgmtSheet(
    context,
    'صرف دفعة راتب — ${rec.nurseName}',
    StatefulBuilder(
      builder: (ctx, setLocal) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('المتبقي من الراتب'),
              Text(formatMoney(rec.remaining), style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.warningAmber)),
            ],
          ),
          const SizedBox(height: 10),
          TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ المصروف (ج.م)')),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'طريقة الصرف'),
            items: kPaymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
            onChanged: (v) => setLocal(() => method = v!),
          ),
          const SizedBox(height: 10),
          TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'ملاحظة (مثال: باقي راتب / سلفة)')),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              store.payNurseSalary(rec.id, amt, method, note: noteCtrl.text);
              Navigator.pop(ctx);
              showSnack(context, 'تم تسجيل صرف ${formatMoney(amt)}');
            },
            child: const Text('تأكيد الصرف'),
          ),
        ],
      ),
    ),
  );
}
