import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/storage/local_store.dart';
import '../../core/theme/app_colors.dart';
import '../widgets/app_logo.dart';

/// F02 – Onboarding (first launch only): 3 slides.
class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final _page = PageController();
  int _index = 0;

  static final _slides = [
    (
      Icons.workspace_premium_rounded,
      'IT Certification Courses',
      'Learn CompTIA, AWS, Microsoft, Cisco, PMI and more from industry experts – anytime, anywhere.',
      AppColors.primary,
    ),
    if (!FeatureFlags.examSales) ...[
      (
        Icons.cast_for_education_rounded,
        'Live Training',
        'Join 1-on-1 or batch trainings with a teacher and ask your questions live.',
        AppColors.purple,
      ),
      (
        Icons.quiz_rounded,
        'Quizzes & Certificates',
        'Test yourself with quizzes and earn a certificate when you finish a course.',
        AppColors.green,
      ),
    ] else ...[
    (
      Icons.cast_for_education_rounded,
      'Live Training & Exam Vouchers',
      'Join 1-on-1 or batch trainings with a teacher and buy official exam vouchers at the best price.',
      AppColors.purple,
    ),
    (
      Icons.event_available_rounded,
      'Book Your Exam',
      'Reserve a seat at our proctored exam centers in a few taps and get certified.',
      AppColors.green,
    ),
    ],
  ];

  void _finish(String route) {
    AuthController.instance.onboardingSeen = true;
    LocalStore.instance.setOnboardingSeen();
    Navigator.of(context).pushReplacementNamed(AppRoutes.shell);
    if (route != AppRoutes.shell) Navigator.of(context).pushNamed(route);
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _slides.length - 1;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  const AppLogo(height: 30),
                  const Spacer(),
                  if (!last)
                    TextButton(
                      onPressed: () => _finish(AppRoutes.shell),
                      child: const Text('Skip'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final s = _slides[i];
                  // Picture shrinks on short screens; the slide scrolls
                  // when it still does not fit (small phone, landscape).
                  return LayoutBuilder(
                    builder: (context, box) {
                      final art = (box.maxHeight * 0.45).clamp(110.0, 230.0);
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: art,
                                height: art,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      s.$4.withValues(alpha: 0.18),
                                      s.$4.withValues(alpha: 0.03),
                                    ],
                                  ),
                                ),
                                child: Center(
                                  child: Container(
                                    padding: EdgeInsets.all(art * 0.15),
                                    decoration: BoxDecoration(
                                      color: s.$4,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: s.$4.withValues(alpha: 0.35),
                                          blurRadius: 30,
                                          offset: const Offset(0, 12),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      s.$1,
                                      color: Colors.white,
                                      size: art * 0.3,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: art * 0.17),
                              Text(
                                s.$2,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                s.$3,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  color: AppColors.text,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _slides.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _index ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _index ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => last
                      ? _finish(AppRoutes.shell)
                      : _page.nextPage(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOut,
                        ),
                  child: Text(last ? 'Get Started' : 'Next'),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Already have an account?',
                    style: TextStyle(color: AppColors.text),
                  ),
                  TextButton(
                    onPressed: () => _finish(AppRoutes.login),
                    child: const Text('Log in'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
