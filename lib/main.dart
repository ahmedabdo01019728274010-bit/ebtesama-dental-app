import 'package:material_ui/material_ui.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/clinic_store.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AbdelhafizDentalApp());
}

class AbdelhafizDentalApp extends StatefulWidget {
  const AbdelhafizDentalApp({super.key, this.initialStore});
  final ClinicStore? initialStore;

  @override
  State<AbdelhafizDentalApp> createState() => _AbdelhafizDentalAppState();
}

class _AbdelhafizDentalAppState extends State<AbdelhafizDentalApp> {
  late final ClinicStore _store;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    _ownsStore = widget.initialStore == null;
    _store = widget.initialStore ?? ClinicStore();
    if (!_store.initialized) {
      _store.loadFromStorage();
    }
  }

  @override
  void dispose() {
    if (_ownsStore) _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        return MaterialApp(
          title: ClinicStore.defaultClinicName,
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
          home: !_store.initialized
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : (_store.isLoggedIn
                  ? HomeShell(store: _store)
                  : LoginScreen(store: _store)),
        );
      },
    );
  }
}
