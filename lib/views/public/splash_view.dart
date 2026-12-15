import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../core/app_bootstrap.dart';
import '../../core/config/app_config.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../widgets/app_logo.dart';

/// F01 – Splash: logo on brand background, then onboarding (first run)
/// or the shell for the saved role.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  Timer? _timer;
  bool _minTimeDone = false;
  bool _startupDone = false;

  @override
  void initState() {
    super.initState();
    // The logo stays at least 2.2 s; start-up (local store, saved login,
    // app settings from the server) runs at the same time.
    _timer = Timer(const Duration(milliseconds: 2200), () {
      _minTimeDone = true;
      _next();
    });
    AppBootstrap.run().whenComplete(() {
      _startupDone = true;
      _next();
    });
  }

  void _next() {
    if (!mounted || !_minTimeDone || !_startupDone) return;
    final auth = AuthController.instance;
    Navigator.of(context).pushReplacementNamed(
        auth.onboardingSeen ? AppRoutes.shell : AppRoutes.onboarding);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 30,
                        offset: const Offset(0, 12)),
                  ],
                ),
                child: const AppLogo(height: 64),
              ),
              const SizedBox(height: 26),
              const Text('IT ACADEMY LMS',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5)),
              const SizedBox(height: 6),
              const Text('Empowering Careers Through\nIndustry Relevant Learning',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 14)),
              const Spacer(flex: 3),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2.5),
              ),
              const SizedBox(height: 18),
              Text('Version ${AppConfig.appVersion}',
                  style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
