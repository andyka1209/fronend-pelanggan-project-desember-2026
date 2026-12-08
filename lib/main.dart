import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'config/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';

final _navKey = GlobalKey<NavigatorState>();
bool _redirecting = false;

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Token ditolak server -> hapus sesi lalu paksa ke login (sekali saja,
  // walau beberapa request gagal bersamaan).
  ApiService.onSessionExpired = () {
    if (AuthService.loggingOut || _redirecting) return;
    _redirecting = true;
    AuthService.clearSession();
    _navKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(sessionExpired: true),
      ),
      (_) => false,
    );
    Future.delayed(const Duration(seconds: 1), () => _redirecting = false);
  };

  runApp(const SwimEaseApp());
}

class SwimEaseApp extends StatelessWidget {
  const SwimEaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SwimEase',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navKey,
      theme: AppTheme.light,
      // Bahasa Indonesia: nama hari/bulan di pemilih tanggal (showDatePicker)
      // mengikuti bahasa aplikasi, bukan bahasa perangkat.
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      // Ambil dari flutter_localizations (bukan re-export material_ui) agar tipenya
      // sama dengan GlobalMaterialLocalizations.delegate.
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Di Chrome layar HP jangan melebar ke seluruh jendela: batasi selebar 480px.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final width = mq.size.width > 520 ? 480.0 : mq.size.width;
        return ColoredBox(
          color: const Color(0xFFE6ECF2),
          child: Center(
            child: SizedBox(
              width: width,
              child: MediaQuery(
                data: mq.copyWith(
                  size: Size(width, mq.size.height),
                  // Batasi skala huruf sistem supaya kartu dan nav tidak meluap.
                  textScaler: mq.textScaler.clamp(
                    minScaleFactor: 0.9,
                    maxScaleFactor: 1.15,
                  ),
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
      home: const _Gate(),
    );
  }
}

// Penentu layar pertama: sesi tersimpan -> beranda, kalau tidak -> login.
class _Gate extends StatefulWidget {
  const _Gate();

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  late final Future<bool> _restore = AuthService.restore();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _restore,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            body: Container(
              decoration: const BoxDecoration(gradient: AppColors.hero),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.pool_rounded, size: 56, color: Colors.white),
                    SizedBox(height: 20),
                    SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return snap.data == true ? const MainShell() : const LoginScreen();
      },
    );
  }
}
