import 'dart:convert';

import 'package:http/http.dart' as http;

/// Phase 6: the fake /api/v1/instructor/* answers for widget tests (shapes
/// like Api/V1/InstructorCourseController + InstructorPanelController).
/// Pictures are empty strings, so no network images load in tests.

const fakeCourseId = 501;
const fakeSectionId = 61;
const fakeLessonId = 71;
const fakeInsQuizId = 81;

Map<String, dynamic> fakeInsCourseJson({int id = fakeCourseId, String status = 'active', String title = 'Security+ Bootcamp'}) => {
      'id': id,
      'title': title,
      'slug': 'security-plus-bootcamp-$id',
      'thumbnail': '',
      'category': {'id': 3, 'title': 'Cybersecurity'},
      'status': status,
      'status_label': switch (status) {
        'active' => 'Active',
        'pending' => 'In review',
        'draft' => 'Draft',
        _ => status,
      },
      'is_paid': true,
      'price': 50,
      'discounted_price': 40,
      'price_text': '\$40',
      'old_price_text': '\$50',
      'students': 12,
      'lessons': 3,
      'sections': 2,
      'rating': 4.6,
      'url': 'https://example.test/course/security-plus-bootcamp-$id',
      'created_at': '2026-11-01T10:00:00+05:00',
      'updated_at': '2026-12-01T10:00:00+05:00',
    };

Map<String, dynamic> fakeCourseDetailJson([int id = fakeCourseId]) => {
      ...fakeInsCourseJson(id: id, status: id == 502 ? 'draft' : 'active'),
      'sub_title': 'Pass SY0-701',
      'short_description': 'Everything for the exam.',
      'description': 'Line one\n\nLine two',
      'category_id': 3,
      'level': 'beginner',
      'language': 'english',
      'discount_flag': true,
      'expiry_months': null,
      'requirements': ['A PC'],
      'outcomes': ['Pass the exam'],
      'who_this_course_is_for': ['Beginners'],
      'includes': ['Videos'],
      'has_thumbnail': true,
      'banner': null,
      'preview': 'https://youtu.be/x',
      'preview_type': 'link',
      'enable_drip_content': false,
      'drip': {
        'lesson_completion_role': 'percentage',
        'minimum_duration': '00:00:00',
        'minimum_percentage': 0,
        'locked_lesson_message': '',
      },
      'meta_title': '',
      'meta_description': '',
    };

Map<String, dynamic> _lesson(int id, int section, String title, {bool quiz = false}) => {
      'id': id,
      'section_id': section,
      'title': title,
      'type': 'video',
      'video_type': 'google_drive',
      'has_video': true,
      'video_link': 'https://drive.google.com/file/d/x/view',
      'duration': '00:12:30',
      'description': 'About $title',
      'summary': '',
      'files': [
        {'path': 'uploads/lesson_file/documents/a.pdf', 'name': 'a.pdf', 'type': 'pdf', 'url': 'https://example.test/a.pdf'},
      ],
      'quiz': quiz ? {'id': fakeInsQuizId, 'title': 'Quiz 1', 'questions': 3} : null,
      'sort': 1,
    };

Map<String, dynamic> fakeCurriculumJson() => {
      'course': {'id': fakeCourseId, 'title': 'Security+ Bootcamp', 'status': 'active', 'status_label': 'Active'},
      'sections': [
        {
          'id': fakeSectionId,
          'title': 'Introduction',
          'lessons': [_lesson(fakeLessonId, fakeSectionId, 'CIA triad', quiz: true), _lesson(72, fakeSectionId, 'Threat actors')],
        },
        {'id': 62, 'title': 'Network security', 'lessons': [_lesson(73, 62, 'Firewalls')]},
      ],
      'loose_lessons': [],
    };

Map<String, dynamic> fakeQuizJson() => {
      'lesson': {'id': fakeLessonId, 'title': 'CIA triad', 'course_id': fakeCourseId},
      'quiz': {'id': fakeInsQuizId, 'title': 'Quiz 1', 'total_mark': 10, 'pass_mark': 5, 'retake': 2, 'duration': '00:10:00'},
      'questions': [
        {'id': 91, 'title': 'Which one is confidentiality?', 'type': 'mcq', 'options': ['Encryption', 'Hashing', 'Backups'], 'answer': ['Encryption'], 'sort': 1},
        {'id': 92, 'title': 'Hashing gives integrity.', 'type': 'true_false', 'options': [], 'answer': 'true', 'sort': 2},
        {'id': 93, 'title': 'The C in CIA is ______.', 'type': 'fill_blanks', 'options': [], 'answer': ['Confidentiality'], 'sort': 3},
      ],
      'results': [
        {
          'user': {'id': 7, 'name': 'Sara Khan', 'email': 'sara@example.test', 'photo': ''},
          'attempts': [
            {'id': 1, 'attempt': 1, 'right': 1, 'wrong': 2, 'mark': 3.33, 'passed': false, 'date': '2026-12-02T10:00:00+05:00'},
            {'id': 2, 'attempt': 2, 'right': 3, 'wrong': 0, 'mark': 10, 'passed': true, 'date': '2026-12-03T10:00:00+05:00'},
          ],
        },
      ],
    };

const fakeWalletTypes = [
  {'key': 'usdt_trc20', 'name': 'USDT', 'network': 'TRC20 (Tron)', 'label': 'USDT · TRC20 (Tron)', 'color': '#26A17B', 'example': 'T…', 'pattern': r'^T[1-9A-HJ-NP-Za-km-z]{33}$'},
  {'key': 'btc', 'name': 'Bitcoin', 'network': 'BTC', 'label': 'Bitcoin · BTC', 'color': '#F7931A', 'example': 'bc1…', 'pattern': r'^(bc1[a-z0-9]{25,62}|[13][a-km-zA-HJ-NP-Z1-9]{25,34})$'},
  {'key': 'eth', 'name': 'Ethereum', 'network': 'ERC20 (Ethereum)', 'label': 'Ethereum · ERC20', 'color': '#627EEA', 'example': '0x…', 'pattern': r'^0x[a-fA-F0-9]{40}$'},
];

const fakeWallet = {'id': 4, 'type': 'usdt_trc20', 'label': 'USDT · TRC20 (Tron)', 'address': 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t', 'short_address': 'TR7N…Lj6t'};

/// Set by tests: a pending payout request (the withdraw button is off).
bool fakeHasPendingPayout = false;

/// Set by tests: the admin turned instructor blogs off (403 blogs_off).
bool fakeBlogsOff = false;

Map<String, dynamic> _payout(int id, String status) => {
      'id': id,
      'amount': 100,
      'amount_text': '\$100',
      'wallet': 'USDT · TRC20 (Tron)',
      'wallet_type': 'usdt_trc20',
      'address': fakeWallet['address'],
      'short_address': 'TR7N…Lj6t',
      'status': status,
      'transaction_id': status == 'paid' ? 'abc123' : null,
      'tx_url': status == 'paid' ? 'https://tronscan.org/#/transaction/abc123' : null,
      'admin_note': status == 'rejected' ? 'Wrong address' : null,
      'can_cancel': status == 'pending',
      'date': '2026-12-01T10:00:00+05:00',
    };

Map<String, dynamic> _live(int id, String state) => {
      'id': id,
      'title': state == 'ended' ? 'Old Q&A' : 'Security+ Q&A',
      'description': 'Ask anything',
      'category': {'id': 3, 'title': 'Cybersecurity'},
      'course': {'id': fakeCourseId, 'title': 'Security+ Bootcamp'},
      'class_date': '2027-01-10',
      'start_time': '19:00',
      'starts_at': '2027-01-10T19:00:00+05:00',
      'ends_at': '2027-01-10T20:00:00+05:00',
      'date_text': 'Sun, 10 Jan 2027',
      'time_text': '7:00 PM - 8:00 PM',
      'duration': 60,
      'price': 10,
      'price_text': '\$10',
      'state': state,
      'paid_students': state == 'ended' ? 3 : 0,
      'has_meeting': true,
    };

Map<String, dynamic> _blog(int id, String status) => {
      'id': id,
      'title': status == 'published' ? 'Five SOC tools' : 'CySA+ study plan',
      'slug': 'blog-$id',
      'category': {'id': 1, 'title': 'Cybersecurity'},
      'category_id': 1,
      'keywords': ['soc', 'tools'],
      'description': 'Para one\n\nPara two',
      'thumbnail': null,
      'banner': null,
      'status': status,
      'views': 12,
      'url': status == 'published' ? 'https://example.test/blog/blog-$id' : null,
      'date': '2026-12-01T10:00:00+05:00',
    };

Map<String, dynamic> _meta(int total, [Map<String, dynamic> extra = const {}]) =>
    {'current_page': 1, 'last_page': 1, 'per_page': 20, 'total': total, ...extra};

/// The answer of one /v1/instructor/* call, or null for any other address.
http.Response? instructorResponse(http.Request req) {
  final path = req.url.path;
  if (!path.contains('/v1/instructor/')) return null;
  final method = req.method;
  final post = method == 'POST', put = method == 'PUT', del = method == 'DELETE';
  http.Response answer(Object? data, {int status = 200, String message = 'OK', String? code, Map<String, dynamic>? meta}) =>
      http.Response(
        jsonEncode({'success': status < 300, 'message': message, 'data': data, 'meta': ?meta, 'code': ?code}),
        status,
        headers: {'content-type': 'application/json'},
      );
  bool at(String p) => RegExp('/v1/instructor/$p\$').hasMatch(path);

  // ---------------- 6.1
  if (at('dashboard')) {
    return answer({
      'stats': {'courses': 2, 'active': 1, 'draft': 1, 'students': 12, 'new_students': 3, 'lessons': 3},
      'balance': 250.5,
      'balance_text': '\$250.50',
      'total_payout': 100,
      'revenue': {
        'labels': ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
        'this_year': [0, 0, 0, 0, 0, 0, 0, 0, 40, 80, 120, 60],
        'last_year': List.filled(12, 0),
        'total_this_year': 300,
        'total_text': '\$300',
      },
      'profile_views': {
        'labels': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        'this_week': [3, 5, 2, 6, 7, 4, 8],
        'last_week': [2, 3, 2, 4, 5, 3, 6],
        'last_week_labels': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      },
      'rating': {
        'overall': 4.6,
        'reviews': 9,
        'breakdown': [
          {'stars': 5, 'percent': 70},
          {'stars': 4, 'percent': 20},
          {'stars': 3, 'percent': 10},
          {'stars': 2, 'percent': 0},
          {'stars': 1, 'percent': 0},
        ],
        'trend_labels': ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
        'trend': [4.2, 4.4, 4.5, 4.5, 4.6, 4.6],
      },
      'activities': [
        {'title': 'New enrolment', 'text': 'Sara enrolled in Security+ Bootcamp', 'date': '2026-12-09T10:00:00+05:00'},
      ],
    });
  }
  if (at('course-form')) {
    return answer({
      'categories': [
        {'id': 3, 'title': 'Cybersecurity', 'children': [{'id': 9, 'title': 'CompTIA'}]},
        {'id': 4, 'title': 'Cloud', 'children': []},
      ],
      'languages': [{'value': 'english', 'label': 'English'}, {'value': 'urdu', 'label': 'Urdu'}],
      'levels': [
        {'value': 'beginner', 'label': 'Beginner'},
        {'value': 'intermediate', 'label': 'Intermediate'},
        {'value': 'advanced', 'label': 'Advanced'},
      ],
      'statuses': [],
      'thumbnail': {'width': 400, 'height': 267, 'types': ['jpg', 'jpeg', 'png']},
      'video': {'types': ['mp4'], 'max_mb': 1024},
      'document_types': ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
    });
  }
  if (at('courses') && post) {
    return answer(fakeCourseDetailJson(503), status: 201, message: 'Course created as a draft.');
  }
  if (at('courses')) {
    final list = [fakeInsCourseJson(), fakeInsCourseJson(id: 502, status: 'draft', title: 'Cloud Basics')];
    return answer(list, meta: _meta(2, {
      'counts': {'all': 2, 'active': 1, 'pending': 0, 'draft': 1, 'private': 0, 'upcoming': 0, 'inactive': 0, 'paid': 2, 'free': 0},
    }));
  }
  final course = RegExp(r'/v1/instructor/courses/(\d+)$').firstMatch(path);
  if (course != null) {
    final id = int.parse(course.group(1)!);
    if (del) return answer(null, message: 'Course deleted successfully');
    if (post) return answer(fakeCourseDetailJson(id), message: 'Course updated successfully');
    return answer(fakeCourseDetailJson(id));
  }
  if (RegExp(r'/courses/\d+/status$').hasMatch(path)) {
    final status = (jsonDecode(req.body) as Map)['status'];
    if (status == 'pending') {
      return answer({'id': fakeCourseId, 'status': 'pending', 'status_label': 'In review'},
          message: 'Course sent for review. The admin will publish it.');
    }
    return answer({'id': fakeCourseId, 'status': status, 'status_label': status}, message: 'Course saved as a draft.');
  }
  if (RegExp(r'/courses/\d+/duplicate$').hasMatch(path)) {
    return answer(fakeInsCourseJson(id: 504, status: 'draft'), status: 201, message: 'Course duplicated.');
  }
  if (RegExp(r'/courses/\d+/curriculum$').hasMatch(path)) return answer(fakeCurriculumJson());
  if (RegExp(r'/courses/\d+/sections/sort$').hasMatch(path)) return answer(null, message: 'Sections have been sorted.');
  if (RegExp(r'/courses/\d+/sections$').hasMatch(path) && post) {
    final title = (jsonDecode(req.body) as Map)['title'];
    if (title == 'Introduction') {
      return answer(null, status: 422, message: 'Section already exists.', code: 'duplicate');
    }
    return answer({'id': 63, 'title': title, 'lessons': []}, status: 201, message: 'Section added successfully');
  }
  if (RegExp(r'/sections/\d+$').hasMatch(path)) {
    if (del) return answer(null, message: 'Delete successfully');
    if (put) return answer({'id': fakeSectionId, 'title': 'Renamed'}, message: 'Updated successfully');
  }
  if (RegExp(r'/sections/\d+/lessons/sort$').hasMatch(path)) return answer(null, message: 'Lessons have been sorted.');
  if (RegExp(r'/sections/\d+/lessons$').hasMatch(path) && post) {
    return answer(_lesson(74, fakeSectionId, 'New lesson'), status: 201, message: 'Lesson added successfully');
  }
  if (RegExp(r'/lessons/\d+$').hasMatch(path)) {
    if (del) return answer(null, message: 'Lesson deleted successfully');
    if (post) return answer(_lesson(fakeLessonId, fakeSectionId, 'CIA triad'), message: 'Lesson updated successfully');
  }
  if (RegExp(r'/lessons/\d+/quiz$').hasMatch(path)) {
    return answer(fakeQuizJson(), message: post ? 'Quiz updated.' : 'OK');
  }
  if (RegExp(r'/quizzes/\d+/questions/sort$').hasMatch(path)) return answer(null, message: 'Questions has been sorted.');
  if (RegExp(r'/quizzes/\d+/questions$').hasMatch(path) && post) {
    final b = jsonDecode(req.body) as Map;
    return answer({'id': 94, 'title': b['title'], 'type': b['type'], 'options': b['options'] ?? [], 'answer': b['answer'], 'sort': 4},
        status: 201, message: 'Question has been added.');
  }
  if (RegExp(r'/questions/\d+$').hasMatch(path)) {
    if (del) return answer(null, message: 'Question has been deleted.');
    final b = jsonDecode(req.body) as Map;
    return answer({'id': 92, 'title': b['title'], 'type': b['type'], 'options': b['options'] ?? [], 'answer': b['answer'], 'sort': 2},
        message: 'Question has been updated.');
  }
  if (at('assessments')) {
    return answer([
      {
        'course': {'id': fakeCourseId, 'title': 'Security+ Bootcamp', 'thumbnail': '', 'status': 'active'},
        'quizzes': [
          {
            'id': fakeInsQuizId,
            'title': 'Quiz 1',
            'lesson': {'id': fakeLessonId, 'title': 'CIA triad'},
            'section': 'Introduction',
            'questions': 3,
            'participants': 1,
            'total_mark': 10,
            'pass_mark': 5,
          },
        ],
      },
    ]);
  }

  // ---------------- 6.2
  if (at('sales')) {
    return answer([
      {
        'id': 1,
        'course': {'id': fakeCourseId, 'title': 'Security+ Bootcamp', 'thumbnail': ''},
        'student': {'name': 'Sara Khan', 'photo': ''},
        'amount': 40,
        'amount_text': '\$40',
        'revenue': 28,
        'revenue_text': '\$28',
        'payment_type': 'Stripe',
        'invoice': 'INV-0001',
        'date': '2026-12-02T10:00:00+05:00',
      },
    ], meta: _meta(1, {'sales': 1, 'amount_text': '\$40', 'revenue': 28, 'revenue_text': '\$28'}));
  }
  if (at('payouts') && post) {
    return answer(_payout(9, 'pending'), status: 201, message: 'Your withdrawal request has been submitted.');
  }
  if (at('payouts')) {
    return answer([if (fakeHasPendingPayout) _payout(8, 'pending'), _payout(5, 'paid'), _payout(3, 'rejected')],
        meta: _meta(fakeHasPendingPayout ? 3 : 2, {
          'balance': 250.5,
          'balance_text': '\$250.50',
          'total_revenue': 350.5,
          'total_revenue_text': '\$350.50',
          'total_payout': 100,
          'total_payout_text': '\$100',
          'pending': fakeHasPendingPayout ? _payout(8, 'pending') : null,
          'can_request': !fakeHasPendingPayout,
          'wallets': [fakeWallet],
          'wallet_types': fakeWalletTypes,
        }));
  }
  if (RegExp(r'/payouts/\d+$').hasMatch(path) && del) return answer(null, message: 'Your request has been deleted.');
  if (at('wallets') && post) return answer(fakeWallet, message: 'Wallet saved');
  if (at('wallets')) return answer({'wallets': [fakeWallet], 'wallet_types': fakeWalletTypes});
  if (RegExp(r'/wallets/\d+$').hasMatch(path) && del) return answer(null, message: 'Wallet removed');
  if (at('students')) {
    return answer([
      {
        'id': 7,
        'name': 'Sara Khan',
        'email': 'sara@example.test',
        'phone': '',
        'photo': '',
        'courses': [
          {'id': fakeCourseId, 'title': 'Security+ Bootcamp', 'enrolled_at': '2026-12-01T10:00:00+05:00'},
        ],
      },
    ], meta: _meta(1, {
      'courses': [
        {'id': fakeCourseId, 'title': 'Security+ Bootcamp'},
      ],
    }));
  }
  if (at('messages/start') && post) {
    return answer({'id': 12, 'user': {'id': 7, 'name': 'Sara Khan', 'photo': '', 'role': 'student'}, 'last_message': '', 'unread': 0}, status: 201);
  }

  // ---------------- 6.3
  if (at('live-classes') && post) return answer(_live(33, 'upcoming'), status: 201, message: 'Live class created successfully.');
  if (at('live-classes')) {
    final archive = req.url.queryParameters['tab'] == 'archive';
    return answer([_live(archive ? 30 : 31, archive ? 'ended' : 'upcoming')], meta: _meta(1, {
      'categories': [
        {'id': 3, 'title': 'Cybersecurity'},
        {'id': 4, 'title': 'Cloud'},
      ],
      'courses': [
        {'id': fakeCourseId, 'title': 'Security+ Bootcamp'},
      ],
      'zoom_ready': true,
    }));
  }
  if (RegExp(r'/live-classes/\d+/start$').hasMatch(path)) {
    return answer({'start_url': 'https://zoom.us/s/1', 'join_url': 'https://zoom.us/j/1', 'meeting_id': '1'});
  }
  if (RegExp(r'/live-classes/\d+$').hasMatch(path)) {
    if (del) return answer(null, message: 'Live class deleted successfully.');
    return answer(_live(31, 'upcoming'), message: 'Live class updated successfully.');
  }
  if (at('resume')) {
    return answer({
      'educations': [
        {
          'index': 0,
          'title': 'BSc Computer Science',
          'institute': 'FAST',
          'country': 'Pakistan',
          'city': 'Karachi',
          'start_date': '2015-09-01',
          'end_date': '2019-06-30',
          'status': 'completed',
          'description': 'Networks and security',
        },
      ],
      'about': 'I teach security.',
      'video_url': '',
    });
  }
  if (at('resume/education') && post) return answer({'educations': []}, status: 201, message: 'Education added successfully.');
  if (RegExp(r'/resume/education/\d+$').hasMatch(path)) {
    return answer({'educations': []}, message: del ? 'Education deleted successfully.' : 'Education updated successfully.');
  }
  if (at('about') && post) return answer({'id': 2}, message: 'Your changes has been saved.');
  if (path.contains('/v1/instructor/blogs') && fakeBlogsOff) {
    return answer(null, status: 403, message: 'Instructor blogs are turned off by the admin.', code: 'blogs_off');
  }
  if (at('blogs') && post) {
    return answer(_blog(17, 'pending'), status: 201, message: 'Blog added successfully It will be shown after the admin approves it.');
  }
  if (at('blogs')) {
    return answer([_blog(16, 'published'), _blog(17, 'pending')], meta: _meta(2, {
      'categories': [
        {'id': 1, 'title': 'Cybersecurity'},
        {'id': 2, 'title': 'Cloud'},
      ],
    }));
  }
  if (RegExp(r'/blogs/\d+$').hasMatch(path)) {
    if (del) return answer(null, message: 'Blog deleted successfully');
    return answer(_blog(16, 'published'), message: 'Blog updated successfully');
  }
  return answer(null, status: 404, message: 'Not found.', code: 'not_found');
}
