import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';

void main() {
  runApp(const ItAcademyLmsApp());
}

/// ITACADEMYLMS – IT Academy Pro LMS mobile app.
///
/// Folder structure (MVC):
///   lib/models       – plain data classes (Model)
///   lib/data         – static data source (later: API repositories)
///   lib/controllers  – ChangeNotifier controllers with the screen logic (Controller)
///   lib/views        – screens and widgets (View)
///   lib/core         – theme, colours and routes
class ItAcademyLmsApp extends StatelessWidget {
  const ItAcademyLmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IT Academy Pro LMS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Lists can also be dragged with a mouse / trackpad (web, desktop,
      // emulator), not only with a finger.
      scrollBehavior: const _DragEverywhere(),
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}

class _DragEverywhere extends MaterialScrollBehavior {
  const _DragEverywhere();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
