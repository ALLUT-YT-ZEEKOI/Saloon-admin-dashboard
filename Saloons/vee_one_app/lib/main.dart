import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/splash_screen.dart';
import 'store/salon_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(VeeOneSalonApp(preferences: await SharedPreferences.getInstance()));
}

enum _AppStage { splash, vendorLogin, vendorHome }

class VeeOneSalonApp extends StatefulWidget {
  final SharedPreferences? preferences;
  const VeeOneSalonApp({super.key, this.preferences});

  @override
  State<VeeOneSalonApp> createState() => _VeeOneSalonAppState();
}

class _VeeOneSalonAppState extends State<VeeOneSalonApp> {
  late final SalonStore _store = SalonStore(preferences: widget.preferences);
  _AppStage _stage = _AppStage.splash;

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FindMyStyle Partner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: switch (_stage) {
          _AppStage.splash => SplashScreen(
            key: const ValueKey('splash'),
            onFinished: () => setState(() {
              final user = _store.rememberedUser;
              if (user == null) {
                _stage = _AppStage.vendorLogin;
              } else {
                _store.login(username: user, role: 'Salon Partner');
                _stage = _AppStage.vendorHome;
              }
            }),
          ),
          _AppStage.vendorLogin => LoginScreen(
            key: const ValueKey('vendor-login'),
            store: _store,
            onLogin: (username, role) {
              _store.login(username: username, role: role);
              setState(() => _stage = _AppStage.vendorHome);
            },
          ),
          _AppStage.vendorHome => MainShell(
            key: const ValueKey('vendor-home'),
            store: _store,
            onSignOut: () {
              _store.logout();
              setState(() => _stage = _AppStage.vendorLogin);
            },
          ),
        },
      ),
    );
  }
}
