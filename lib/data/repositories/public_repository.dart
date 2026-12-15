import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../models/catalog_models.dart';
import '../../models/commerce_models.dart';
import '../../models/content_models.dart';
import '../../models/course_model.dart';
import '../../models/info_models.dart';
import '../../models/json.dart';

/// API Phase 3 (part 2): instructors, blogs, exam vouchers, exam booking (read
/// part), info pages, careers, help center, certificate check and the public
/// forms (contact, newsletter). No login needed; with a token the server adds
/// "liked" / "in wishlist" flags.
class PublicRepository {
  PublicRepository._();
  static final PublicRepository instance = PublicRepository._();

  final _api = ApiClient.instance;

  // ---------- instructors (F09, F10) ----------

  Future<Paged<InstructorModel>> instructors({int page = 1, String search = ''}) async {
    final res = await _api.v1Get(ApiEndpoints.instructors,
        query: {'page': page, if (search.trim().isNotEmpty) 'search': search.trim()});
    return Paged.from(res.list, res.meta, InstructorModel.fromJson);
  }

  Future<List<InstructorModel>> topInstructors() async =>
      J.objects((await _api.v1Get(ApiEndpoints.topInstructors)).list, InstructorModel.fromJson);

  Future<InstructorProfile> instructor(int id) async =>
      InstructorProfile.fromJson((await _api.v1Get(ApiEndpoints.instructor(id))).map);

  Future<Paged<CourseModel>> instructorCourses(int id, {int page = 1}) async {
    final res = await _api.v1Get(ApiEndpoints.instructorCourses(id), query: {'page': page});
    return Paged.from(res.list, res.meta, CourseModel.fromJson);
  }

  // ---------- blog (F13) ----------

  Future<Paged<BlogModel>> blogs({int page = 1, String search = '', String? category}) async {
    final res = await _api.v1Get(ApiEndpoints.blogs, query: {
      'page': page,
      if (search.trim().isNotEmpty) 'search': search.trim(),
      'category': ?category,
    });
    return Paged.from(res.list, res.meta, BlogModel.fromJson);
  }

  Future<List<BlogCategory>> blogCategories() async => J.objects(
      (await _api.v1Get(ApiEndpoints.blogCategories)).map['categories'], BlogCategory.fromJson);

  Future<BlogDetails> blog(String slugOrId) async =>
      BlogDetails.fromJson((await _api.v1Get(ApiEndpoints.blog(slugOrId))).map);

  // ---------- exam vouchers (F11, F12) ----------

  Future<List<VendorModel>> vendors() async =>
      J.objects((await _api.v1Get(ApiEndpoints.vouchers)).list, VendorModel.fromJson);

  Future<VendorDetails> vendor(int id) async =>
      VendorDetails.fromJson((await _api.v1Get(ApiEndpoints.vendor(id))).map);

  // ---------- exam booking (F14) – read part ----------

  Future<ExamBookingInfo> examBooking() async =>
      ExamBookingInfo.fromJson((await _api.v1Get(ApiEndpoints.examBooking)).map);

  Future<List<ExamSlot>> examSlots(int center, DateTime date) async => J.objects(
      (await _api.v1Get(ApiEndpoints.examSlots,
              query: {'center': center, 'date': ExamBookingInfo.dateKey(date)}))
          .list,
      ExamSlot.fromJson);

  /// The exam price of a course; null amount = no confirmed price (message says why).
  Future<(double?, String, String)> examPrice(int courseId) async {
    final res = await _api.v1Get(ApiEndpoints.examPrice, query: {'course_id': courseId});
    final m = res.map;
    final amount = m['amount'];
    return (
      amount is num ? amount.toDouble() : null,
      '${m['label'] ?? ''}',
      res.message,
    );
  }

  // ---------- info pages (F15, F16) ----------

  Future<AboutData> about() async =>
      AboutData.fromJson((await _api.v1Get(ApiEndpoints.about)).map);

  Future<List<FaqModel>> faq() async =>
      J.objects((await _api.v1Get(ApiEndpoints.faq)).list, faqFromJson);

  Future<PolicyPage> policy(String page) async =>
      PolicyPage.fromJson((await _api.v1Get(ApiEndpoints.policy(page))).map);

  Future<ContactPageData> contactPage() async =>
      ContactPageData.fromJson((await _api.v1Get(ApiEndpoints.contactPage)).map);

  Future<NctaPageData> ncta() async =>
      NctaPageData.fromJson((await _api.v1Get(ApiEndpoints.nctaPage)).map);

  Future<List<JobModel>> careers() async =>
      J.objects((await _api.v1Get(ApiEndpoints.careers)).list, JobModel.fromJson);

  Future<JobDetails> career(int id) async =>
      JobDetails.fromJson((await _api.v1Get(ApiEndpoints.career(id))).map);

  /// POST /v1/careers/{id}/apply (multipart): full_name, email, phone?,
  /// cover_letter?, cv (pdf / doc / docx, 2 MB). Returns the server message.
  Future<String> applyCareer(int id,
          {required String name,
          required String email,
          String phone = '',
          String coverLetter = '',
          required UploadFile cv}) async =>
      (await _api.v1Upload(ApiEndpoints.careerApply(id), fields: {
        'full_name': name.trim(),
        'email': email.trim(),
        if (phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (coverLetter.trim().isNotEmpty) 'cover_letter': coverLetter.trim(),
      }, uploads: {
        'cv': cv
      }))
          .message;

  /// One page of knowledge base groups (+ FAQs on page 1).
  Future<(Paged<HelpGroup>, List<FaqModel>)> helpCenter({int page = 1}) async {
    final res = await _api.v1Get(ApiEndpoints.helpCenter, query: {'page': page});
    final data = HelpCenterData.fromJson(res.map);
    final meta = res.meta;
    return (
      Paged<HelpGroup>(
        data.groups,
        page: (meta?['current_page'] as num?)?.toInt() ?? 1,
        lastPage: (meta?['last_page'] as num?)?.toInt() ?? 1,
        total: (meta?['total'] as num?)?.toInt() ?? data.groups.length,
      ),
      data.faqs,
    );
  }

  Future<HelpArticle> helpArticle(int id) async =>
      HelpArticle.fromJson((await _api.v1Get(ApiEndpoints.helpArticle(id))).map);

  /// Throws ApiException 404 (code not_found) when there is no such certificate.
  Future<CertificateCheck> verifyCertificate(String code) async => CertificateCheck.fromJson(
      (await _api.v1Get(ApiEndpoints.verifyCertificate, query: {'code': code.trim()})).map);

  // ---------- public forms ----------

  /// POST /v1/contact – 422 field errors come back in ApiException.
  Future<String> sendContact({
    required String name,
    required String email,
    required String phone,
    required String subject,
    required String message,
  }) async =>
      (await _api.v1Post(ApiEndpoints.contact, body: {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'subject': subject.trim(),
        'message': message.trim(),
      }))
          .message;

  /// POST /v1/newsletter → the server's message ("subscribed" / "already on our list").
  Future<String> subscribe(String email) async =>
      (await _api.v1Post(ApiEndpoints.newsletter, body: {'email': email.trim()})).message;
}

