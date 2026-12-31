import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../models/account_models.dart';
import '../../models/catalog_models.dart';
import '../../models/checkout_models.dart';
import '../../models/commerce_models.dart';
import '../../models/purchase_models.dart';
import '../../models/content_models.dart';
import '../../models/course_model.dart';
import '../../models/instructor_models.dart';
import '../../views/instructor/instructor_course_views.dart';
import '../../views/instructor/instructor_money_views.dart';
import '../../views/instructor/instructor_other_views.dart';
import '../../views/public/auth_views.dart';
import '../../views/public/blog_views.dart';
import '../../views/public/cart_checkout_views.dart';
import '../../views/public/catalog_views.dart';
import '../../views/public/course_details_view.dart';
import '../../views/public/exam_booking_view.dart';
import '../../views/public/info_views.dart';
import '../../views/public/instructor_public_views.dart';
import '../../views/public/notifications_settings_views.dart';
import '../../views/public/onboarding_view.dart';
import '../../views/public/splash_view.dart';
import '../../views/public/training_view.dart';
import '../../views/public/voucher_views.dart';
import '../../views/shell/main_shell.dart';
import '../../views/student/account_views.dart';
import '../../views/student/communication_views.dart';
import '../../views/student/learning_views.dart';
import '../../views/student/player_quiz_views.dart';
import '../../views/student/purchase_views.dart';
import '../../views/widgets/report_button.dart';
import '../config/feature_flags.dart';

/// All named routes of the app. Screen ids (F.., S.., I..) match the
/// documentation "ITACADEMYLMS Mobile App – Screen Specification".
class AppRoutes {
  AppRoutes._();

  // ---- Frontend (F01 – F24) ----
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const shell = '/shell';
  static const search = '/search';
  static const categories = '/categories';
  static const courseList = '/courses';
  static const courseDetails = '/course';
  static const training = '/training';
  static const becomeInstructorInfo = '/become-instructor';
  static const instructors = '/instructors';
  static const instructorProfile = '/instructor-profile';
  static const vendors = '/vouchers';
  static const vendorVouchers = '/vendor-vouchers';
  static const blogs = '/blogs';
  static const blogDetails = '/blog';
  static const examBooking = '/exam-booking';
  static const certificateVerify = '/certificate-verify';
  static const about = '/about';
  static const contact = '/contact';
  static const careers = '/careers';
  static const faq = '/faq';
  static const helpCenter = '/help-center';
  static const ncta = '/ncta';
  static const legal = '/legal';
  static const cart = '/cart';
  static const checkout = '/checkout';
  static const paymentResult = '/payment-result';
  static const login = '/login';
  static const signup = '/signup';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const notifications = '/notifications';
  static const settings = '/settings';
  static const chatbot = '/chatbot';

  // ---- Student (S01 – S18) ----
  static const studentDashboard = '/student/dashboard';
  static const myCourses = '/student/courses';
  static const player = '/student/player';
  static const quiz = '/student/quiz';
  static const certificates = '/student/certificates';
  static const myTrainings = '/student/trainings';
  static const liveClasses = '/student/live';
  static const teachers = '/student/teachers';
  static const messages = '/student/messages';
  static const chat = '/student/chat';
  static const wishlist = '/student/wishlist';
  static const purchases = '/student/purchases';
  static const invoice = '/student/invoice';
  static const myVouchers = '/student/vouchers';
  static const examBookings = '/student/exam-bookings';
  static const bookingDetails = '/student/booking';
  static const support = '/support';
  static const newTicket = '/support/new';
  static const ticketChat = '/support/ticket';
  static const profileSettings = '/profile-settings';
  static const becomeInstructorApply = '/student/apply-instructor';
  static const giftCourse = '/student/gift';
  static const reviews = '/student/reviews';

  // ---- Instructor (I01 – I17) ----
  static const manageCourses = '/instructor/courses';
  static const courseWizard = '/instructor/course-wizard';
  static const curriculum = '/instructor/curriculum';
  static const quizManage = '/instructor/quiz';
  static const assessments = '/instructor/assessments';
  static const salesReport = '/instructor/sales';
  static const liveManage = '/instructor/live';
  static const liveForm = '/instructor/live-form';
  static const enrolledStudents = '/instructor/students';
  static const earnings = '/instructor/earnings';
  static const payoutSettings = '/instructor/wallets';
  static const resume = '/instructor/resume';
  static const myBlogs = '/instructor/blogs';
  static const blogEditor = '/instructor/blog-editor';

  /// Screens that need a logged-in user.
  static const _protected = {
    notifications, studentDashboard, myCourses, player, quiz, certificates,
    myTrainings, liveClasses, teachers, messages, chat, wishlist, purchases,
    invoice, myVouchers, examBookings, bookingDetails, support, newTicket,
    ticketChat, profileSettings, becomeInstructorApply, giftCourse, reviews,
    manageCourses, courseWizard, curriculum, quizManage, assessments,
    salesReport, liveManage, liveForm, enrolledStudents, earnings,
    payoutSettings, resume, myBlogs, blogEditor,
  };

  /// Closed while [FeatureFlags.chat] is off (they open the home screen).
  static const chatRoutes = {messages, chat, chatbot, support, ticketChat};

  /// Closed while [FeatureFlags.examSales] is off (they open the home screen).
  static const examSalesRoutes = {vendors, vendorVouchers, examBooking, ncta};

  static bool _closed(String name, Object? a) =>
      (!FeatureFlags.chat && chatRoutes.contains(name)) ||
      (!FeatureFlags.reviews && name == reviews) ||
      (!FeatureFlags.examSales &&
          (examSalesRoutes.contains(name) ||
              // paying a voucher or a booking
              (name == checkout &&
                  ((a is CheckoutRequest && a.isExamSale) || (a is OrderData && (a.isVoucher || a.isBooking))))));

  static Route<dynamic> onGenerateRoute(RouteSettings s) {
    final a = s.arguments;
    var name = s.name ?? splash;
    if (_closed(name, a)) name = shell;
    if (_protected.contains(name) && !AuthController.instance.isLoggedIn) {
      name = login;
    }
    final Widget page = switch (name) {
      splash => const SplashView(),
      onboarding => const OnboardingView(),
      shell => const MainShell(),
      search => const SearchView(),
      categories => const CategoriesView(),
      courseList => CourseListView(category: a is CategoryArg ? a : null),
      courseDetails => CourseDetailsView(course: a as CourseModel),
      training => TrainingView(course: a as CourseModel),
      becomeInstructorInfo => const BecomeInstructorInfoView(),
      instructors => const InstructorsView(),
      instructorProfile =>
        InstructorProfileView(instructor: a as InstructorModel),
      vendors => const VendorsView(),
      vendorVouchers => VendorVouchersView(vendor: a as VendorModel),
      blogs => const BlogListView(),
      blogDetails => BlogDetailsView(blog: a as BlogModel),
      examBooking => const ExamBookingView(),
      certificateVerify => const CertificateVerifyView(),
      about => const AboutView(),
      contact => ContactView(report: a is ReportItem ? a : null),
      careers => const CareersView(),
      faq => const FaqView(),
      helpCenter => const HelpCenterView(),
      ncta => const NctaView(),
      legal => LegalView(title: (a as String?) ?? 'Privacy Policy'),
      cart => const CartView(),
      checkout => CheckoutView(args: a == true ? CheckoutRequest.cart(gift: true) : a),
      paymentResult => PaymentResultView(
          result: a is PaymentResult ? a : PaymentResult((a as String?) ?? 'paid')),
      login => const LoginView(),
      signup => SignupView(role: a is String ? a : null),
      forgotPassword => const ForgotPasswordView(),
      resetPassword => ResetPasswordView(email: a as String?),
      notifications => const NotificationsView(),
      settings => const AppSettingsView(),
      chatbot => const ChatbotView(),
      studentDashboard => const StudentDashboardView(),
      myCourses => const MyCoursesView(),
      player => CoursePlayerView(args: PlayerArgs.from(a)),
      quiz => QuizView(quizId: a is int ? a : null),
      certificates => const CertificatesView(),
      myTrainings => const MyTrainingsView(),
      liveClasses => const LiveClassesView(),
      teachers => const TeachersView(),
      messages => const MessagesView(),
      chat => ChatView(target: a is ChatTarget ? a : ChatTarget(name: a is String ? a : '')),
      wishlist => const WishlistView(),
      purchases => const PurchaseHistoryView(),
      invoice => InvoiceView(invoiceId: a as int),
      myVouchers => const MyVouchersView(),
      examBookings => const ExamBookingsView(),
      bookingDetails => BookingDetailsView(booking: a as BookingRef),
      support => const SupportView(),
      newTicket => NewTicketView(
          categories: a is List<TicketCategory> ? a : null, report: a is ReportItem ? a : null),
      ticketChat => TicketChatView(ticketId: a as int),
      profileSettings => const ProfileSettingsView(),
      becomeInstructorApply => const BecomeInstructorApplyView(),
      giftCourse => CheckoutView(args: CheckoutRequest.cart(gift: true)),
      reviews => const ReviewsView(),
      manageCourses => const ManageCoursesView(),
      courseWizard => CourseWizardView(courseId: a is int ? a : null),
      curriculum => CurriculumView(course: a is IdTitle ? a : null),
      quizManage => QuizManageView(args: a is QuizManageArgs ? a : null),
      assessments => const AssessmentsView(),
      salesReport => const SalesReportView(),
      liveManage => const LiveManageView(),
      liveForm => LiveClassFormView(args: a is LiveFormArgs ? a : null),
      enrolledStudents => const EnrolledStudentsView(),
      earnings => const EarningsView(),
      payoutSettings => const PayoutSettingsView(),
      resume => const ResumeView(),
      myBlogs => const MyBlogsView(),
      blogEditor => BlogEditorView(args: a is BlogEditorArgs ? a : null),
      _ => const MainShell(),
    };
    return MaterialPageRoute(builder: (_) => page, settings: s);
  }
}

extension NavX on BuildContext {
  Future<T?> go<T>(String route, [Object? args]) =>
      Navigator.of(this).pushNamed<T>(route, arguments: args);

  /// Clears the stack and opens the shell (used after login / logout).
  void goShell() => Navigator.of(this)
      .pushNamedAndRemoveUntil(AppRoutes.shell, (r) => false);

  /// Returns true when logged in, otherwise opens Log In.
  bool requireLogin() {
    if (AuthController.instance.isLoggedIn) return true;
    go(AppRoutes.login);
    return false;
  }
}
