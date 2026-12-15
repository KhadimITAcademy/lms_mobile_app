/// All API paths, relative to AppConfig.apiUrl (".../api").
///
/// Only the new mobile API /api/v1 (itacademylms/routes/api_v1.php).
/// Answers: {success, message, data, meta}; errors {success: false, message,
/// code?, errors?}. The old /api routes (routes/api.php → ApiController) are
/// not used by the app: that group has no real login check.
class ApiEndpoints {
  ApiEndpoints._();

  // ---------- Phase 1: app start-up (no token) ----------
  static const ping = '/v1/ping';
  static const appSettings = '/v1/app/settings';

  // ---------- Phase 2: auth ----------
  static const checkTaken = '/v1/auth/check'; // POST type (email|username), value
  static const otpSend = '/v1/auth/otp/send'; // POST email
  static const otpVerify = '/v1/auth/otp/verify'; // POST email, otp_code
  static const register = '/v1/auth/register'; // POST name, username, email, password, otp_code, phone?
  static const login = '/v1/auth/login'; // POST email, password, device_name
  static const appleLogin = '/v1/auth/apple'; // POST identity_token, nonce, given_name?, family_name?, device_name
  static const forgotPassword = '/v1/auth/forgot-password'; // POST email
  static const resetPassword = '/v1/auth/reset-password'; // POST token, email, password, password_confirmation
  static const me = '/v1/auth/me'; // GET (token)
  static const logout = '/v1/auth/logout'; // POST (token)
  static const deleteAccount = '/v1/auth/delete-account'; // POST password (token)

  // ---------- Phase 3: public data (no token needed; a token adds wishlist / enrolled flags) ----------
  static const home = '/v1/home';
  static const categories = '/v1/categories'; // ?search, sort, page
  static const courses = '/v1/courses'; // ?search, category, price, level, language, rating, sort, page
  static const courseFilters = '/v1/courses/filters';
  static const courseSuggestions = '/v1/courses/suggestions'; // ?q
  static String course(String slug) => '/v1/courses/${Uri.encodeComponent(slug)}';
  static String courseReviews(String slug) => '${course(slug)}/reviews';
  static const instructors = '/v1/instructors'; // ?search, page
  static const topInstructors = '/v1/instructors/top';
  static String instructor(int id) => '/v1/instructors/$id';
  static String instructorCourses(int id) => '/v1/instructors/$id/courses';
  static const blogs = '/v1/blogs'; // ?search, category, page
  static const blogCategories = '/v1/blogs/categories';
  static String blog(String slug) => '/v1/blogs/${Uri.encodeComponent(slug)}';
  static const vouchers = '/v1/vouchers';
  static String vendor(int id) => '/v1/vouchers/$id';
  static const examBooking = '/v1/exam-booking';
  static const examSlots = '/v1/exam-booking/slots'; // ?center, date
  static const examPrice = '/v1/exam-booking/price'; // ?course_id
  static const about = '/v1/pages/about';
  static const faq = '/v1/pages/faq';
  static String policy(String page) => '/v1/pages/policy/$page'; // privacy | refund | terms | cookie
  static const contactPage = '/v1/pages/contact';
  static const nctaPage = '/v1/pages/ncta';
  static const careers = '/v1/careers';
  static String career(int id) => '/v1/careers/$id';
  static String careerApply(int id) => '/v1/careers/$id/apply'; // multipart
  static const helpCenter = '/v1/help-center';
  static String helpArticle(int id) => '/v1/help-center/articles/$id';
  static const verifyCertificate = '/v1/certificates/verify'; // ?code
  static const contact = '/v1/contact'; // POST name, email, phone, subject, message
  static const newsletter = '/v1/newsletter'; // POST email

  // ---------- Phase 4: cart / checkout / bookings ----------
  static const cart = '/v1/cart'; // GET ?coupon, course_ids[], training_ids[] (student)
  static const guestCart = '/v1/cart/guest'; // GET ?course_ids[], coupon (guest checkout on)
  static String cartItem(int courseId) => '/v1/cart/$courseId'; // POST add · DELETE remove
  static String enrollFree(int courseId) => '/v1/courses/$courseId/enroll-free'; // POST
  static String voucherRequest(int courseId) => '/v1/courses/$courseId/voucher-request'; // POST
  static String voucherCheckout(int voucherId) => '/v1/vouchers/$voucherId/checkout'; // GET
  static const trainingOptions = '/v1/checkout/training-options'; // GET times + time zones
  static const checkoutStart = '/v1/checkout/start'; // POST type + fields → order
  static const checkoutGuest = '/v1/checkout/guest'; // POST name, email, phone, address, gateway …
  static String order(String ref) => '/v1/checkout/orders/$ref'; // GET status
  static String orderPay(String ref) => '/v1/checkout/orders/$ref/pay'; // POST gateway → payment_url
  static String orderOffline(String ref) => '/v1/checkout/orders/$ref/offline'; // multipart receipt
  // Google Play Billing (Android app only)
  static String orderGooglePlay(String ref) => '/v1/checkout/orders/$ref/google-play'; // GET product
  static String orderGooglePlayVerify(String ref) => '/v1/checkout/orders/$ref/google-play/verify'; // POST token
  // Apple In-App Purchase (iOS app only)
  static String orderAppStore(String ref) => '/v1/checkout/orders/$ref/app-store'; // GET product + account token
  static String orderAppStoreVerify(String ref) => '/v1/checkout/orders/$ref/app-store/verify'; // POST transaction id
  static const examBookingSubmit = '/v1/exam-booking'; // POST multipart (documents[0..n])
  static const nctaSubmit = '/v1/ncta'; // POST multipart (documents[cnic], documents[approval])

  // ---------- Phase 5.1: student learning ----------
  static const studentDashboard = '/v1/student/dashboard';
  static const myCourses = '/v1/student/courses'; // ?search, category, sort, page
  static String player(int courseId) => '/v1/student/courses/$courseId/player'; // ?lesson_id
  static String certificateRequest(int courseId) => '/v1/student/courses/$courseId/certificate-request';
  static String lessonProgress(int lessonId) => '/v1/student/lessons/$lessonId/progress'; // POST current, total
  static String lessonComplete(int lessonId) => '/v1/student/lessons/$lessonId/complete'; // POST (toggle)
  static String quiz(int quizId) => '/v1/student/quizzes/$quizId';
  static String quizSubmit(int quizId) => '/v1/student/quizzes/$quizId/submit';
  static String quizResult(int quizId, int submissionId) => '/v1/student/quizzes/$quizId/results/$submissionId';
  static const myCertificates = '/v1/student/certificates';

  // ---------- Phase 5.2: student purchases ----------
  static const purchases = '/v1/student/purchases'; // ?page
  static String invoice(int id) => '/v1/student/invoices/$id';
  static const myVouchers = '/v1/student/vouchers';
  static const myExamBookings = '/v1/student/exam-bookings'; // ?page (+ NCTA bookings)
  static String myExamBooking(String no) => '/v1/student/exam-bookings/${Uri.encodeComponent(no)}';
  static String myNctaBooking(String no) => '/v1/student/ncta-bookings/${Uri.encodeComponent(no)}';
  static const myTrainings = '/v1/student/trainings';

  // ---------- Phase 5.3: student account ----------
  static const profile = '/v1/student/profile'; // POST multipart: name, phone, website, facebook, twitter, linkedin, skills[], biography
  static const profilePhoto = '/v1/student/profile/photo'; // POST multipart photo
  static const changePassword = '/v1/student/password'; // POST current_password, new_password, confirm_password
  static const wishlist = '/v1/student/wishlist'; // GET ?page
  static String wishlistToggle(int courseId) => '/v1/student/wishlist/$courseId'; // POST (add / remove)
  static const myReviews = '/v1/student/reviews';
  static String saveReview(int courseId) => '/v1/student/courses/$courseId/review'; // POST rating, review
  static String review(int id) => '/v1/student/reviews/$id'; // DELETE
  static const becomeInstructor = '/v1/student/become-instructor'; // GET info · POST multipart phone, description, document
  static const teachers = '/v1/student/teachers'; // ?category, skill, search
  static const liveClasses = '/v1/student/live-classes'; // ?page (meta.upcoming)
  static String liveJoin(int id) => '/v1/student/live-classes/$id/join'; // POST → join_url
  static const messages = '/v1/student/messages';
  static const messageContacts = '/v1/student/messages/contacts';
  static const messageStart = '/v1/student/messages/start'; // POST user_id
  static String thread(int id) => '/v1/student/messages/$id'; // GET ?page · POST message, media_files[]
  static const tickets = '/v1/student/tickets'; // GET · POST category_id, subject, message
  static String ticket(int id) => '/v1/student/tickets/$id'; // GET · DELETE
  static String ticketReply(int id) => '/v1/student/tickets/$id/reply'; // POST message
  static String blogLike(int id) => '/v1/blogs/$id/like'; // POST (toggle)
  static String blogComments(int id) => '/v1/blogs/$id/comments'; // POST comment, parent_id?
  static String blogComment(int id) => '/v1/blogs/comments/$id'; // PUT comment · DELETE

  // ---------- Phase 6: instructor panel ----------
  static const insDashboard = '/v1/instructor/dashboard';
  static const insCourseForm = '/v1/instructor/course-form';
  static const insCourses = '/v1/instructor/courses'; // GET ?status, price, category, search, page · POST multipart (new)
  static String insCourse(int id) => '/v1/instructor/courses/$id'; // GET · POST multipart (update) · DELETE
  static String insCourseStatus(int id) => '/v1/instructor/courses/$id/status'; // POST status: draft | pending | private
  static String insCourseDuplicate(int id) => '/v1/instructor/courses/$id/duplicate';
  static String insCurriculum(int courseId) => '/v1/instructor/courses/$courseId/curriculum';
  static String insSections(int courseId) => '/v1/instructor/courses/$courseId/sections'; // POST title
  static String insSectionsSort(int courseId) => '/v1/instructor/courses/$courseId/sections/sort'; // POST ids[]
  static String insSection(int id) => '/v1/instructor/sections/$id'; // PUT title · DELETE
  static String insLessons(int sectionId) => '/v1/instructor/sections/$sectionId/lessons'; // POST multipart
  static String insLessonsSort(int sectionId) => '/v1/instructor/sections/$sectionId/lessons/sort'; // POST ids[]
  static String insLesson(int id) => '/v1/instructor/lessons/$id'; // POST multipart (update) · DELETE
  static String insQuiz(int lessonId) => '/v1/instructor/lessons/$lessonId/quiz'; // GET · POST settings
  static String insQuestions(int quizId) => '/v1/instructor/quizzes/$quizId/questions'; // POST
  static String insQuestionsSort(int quizId) => '/v1/instructor/quizzes/$quizId/questions/sort';
  static String insQuestion(int id) => '/v1/instructor/questions/$id'; // PUT · DELETE
  static const insAssessments = '/v1/instructor/assessments';
  static const insSales = '/v1/instructor/sales'; // ?from, to, page
  static const insPayouts = '/v1/instructor/payouts'; // GET ?from, to, page · POST amount, wallet_id | wallet_type + wallet_address
  static String insPayout(int id) => '/v1/instructor/payouts/$id'; // DELETE (cancel pending)
  static const insWallets = '/v1/instructor/wallets'; // GET · POST wallet_type, address
  static String insWallet(int id) => '/v1/instructor/wallets/$id'; // DELETE
  static const insStudents = '/v1/instructor/students'; // ?course, search, page
  static const insLive = '/v1/instructor/live-classes'; // GET ?tab=upcoming|archive, search, page · POST
  static String insLiveClass(int id) => '/v1/instructor/live-classes/$id'; // PUT · DELETE
  static String insLiveStart(int id) => '/v1/instructor/live-classes/$id/start'; // POST → start_url
  static const insResume = '/v1/instructor/resume';
  static const insEducation = '/v1/instructor/resume/education'; // POST
  static String insEducationAt(int index) => '/v1/instructor/resume/education/$index'; // PUT · DELETE
  static const insAbout = '/v1/instructor/about'; // POST about, video_url
  static const insMessageStart = '/v1/instructor/messages/start'; // POST user_id (a student of my courses)
  static const insBlogs = '/v1/instructor/blogs'; // GET ?status, search, page · POST multipart (new)
  static String insBlog(int id) => '/v1/instructor/blogs/$id'; // POST multipart (update) · DELETE

  // ---------- Phase 7: in-app notifications (student + instructor, read only) ----------
  static const notifications = '/v1/notifications'; // GET ?page (20 a page, newest first)
  static const notificationsSummary = '/v1/notifications/summary'; // GET ?after=last seen id → unread, latest_id
}
