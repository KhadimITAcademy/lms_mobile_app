import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../core/config/feature_flags.dart';
import '../../models/user_model.dart';
import '../instructor/instructor_course_views.dart';
import '../instructor/instructor_dashboard_view.dart';
import '../instructor/instructor_money_views.dart';
import '../instructor/instructor_other_views.dart';
import '../public/blog_views.dart';
import '../public/catalog_views.dart';
import '../public/exam_booking_view.dart';
import '../public/home_view.dart';
import '../public/voucher_views.dart';
import '../student/account_views.dart';
import '../student/learning_views.dart';
import '../public/cart_checkout_views.dart';

/// One app with three shells (documentation section 4). The bottom tabs
/// change with the role of the logged-in user.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  UserRole? _lastRole;

  List<(IconData, IconData, String, Widget)> _tabs(UserRole role) {
    switch (role) {
      case UserRole.student:
        return [
          (Icons.home_outlined, Icons.home_rounded, 'Home', const HomeView()),
          (Icons.play_circle_outline_rounded, Icons.play_circle_rounded,
              'My Learning', const MyCoursesView(asTab: true)),
          (Icons.videocam_outlined, Icons.videocam_rounded, 'Live',
              const LiveClassesView(asTab: true)),
          (Icons.shopping_cart_outlined, Icons.shopping_cart_rounded, 'Cart',
              const CartView(asTab: true)),
          (Icons.person_outline_rounded, Icons.person_rounded, 'Profile',
              const StudentProfileView()),
        ];
      case UserRole.instructor:
        return [
          (Icons.dashboard_outlined, Icons.dashboard_rounded, 'Dashboard',
              const InstructorDashboardView()),
          (Icons.video_library_outlined, Icons.video_library_rounded,
              'Courses', const ManageCoursesView(asTab: true)),
          (Icons.videocam_outlined, Icons.videocam_rounded, 'Live',
              const LiveManageView(asTab: true)),
          (Icons.account_balance_wallet_outlined,
              Icons.account_balance_wallet_rounded, 'Earnings',
              const EarningsView(asTab: true)),
          (Icons.grid_view_outlined, Icons.grid_view_rounded, 'More',
              const InstructorMoreView()),
        ];
      case UserRole.guest:
      case UserRole.admin:
        return [
          (Icons.home_outlined, Icons.home_rounded, 'Home', const HomeView()),
          (Icons.menu_book_outlined, Icons.menu_book_rounded, 'Courses',
              const CourseListView(asTab: true)),
          if (FeatureFlags.examSales) ...[
            (Icons.confirmation_number_outlined,
                Icons.confirmation_number_rounded, 'Vouchers',
                const VendorsView(asTab: true)),
            (Icons.event_available_outlined, Icons.event_available_rounded,
                'Exams', const ExamBookingView(asTab: true)),
          ] else
            (Icons.article_outlined, Icons.article_rounded, 'Blog',
                const BlogListView()),
          (Icons.account_circle_outlined, Icons.account_circle_rounded,
              'Account', const AccountView()),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
          [AuthController.instance, CartController.instance]),
      builder: (context, _) {
        final role = AuthController.instance.role;
        if (role != _lastRole) {
          _lastRole = role;
          _index = 0;
        }
        final tabs = _tabs(role);
        final cartCount = CartController.instance.count;
        return Scaffold(
          body: IndexedStack(
            index: _index,
            children: [for (final t in tabs) t.$4],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              for (final t in tabs)
                NavigationDestination(
                  icon: t.$3 == 'Cart'
                      ? Badge(
                          isLabelVisible: cartCount > 0,
                          label: Text('$cartCount'),
                          child: Icon(t.$1))
                      : Icon(t.$1),
                  selectedIcon: Icon(t.$2),
                  label: t.$3,
                ),
            ],
          ),
        );
      },
    );
  }
}
