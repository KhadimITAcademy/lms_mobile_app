import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../models/account_models.dart';
import '../../models/catalog_models.dart';
import '../../models/content_models.dart';
import '../../models/course_model.dart';
import '../../models/json.dart';

/// Result of a wishlist toggle.
class WishlistToggle {
  final bool inWishlist;
  final int count;
  final String message;
  const WishlistToggle(this.inWishlist, this.count, this.message);
}

/// Result of a blog like.
class BlogLikeResult {
  final bool liked;
  final int likes;
  const BlogLikeResult(this.liked, this.likes);
}

/// API Phase 5.3: profile, password, wishlist, reviews, teachers, live
/// classes, messages, support tickets, become an instructor, blog like /
/// comment. Laravel: Api/V1/AccountController + CommunityController. Paying a
/// live class is the Phase 4 checkout (`CheckoutRequest.liveClass`).
class AccountRepository {
  AccountRepository._();
  static final AccountRepository instance = AccountRepository._();

  final _api = ApiClient.instance;

  // ---------------- profile ----------------

  /// Returns the user JSON (for AuthController).
  Future<Map<String, dynamic>> updateProfile(ProfileDraft d) async =>
      (await _api.v1Upload(ApiEndpoints.profile, fields: d.fields())).map;

  Future<Map<String, dynamic>> updatePhoto(UploadFile photo) async =>
      (await _api.v1Upload(ApiEndpoints.profilePhoto, uploads: {'photo': photo})).map;

  Future<String> changePassword(String current, String next, String confirm) async =>
      (await _api.v1Post(ApiEndpoints.changePassword, body: {
        'current_password': current,
        'new_password': next,
        'confirm_password': confirm,
      }))
          .message;

  // ---------------- wishlist ----------------

  Future<Paged<CourseModel>> wishlist({int page = 1}) async {
    final res = await _api.v1Get(ApiEndpoints.wishlist, query: {'page': page});
    return Paged.from(res.list, res.meta, CourseModel.fromJson);
  }

  Future<WishlistToggle> toggleWishlist(int courseId) async {
    final res = await _api.v1Post(ApiEndpoints.wishlistToggle(courseId));
    return WishlistToggle(
        J.boolean(res.map['in_wishlist']), J.integer(res.map['count']), res.message);
  }

  // ---------------- reviews ----------------

  Future<List<ReviewCourse>> reviews() async =>
      J.objects((await _api.v1Get(ApiEndpoints.myReviews)).list, ReviewCourse.fromJson);

  Future<MyReview> saveReview(int courseId, int rating, String text) async => MyReview.fromJson(
      (await _api.v1Post(ApiEndpoints.saveReview(courseId), body: {'rating': rating, 'review': text})).map);

  Future<String> deleteReview(int id) async => (await _api.v1Delete(ApiEndpoints.review(id))).message;

  // ---------------- become an instructor ----------------

  Future<InstructorApplicationInfo> instructorApplication() async =>
      InstructorApplicationInfo.fromJson((await _api.v1Get(ApiEndpoints.becomeInstructor)).map);

  /// Returns the user JSON (application_status "pending").
  Future<Map<String, dynamic>> applyInstructor(
          {required String phone, required String description, required UploadFile document}) async =>
      (await _api.v1Upload(ApiEndpoints.becomeInstructor,
              fields: {'phone': phone.trim(), 'description': description.trim()}, uploads: {'document': document}))
          .map;

  // ---------------- teachers + live classes ----------------

  Future<TeachersData> teachers({int? category, String? skill, String? search}) async =>
      TeachersData.fromJson((await _api.v1Get(ApiEndpoints.teachers, query: {
        'category': ?category,
        if (skill != null && skill.isNotEmpty) 'skill': skill,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      }))
          .map);

  Future<LiveClassesPage> liveClasses({int page = 1}) async {
    final res = await _api.v1Get(ApiEndpoints.liveClasses, query: {'page': page});
    return LiveClassesPage.from(res.list, res.meta);
  }

  /// The meeting link (only after paying).
  Future<String> joinLive(int id) async => J.str((await _api.v1Post(ApiEndpoints.liveJoin(id))).map['join_url']);

  // ---------------- messages ----------------

  Future<List<ChatThread>> threads() async =>
      J.objects((await _api.v1Get(ApiEndpoints.messages)).list, ChatThread.fromJson);

  Future<List<ChatContact>> contacts() async =>
      J.objects((await _api.v1Get(ApiEndpoints.messageContacts)).list, ChatContact.fromJson);

  /// A student opens the chat with an instructor of their courses; an
  /// instructor ([asInstructor]) with a student of their courses.
  Future<ChatThread> startThread(int userId, {bool asInstructor = false}) async => ChatThread.fromJson((await _api
          .v1Post(asInstructor ? ApiEndpoints.insMessageStart : ApiEndpoints.messageStart, body: {'user_id': userId}))
      .map);

  Future<ChatPage> thread(int id, {int page = 1}) async {
    final res = await _api.v1Get(ApiEndpoints.thread(id), query: {'page': page});
    return ChatPage.from(res.list, res.meta);
  }

  Future<ChatMsg> send(int threadId, String text, {List<UploadFile> files = const []}) async =>
      ChatMsg.fromJson((await _api.v1Upload(ApiEndpoints.thread(threadId), fields: {
        if (text.trim().isNotEmpty) 'message': text.trim(),
      }, uploads: {
        for (var i = 0; i < files.length; i++) 'media_files[$i]': files[i],
      }))
          .map);

  // ---------------- support tickets ----------------

  Future<TicketsData> tickets() async => TicketsData.fromJson((await _api.v1Get(ApiEndpoints.tickets)).map);

  Future<TicketItem> createTicket({required int categoryId, required String subject, required String message}) async =>
      TicketItem.fromJson((await _api.v1Post(ApiEndpoints.tickets,
              body: {'category_id': categoryId, 'subject': subject.trim(), 'message': message.trim()}))
          .map);

  Future<TicketDetail> ticket(int id) async => TicketDetail.fromJson((await _api.v1Get(ApiEndpoints.ticket(id))).map);

  Future<TicketDetail> replyTicket(int id, String message) async =>
      TicketDetail.fromJson((await _api.v1Post(ApiEndpoints.ticketReply(id), body: {'message': message.trim()})).map);

  Future<String> deleteTicket(int id) async => (await _api.v1Delete(ApiEndpoints.ticket(id))).message;

  // ---------------- blog like / comment ----------------

  Future<BlogLikeResult> likeBlog(int blogId) async {
    final m = (await _api.v1Post(ApiEndpoints.blogLike(blogId))).map;
    return BlogLikeResult(J.boolean(m['liked']), J.integer(m['likes']));
  }

  Future<CommentModel> comment(int blogId, String text, {int? parentId}) async => CommentModel.fromJson(J.map(
      (await _api.v1Post(ApiEndpoints.blogComments(blogId), body: {
        'comment': text.trim(),
        'parent_id': ?parentId,
      }))
          .map['comment']));

  Future<CommentModel> editComment(int id, String text) async => CommentModel.fromJson(
      J.map((await _api.v1Put(ApiEndpoints.blogComment(id), body: {'comment': text.trim()})).map['comment']));

  Future<String> deleteComment(int id) async => (await _api.v1Delete(ApiEndpoints.blogComment(id))).message;
}
