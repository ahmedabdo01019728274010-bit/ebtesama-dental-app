import 'package:material_ui/material_ui.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import '../widgets/modals.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.store});
  final ClinicStore store;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _mode = 'patient'; // 'patient' or 'staff'
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscurePass = true;
  late String _selectedStaffId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedStaffId = widget.store.staff.first.id;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _submitPatient() {
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    if (name.isEmpty || phone.length < 8) {
      setState(() => _error = 'من فضلك أدخل الاسم ورقم الهاتف الصحيح');
      return;
    }
    setState(() => _error = null);
    widget.store.loginAsPatient(name: name, phone: phone);
  }

  void _submitStaff() {
    final ok = widget.store.loginAsStaff(_selectedStaffId, _passCtrl.text);
    if (!ok) {
      setState(() => _error = 'كلمة المرور غير صحيحة');
      return;
    }
    setState(() => _error = null);
    _passCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Clinic Branding Card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.health_and_safety_outlined,
                            color: theme.colorScheme.onPrimary,
                            size: 36,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          store.clinicName,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: theme.colorScheme.onPrimary.withValues(alpha: 0.9),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                store.clinicAddress,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: theme.colorScheme.onPrimary.withValues(alpha: 0.92),
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (store.clinicPhone.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'هاتف: ${store.clinicPhone}',
                            style: TextStyle(
                              color: theme.colorScheme.onPrimary.withValues(alpha: 0.9),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Mode Switcher
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: 'patient',
                        icon: Icon(Icons.calendar_month_outlined, size: 18),
                        label: Text('دخول المرضى والحجز'),
                      ),
                      ButtonSegment(
                        value: 'staff',
                        icon: Icon(Icons.lock_outline, size: 18),
                        label: Text('الدكتور / الممرض'),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (v) => setState(() {
                      _mode = v.first;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 14),

                  // Login Form Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: _mode == 'patient'
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'احجز موعدك وتابع ملفك',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'أدخل اسمك ورقم هاتفك للوصول لحسابك الخاص فقط.',
                                  style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                                ),
                                const SizedBox(height: 14),
                                TextField(
                                  controller: _nameCtrl,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'الاسم الكامل',
                                    prefixIcon: Icon(Icons.person_outline),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _phoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  onSubmitted: (_) => _submitPatient(),
                                  decoration: const InputDecoration(
                                    labelText: 'رقم الهاتف',
                                    prefixIcon: Icon(Icons.phone_outlined),
                                  ),
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 10),
                                  Text(_error!, style: const TextStyle(color: AppTheme.errorRed, fontSize: 12.5, fontWeight: FontWeight.w600)),
                                ],
                                const SizedBox(height: 16),
                                FilledButton(
                                  onPressed: _submitPatient,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Text('دخول وحجز موعد', style: TextStyle(fontWeight: FontWeight.w800)),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'دخول الطاقم الطبي والإدارة',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'هذا القسم محمي بكلمة مرور ولا يمكن للمرضى دخوله.',
                                  style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                                ),
                                const SizedBox(height: 14),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedStaffId,
                                  decoration: const InputDecoration(
                                    labelText: 'اختر الحساب',
                                    prefixIcon: Icon(Icons.badge_outlined),
                                  ),
                                  items: store.staff
                                      .map((s) => DropdownMenuItem(
                                            value: s.id,
                                            child: Text(s.name),
                                          ))
                                      .toList(),
                                  onChanged: (v) => setState(() {
                                    _selectedStaffId = v!;
                                    _error = null;
                                  }),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _passCtrl,
                                  obscureText: _obscurePass,
                                  onSubmitted: (_) => _submitStaff(),
                                  decoration: InputDecoration(
                                    labelText: 'كلمة المرور',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      onPressed: () => setState(() => _obscurePass = !_obscurePass),
                                      icon: Icon(_obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                    ),
                                  ),
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 10),
                                  Text(_error!, style: const TextStyle(color: AppTheme.errorRed, fontSize: 12.5, fontWeight: FontWeight.w600)),
                                ],
                                const SizedBox(height: 16),
                                FilledButton.icon(
                                  onPressed: _submitStaff,
                                  icon: const Icon(Icons.login),
                                  label: const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Text('تسجيل الدخول', style: TextStyle(fontWeight: FontWeight.w800)),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Theme & Emergency quick bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: store.toggleDarkMode,
                        icon: Icon(store.darkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 18),
                        label: Text(store.darkMode ? 'الوضع الفاتح' : 'الوضع الليلي', style: const TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () => openEmergencySheet(context, store),
                        icon: const Icon(Icons.emergency_outlined, size: 18, color: AppTheme.errorRed),
                        label: const Text('طوارئ الأسنان', style: TextStyle(fontSize: 12, color: AppTheme.errorRed)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
