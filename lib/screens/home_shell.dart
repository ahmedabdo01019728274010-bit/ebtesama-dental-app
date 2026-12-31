import 'package:material_ui/material_ui.dart';
import '../models/clinic_models.dart';
import '../state/clinic_store.dart';
import '../theme/app_theme.dart';
import '../widgets/modals.dart';
import 'doctor_screens.dart';
import 'patient_screens.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.store});
  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final isPatient = store.role == UserRole.patient;
    final unread = store.unreadNotificationsCount;
    final curPatient = store.currentPatient;

    final body = isPatient
        ? switch (store.tabIndex) {
            0 => PatientHomeTab(store: store),
            1 => PatientAppointmentsTab(store: store),
            2 => PatientRecordTab(store: store),
            3 => PatientBillingTab(store: store),
            _ => PatientMoreTab(store: store),
          }
        : switch (store.tabIndex) {
            0 => DoctorTodayTab(store: store),
            1 => DoctorPatientsTab(store: store),
            2 => DoctorFinanceTab(store: store),
            3 => DoctorInventoryTab(store: store),
            _ => DoctorClinicTab(store: store),
          };

    final destinations = isPatient
        ? const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.calendar_today_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'المواعيد'),
            NavigationDestination(icon: Icon(Icons.medical_information_outlined), selectedIcon: Icon(Icons.medical_information), label: 'الأسنان'),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'الفواتير'),
            NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'المزيد'),
          ]
        : const [
            NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'اليوم'),
            NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'المرضى'),
            NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'المالية'),
            NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'المخزون'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'العيادة'),
          ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.health_and_safety_outlined, color: Theme.of(context).colorScheme.onPrimary, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isPatient ? store.clinicName : 'لوحة الدكتور والإدارة',
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    isPatient ? 'أهلاً يا ${curPatient.name.split(' ').first} • ${curPatient.points} نقطة' : '${store.clinicName} • ${formatIsoDate()}',
                    style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: store.toggleRole,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              isPatient ? 'وضع الدكتور' : 'وضع المريض',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: 'تبديل الوضع الليلي',
            onPressed: store.toggleDarkMode,
            icon: Icon(store.darkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 20),
          ),
          Stack(
            children: [
              IconButton(
                tooltip: 'الإشعارات',
                onPressed: () => openNotificationsSheet(context, store),
                icon: const Icon(Icons.notifications_outlined, size: 22),
              ),
              if (unread > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: AppTheme.errorRed, shape: BoxShape.circle),
                    child: Text(
                      '$unread',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, height: 1),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: store.tabIndex,
        onDestinationSelected: store.setTab,
        destinations: destinations,
      ),
    );
  }
}
