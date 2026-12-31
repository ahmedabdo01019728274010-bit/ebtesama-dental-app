import 'package:material_ui/material_ui.dart';
import 'screens/home_shell.dart';
import 'state/clinic_store.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EbtesamaDentalApp());
}

class EbtesamaDentalApp extends StatefulWidget {
  const EbtesamaDentalApp({super.key});

  @override
  State<EbtesamaDentalApp> createState() => _EbtesamaDentalAppState();
}

class _EbtesamaDentalAppState extends State<EbtesamaDentalApp> {
  final ClinicStore _store = ClinicStore();

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        return MaterialApp(
          title: 'عيادة ابتسامة',
          debugShowCheckedModeBanner: false,
          themeMode: _store.darkMode ? ThemeMode.dark : ThemeMode.light,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: HomeShell(store: _store),
        );
      },
    );
  }
}
