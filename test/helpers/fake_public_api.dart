import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lms_mobile_app/data/static_data.dart';
import 'package:lms_mobile_app/models/commerce_models.dart';
import 'package:lms_mobile_app/models/content_models.dart';
import 'package:lms_mobile_app/models/course_model.dart';

import 'fake_instructor_api.dart';
import 'fake_notification_api.dart';

/// A fake /api/v1 server for widget tests: Phase 3 public data built from the
/// static demo data (thumbnails stay app assets, so no network images).
/// Any other address answers 404 JSON.
MockClient fakePublicApi({List<String>? calls, List<String>? bodies}) => MockClient((req) async {
      calls?.add('${req.method} ${req.url.path}?${req.url.query}');
      bodies?.add(req.body);
      final path = req.url.path;
      http.Response ok(Object? data, [Map<String, dynamic>? meta]) =>
          http.Response(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': data,
              'meta': ?meta,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );

      // Phase 6 first: /v1/instructor/courses/{id} would match the public course address
      final instructor = instructorResponse(req);
      if (instructor != null) return instructor;
      final notification = notificationResponse(req);
      if (notification != null) return notification;
      if (path.endsWith('/v1/home')) return ok(homeJson());
      if (path.endsWith('/v1/courses/filters')) return ok(filtersJson());
      if (path.endsWith('/v1/courses/suggestions')) {
        final q = (req.url.queryParameters['q'] ?? '').toLowerCase();
        return ok([
          for (final c in StaticData.courses.where((c) => c.title.toLowerCase().contains(q)).take(6))
            {'id': c.id, 'slug': c.slug, 'title': c.title, 'thumbnail': c.thumbnail}
        ]);
      }
      if (path.endsWith('/v1/courses')) {
        final list = [for (final c in StaticData.courses) courseJson(c)];
        return ok(list, meta(list.length));
      }
      if (path.endsWith('/v1/categories')) {
        final list = [for (final c in StaticData.categories) categoryJson(c, children: true)];
        return ok(list, meta(list.length));
      }
      final m = RegExp(r'/v1/courses/([^/]+)$').firstMatch(path);
      if (m != null) {
        final key = Uri.decodeComponent(m.group(1)!);
        final course = StaticData.courses.firstWhere(
          (c) => c.slug == key || '${c.id}' == key,
          orElse: () => StaticData.courses.first,
        );
        return ok(courseDetailsJson(course));
      }
      final learning = studentLearningResponse(req);
      if (learning != null) return learning;
      final account = studentAccountResponse(req);
      if (account != null) return account;
      final purchases = studentPurchaseResponse(req);
      if (purchases != null) return purchases;
      final other = publicPagesJson(req);
      if (other != null) {
        final (data, pageMeta) = other;
        return ok(data, pageMeta);
      }
      return http.Response(
          jsonEncode({'success': false, 'message': 'Not found.', 'code': 'not_found'}),
          404,
          headers: {'content-type': 'application/json'});
    });

/// A server that answers every request with 500.
MockClient fakeFailing() => MockClient((_) async => http.Response(
    jsonEncode({'success': false, 'message': 'Server error.'}), 500,
    headers: {'content-type': 'application/json'}));

Map<String, dynamic> meta(int total) =>
    {'current_page': 1, 'last_page': 1, 'per_page': 12, 'total': total};

Map<String, dynamic> categoryJson(CategoryModel c, {bool children = false}) => {
      'id': c.id,
      'title': c.name,
      'slug': c.name.toLowerCase().replaceAll(' ', '-'),
      'parent_id': 0,
      'image': null,
      'initials': c.name.substring(0, 2).toUpperCase(),
      'is_top': true,
      'course_count': c.courseCount,
      if (children)
        'children': [
          for (var i = 0; i < c.subCategories.length; i++)
            {
              'id': c.id * 100 + i,
              'title': c.subCategories[i],
              'slug': c.subCategories[i].toLowerCase(),
              'parent_id': c.id,
              'image': null,
              'initials': 'SC',
              'course_count': 1,
            }
        ],
    };

Map<String, dynamic> courseJson(CourseModel c) => {
      'id': c.id,
      'slug': c.slug,
      'title': c.title,
      'subtitle': c.subtitle,
      'thumbnail': c.thumbnail,
      'category': {'id': 1, 'title': c.category, 'slug': c.category.toLowerCase()},
      'instructor': {'id': c.instructorId, 'name': c.instructor, 'photo': null},
      'rating': c.rating,
      'review_count': c.reviewCount,
      'students': c.students,
      'lessons': c.lessons,
      'duration_seconds': 3600 * 10,
      'hours_label': c.hours,
      'level': c.level.toLowerCase(),
      'language': c.language.toLowerCase(),
      'is_featured': c.isFeatured,
      'voucher_offer_percent': c.id == 1 ? 20 : null,
      'in_wishlist': false,
      'url': 'https://lms.itacademypro.com/course/${c.slug}',
      'updated_at': '2026-11-20T10:00:00+05:00',
      'is_free': c.isFree,
      'price': c.isFree ? 0 : 99,
      'old_price': c.oldPrice == null ? null : 149,
      'price_text': c.price,
      'old_price_text': c.oldPrice,
      'discount_percent': 0,
    };

Map<String, dynamic> homeJson() => {
      'stats': {'courses': 38, 'students': 1270, 'instructors': 16},
      'buttons': {'exam_booking': true, 'ncta': true, 'ncta_label': 'NCTA'},
      'categories': [for (final c in StaticData.categories) categoryJson(c)],
      'featured_courses': [for (final c in StaticData.courses.take(7)) courseJson(c)],
      'testimonials': [
        for (final r in StaticData.reviews.take(3))
          {'quote': r.text, 'name': r.user, 'role': 'Student', 'photo': null, 'rating': r.rating.round()}
      ],
      'blogs': [],
      'latest_news': {
        'id': 1,
        'key': 'latest_news_closed_1_1',
        'title': 'New CompTIA batch starts on Monday',
        'description': '',
        'image': null,
        'button_text': '',
        'button_link': '',
      },
    };

Map<String, dynamic> filtersJson() => {
      'categories': [
        for (final c in StaticData.categories)
          {'title': c.name, 'slug': c.name.toLowerCase(), 'count': c.courseCount}
      ],
      'languages': [
        {'value': 'english', 'title': 'English', 'count': 30},
        {'value': 'urdu', 'title': 'Urdu', 'count': 4},
      ],
      'levels': [
        {'value': 'beginner', 'title': 'Beginner', 'count': 10},
        {'value': 'intermediate', 'title': 'Intermediate', 'count': 12},
        {'value': 'advanced', 'title': 'Advanced', 'count': 8},
      ],
      'price_bounds': {'min': 0, 'max': 1300},
      'stats': {'courses': 38, 'students': 1270, 'instructors': 16},
    };

Map<String, dynamic> courseDetailsJson(CourseModel c) => {
      ...courseJson(c),
      'short_description': c.subtitle,
      'description': '<p>This course prepares you for the latest exam.</p><ul><li>Labs</li><li>Quizzes</li></ul>',
      'banner': null,
      'preview_video': 'https://www.youtube.com/watch?v=abc',
      'outline_url': 'https://lms.itacademypro.com/course/${c.slug}/outline',
      'expiry_months': 0,
      'access': 'Lifetime access',
      'lists': {
        'outcomes': StaticData.outcomes,
        'includes': StaticData.includes,
        'requirements': StaticData.requirements,
        'audiences': StaticData.audience,
      },
      'faqs': [
        for (final f in StaticData.courseFaqs) {'question': f.question, 'answer': f.answer}
      ],
      'sections': [
        for (final s in StaticData.sections)
          {
            'id': s.id,
            'title': s.title,
            'lessons': [
              for (final l in s.lessons)
                {
                  'id': l.id,
                  'title': l.title,
                  'type': l.isDocument ? 'text' : 'video',
                  'duration': '00:12:30',
                  'duration_seconds': 750,
                  'is_free': l.isPreview,
                }
            ],
          }
      ],
      'reviews_summary': {
        'average': 4.6,
        'total': 3,
        'stars': {'5': 2, '4': 1, '3': 0, '2': 0, '1': 0},
      },
      'reviews': [
        for (final r in StaticData.reviews.take(3))
          {
            'id': 1,
            'user': {'name': r.user, 'photo': null},
            'rating': r.rating,
            'review': r.text,
            'date': '2026-11-01T10:00:00+05:00',
          }
      ],
      'instructor_details': {
        'id': c.instructorId,
        'name': c.instructor,
        'photo': null,
        'biography': 'Certified trainer.',
        'skills': ['Security', 'Networking'],
        'courses': 5,
        'students': 120,
        'rating': 4.7,
      },
      'training_formats': [
        {
          'id': 18,
          'format': 'one_on_one',
          'name': '1-on-1',
          'title': '${c.title} (1-on-1)',
          'badge': 'Fastest',
          'mode': 'Online',
          'duration': '24 Hours (3 Days)',
          'price': 1300,
          'old_price': null,
          'price_text': r'$ 1300',
          'old_price_text': null,
          'price_note': '',
          'description': ['Dedicated instructor, your schedule'],
          'features': ['Private instructor'],
          'points': ['Live Training'],
          'duration_choices': ['8 Hours', '4 Hours'],
          'schedule_choices': [
            {'label': 'Week Days', 'days': [1, 2, 3, 4, 5], 'days_label': 'Mon – Fri'}
          ],
          'batches': [],
          'course_fee': 120,
          'course_fee_text': r'$ 120',
        },
        {
          'id': 19,
          'format': 'public',
          'name': 'Public Batch',
          'badge': 'Most Popular',
          'price': 750,
          'price_text': r'$ 750',
          'price_note': 'per person',
          'description': ['Group class, fixed schedule'],
          'batches': [
            {
              'id': 3,
              'start_date': '2026-12-15',
              'date_label': '15 Dec 2026 – 17 Dec 2026',
              'time_label': '09:00 AM (PKT) · Weekdays',
              'seats_left': 4,
              'is_full': false,
            }
          ],
        },
      ],
      'voucher_offer': {
        'voucher_id': 51,
        'voucher_name': 'Cisco CCNA',
        'vendor': 'CISCO',
        'vendor_id': 11,
        'discount_percent': 90,
        'discount_label': '90%',
        'price': 400,
        'offer_price': 40,
        'saving': 360,
        'price_text': r'$ 400',
        'offer_price_text': r'$ 40',
        'saving_text': r'$ 360',
        'image': null,
      },
      'related_courses': [
        for (final r in StaticData.courses.where((x) => x.id != c.id).take(3)) courseJson(r)
      ],
      'is_enrolled': false,
    };

/// API Phase 3 part 2: instructors, blog, vouchers, exam booking, info pages,
/// careers, help center, certificates, contact / newsletter.
/// null = not one of these addresses.
(Object?, Map<String, dynamic>?)? publicPagesJson(http.Request req) {
  final path = req.url.path;
  final q = req.url.queryParameters;
  RegExpMatch? m(String p) => RegExp(p).firstMatch(path);

  Map<String, dynamic> instructor(InstructorModel i) => {
        'id': i.id,
        'name': i.name,
        'photo': null,
        'title': i.title,
        'skills': i.skills,
        'short_bio': i.bio,
        'courses': i.courses,
        'students': i.students,
        'reviews': i.reviews,
        'rating': i.rating,
      };
  Map<String, dynamic> blog(BlogModel b) => {
        'id': b.id,
        'slug': 'blog-${b.id}',
        'title': b.title,
        'excerpt': b.excerpt,
        'thumbnail': b.thumbnail,
        'category': {'id': 1, 'title': b.category, 'slug': b.category.toLowerCase()},
        'author': {'id': 1, 'name': b.author, 'photo': null},
        'views': b.views,
        'likes': b.likes,
        'comments': 2,
        'read_minutes': 4,
        'date': '2026-11-20T10:00:00+05:00',
        'url': 'https://example.com/blog/${b.id}',
      };

  if (path.endsWith('/v1/instructors/top')) {
    return ([for (final i in StaticData.instructors.take(4)) instructor(i)], null);
  }
  if (path.endsWith('/v1/instructors')) {
    final s = (q['search'] ?? '').toLowerCase();
    final list = [
      for (final i in StaticData.instructors)
        if (i.name.toLowerCase().contains(s)) instructor(i)
    ];
    return (list, meta(list.length));
  }
  if (m(r'/v1/instructors/(\d+)/courses$') != null) {
    final list = [for (final c in StaticData.courses.take(2)) courseJson(c)];
    return (list, meta(list.length));
  }
  final ins = m(r'/v1/instructors/(\d+)$');
  if (ins != null) {
    final id = int.parse(ins.group(1)!);
    final i = StaticData.instructors.firstWhere((x) => x.id == id,
        orElse: () => StaticData.instructors.first);
    return (
      {
        ...instructor(i),
        'biography': '<p>${i.bio}</p>',
        'website': 'https://example.com',
        'social': {'facebook': '', 'twitter': '', 'linkedin': 'https://linkedin.com/x'},
        'educations': [
          {'degree': 'BS Computer Science', 'institute': 'FAST', 'city': 'Lahore', 'country': 'Pakistan', 'start': '2010', 'end': '2014', 'status': 'completed', 'description': ''}
        ],
        'courses_list': {
          'data': [for (final c in StaticData.courses.take(2)) courseJson(c)],
          'meta': {'current_page': 1, 'last_page': 2, 'per_page': 10, 'total': 3},
        },
        'latest_reviews': [
          {'id': 1, 'user': {'name': 'Ali Raza', 'photo': null}, 'rating': 5, 'review': 'Great teacher', 'date': '2026-11-01T10:00:00+05:00', 'course_title': 'CompTIA A+'}
        ],
      },
      null
    );
  }

  if (path.endsWith('/v1/blogs/categories')) {
    final cats = StaticData.blogs.map((b) => b.category).toSet();
    return (
      {
        'total': StaticData.blogs.length,
        'categories': [
          for (final c in cats)
            {'id': 1, 'title': c, 'slug': c.toLowerCase(), 'count': StaticData.blogs.where((b) => b.category == c).length}
        ],
      },
      null
    );
  }
  if (path.endsWith('/v1/blogs')) {
    final list = [for (final b in StaticData.blogs) blog(b)];
    return (list, meta(list.length));
  }
  if (m(r'/v1/blogs/([^/]+)$') != null) {
    final b = StaticData.blogs.first;
    return (
      {
        ...blog(b),
        'banner': null,
        'content': '<p>Plan your study.</p><ul><li>Read the objectives</li></ul>',
        'gallery': [],
        'keywords': ['comptia', 'study'],
        'liked': false,
        'comment_list': [
          {
            'id': 1,
            'user': {'id': 2, 'name': 'Sara Ahmed', 'photo': null},
            'comment': 'Very helpful post',
            'date': '2026-11-21T10:00:00+05:00',
            'mine': false,
            'replies': [
              {'id': 2, 'user': {'id': 1, 'name': 'Admin', 'photo': null}, 'comment': 'Thank you!', 'date': '2026-11-21T11:00:00+05:00', 'mine': false, 'replies': []}
            ],
          }
        ],
        'related': [for (final r in StaticData.blogs.skip(1).take(2)) blog(r)],
      },
      null
    );
  }

  if (path.endsWith('/v1/vouchers')) {
    return (
      [
        for (final v in StaticData.vendors)
          {'id': v.id, 'name': v.name, 'image': null, 'initials': 'VV', 'description': '', 'voucher_count': v.voucherCount}
      ],
      null
    );
  }
  final ven = m(r'/v1/vouchers/(\d+)$');
  if (ven != null) {
    final id = int.parse(ven.group(1)!);
    final v = StaticData.vendors.firstWhere((x) => x.id == id, orElse: () => StaticData.vendors.first);
    Map<String, dynamic> voucher(VoucherModel x, {bool soldOut = false}) => {
          'id': x.id,
          'name': x.examName,
          'type': 'exam',
          'details': 'Exam ${x.examCode}',
          'price': x.price,
          'old_price': x.oldPrice,
          'price_text': '\$ ${x.price.toStringAsFixed(0)}',
          'old_price_text': x.oldPrice == null ? null : '\$ ${x.oldPrice!.toStringAsFixed(0)}',
          'save_percent': x.oldPrice == null ? 0 : 10,
          'available': true,
          'sold_out': soldOut,
          'stock_left': soldOut ? 0 : 5,
          'max_order_quantity': soldOut ? 0 : 5,
          'expiry_date': '2027-06-30',
          'training_count': 1,
        };
    final vs = StaticData.vouchers.take(3).toList();
    return (
      {
        'id': v.id,
        'name': v.name,
        'image': null,
        'description': '<p>${v.name} certifications.</p>',
        'skills': ['Networking', 'Security'],
        'exam_details': [
          {'label': 'Questions', 'value': '90'},
          {'label': 'Duration', 'value': '90 minutes'},
        ],
        'objectives': '<p>Objectives</p>',
        'career_path_image': null,
        'career_path_text': '<p>Technician → Engineer</p>',
        'resources': [
          {'title': 'Intro video', 'youtube_id': 'abcdefghijk', 'url': 'https://www.youtube.com/watch?v=abcdefghijk', 'thumbnail': ''}
        ],
        'resources_text': '',
        'groups': {
          'exam': [for (final x in vs.take(2)) voucher(x)],
          'learning': [voucher(vs.last, soldOut: true)],
          'bundle': [],
        },
        'url': 'https://example.com/Voucher/${v.id}',
      },
      null
    );
  }

  if (path.endsWith('/v1/exam-booking/slots')) {
    return (
      [
        {'start': '10:00', 'end': '11:00', 'label': '10:00 AM – 11:00 AM', 'left': 3},
        {'start': '11:00', 'end': '12:00', 'label': '11:00 AM – 12:00 PM', 'left': 0},
      ],
      null
    );
  }
  if (path.endsWith('/v1/exam-booking/price')) {
    return ({'amount': 246, 'label': '\$ 246'}, null);
  }
  if (path.endsWith('/v1/exam-booking')) {
    final today = DateTime.now();
    String d(int add) {
      final x = today.add(Duration(days: add));
      return '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    }

    return (
      {
        'hero': {'title': 'Book Your', 'highlight': 'Proctored Exam', 'subtitle': 'NCTA centers'},
        'form': {
          'fields': {'exam_code': true, 'student_id': true, 'requirements': false},
          'labels': {'label_course': 'Course / exam'},
        },
        'centers': [
          {'index': 0, 'name': 'IT Academy PRO – Karachi', 'city': 'Karachi', 'address': 'DHA', 'exam_types': ['Pearson VUE', 'NCTA']}
        ],
        'documents': [
          {'index': 0, 'label': 'CNIC / Passport', 'hint': 'Front side', 'required': true},
          {'index': 1, 'label': 'Student card', 'hint': '', 'required': false},
        ],
        'courses': [
          for (final c in StaticData.courses.take(3)) {'id': c.id, 'title': c.title}
        ],
        'universities': [
          {'country': 'Pakistan', 'names': ['FAST', 'NUST']}
        ],
        'countries': [
          {'code': 'PK', 'name': 'Pakistan', 'dial_code': '+92'},
          {'code': 'AE', 'name': 'United Arab Emirates', 'dial_code': '+971'},
        ],
        'calendar': {'open_dates': [d(1), d(2), d(3)], 'hours_label': 'Mon – Fri, 9 AM – 5 PM', 'slot_minutes': 60},
        'fee': 50,
        'can_book': true,
      },
      null
    );
  }

  if (path.endsWith('/v1/pages/about')) {
    return (
      {
        'stats': {'courses': 38, 'students': 1270, 'instructors': 16},
        'leadership': {'tag': 'Leadership', 'title': 'A word from our founder', 'paragraphs': ['We teach IT.'], 'name': 'Founder Name', 'designation': 'CEO', 'photo': null},
        'instructors': [
          for (final i in StaticData.instructors.take(3)) {'id': i.id, 'name': i.name, 'photo': null, 'skills': i.skills}
        ],
      },
      null
    );
  }
  if (path.endsWith('/v1/pages/faq')) {
    return ([for (final f in StaticData.generalFaqs) {'question': f.question, 'answer': f.answer}], null);
  }
  final pol = m(r'/v1/pages/policy/(\w+)$');
  if (pol != null) {
    return (
      {
        'page': pol.group(1),
        'title': 'Privacy Policy',
        'subtitle': 'We protect your data',
        'updated': '01 Dec 2026',
        'intro': '<p>This policy explains our rules.</p>',
        'sections': [
          {'title': '1. Data we collect', 'html': '<p>Your name and email.</p>'}
        ],
        'help_title': 'Questions?',
        'help_text': 'Email us.',
      },
      null
    );
  }
  if (path.endsWith('/v1/pages/contact')) {
    return (
      {
        'info': {'phone': '+92 309 1331518', 'whatsapp': '', 'email': 'contact@example.com', 'address': 'DHA, Karachi', 'office_hours': 'Mon – Fri'},
        'title': 'Get in touch',
        'highlight': '',
        'subtitle': 'We answer within 24 hours.',
        'subjects': ['Course enquiry', 'Exam voucher'],
        'locations': [
          {'tag': 'Head office', 'city': 'Karachi', 'address': 'DHA Phase 6', 'map_url': 'https://maps.example.com'}
        ],
        'affiliations': [],
      },
      null
    );
  }
  // Phase 4: cart + checkout (a student with one course and an offered training)
  if (path.endsWith('/v1/cart') || path.endsWith('/v1/cart/guest')) {
    final c = StaticData.courses.first;
    return (
      {
        'items': [
          {'id': c.id, 'title': c.title, 'slug': c.slug, 'thumbnail': c.thumbnail, 'instructor': c.instructor, 'price': c.priceValue, 'price_text': '\$ 100', 'old_price_text': '\$ 150'}
        ],
        'offered_trainings': [
          {'id': 2, 'title': 'Live instructor-led training with a very long name for small screens', 'mode': 'public', 'duration': '6 weeks', 'price': 240, 'price_text': '\$ 240'}
        ],
        'subtotal_text': '\$ 100',
        'tax_text': '\$ 0',
        'payable': 100,
        'payable_text': '\$ 100',
        'cart_course_ids': [c.id],
        'gift_allowed': true,
      },
      null
    );
  }
  if (path.endsWith('/v1/checkout/start')) {
    return (
      {
        'order_ref': 'ABC123',
        'type': 'cart',
        'items': [
          {'id': 1, 'type': 'course', 'title': StaticData.courses.first.title, 'price_text': '\$ 100'}
        ],
        'tax_text': '\$ 0',
        'payable': 100,
        'payable_text': '\$ 100',
        'methods': [
          {'identifier': 'stripe', 'title': 'Stripe'},
          {'identifier': 'offline', 'title': 'Offline payment', 'is_offline': true, 'bank_information': 'Bank: HBL, Account: 0000 1111 2222 3333, Title: IT Academy Pro', 'receipt_types': ['jpg', 'png', 'pdf'], 'receipt_max_kb': 3072}
        ],
        'status': 'unpaid',
      },
      null
    );
  }
  if (path.endsWith('/v1/pages/ncta')) {
    return (
      {'title': 'NCTA Certified Test Center', 'subtitle': 'Certified proctoring', 'button_label': 'Book NCTA Exam', 'body': '<p>About NCTA</p>', 'fee': 30, 'fee_text': '\$ 30', 'options': ['Pearson VUE', 'Certiport']},
      null
    );
  }
  if (path.endsWith('/v1/careers')) {
    return (
      [
        for (var i = 0; i < StaticData.jobs.length; i++)
          {'id': i + 1, 'title': StaticData.jobs[i].title, 'location': StaticData.jobs[i].location, 'type': StaticData.jobs[i].type, 'hours': '9 – 5', 'vacancies': 1, 'salary': '', 'deadline': null, 'is_open': true, 'posted_at': '2026-11-20T10:00:00+05:00'}
      ],
      null
    );
  }
  if (m(r'/v1/careers/(\d+)$') != null) {
    final j = StaticData.jobs.first;
    return (
      {'id': 1, 'title': j.title, 'location': j.location, 'type': j.type, 'hours': '9 – 5', 'vacancies': 2, 'salary': 'PKR 150k', 'deadline': '2027-01-31', 'is_open': true, 'description': '<p>Teach IT.</p>', 'requirements': '<ul><li>2 years</li></ul>', 'benefits': ''},
      null
    );
  }
  if (path.endsWith('/v1/help-center')) {
    return (
      {
        'groups': [
          {'id': 1, 'title': 'Payments', 'articles': [{'id': 11, 'title': 'How to pay offline'}, {'id': 12, 'title': 'Refunds'}]},
          {'id': 2, 'title': 'Courses', 'articles': [{'id': 21, 'title': 'Watching lessons'}]},
        ],
        'faqs': [for (final f in StaticData.generalFaqs.take(2)) {'question': f.question, 'answer': f.answer}],
      },
      meta(2)
    );
  }
  if (m(r'/v1/help-center/articles/(\d+)$') != null) {
    return (
      {'id': 11, 'title': 'How to pay offline', 'group': {'id': 1, 'title': 'Payments'}, 'content': '<p>Upload the receipt.</p>', 'updated_at': '2026-11-20T10:00:00+05:00', 'related': [{'id': 12, 'title': 'Refunds'}]},
      null
    );
  }
  if (path.endsWith('/v1/certificates/verify')) {
    if (q['code'] != 'GOOD-123') return null; // 404 "not found"
    return (
      {'valid': true, 'identifier': 'GOOD-123', 'student': 'Ali Raza', 'course': {'id': 1, 'title': 'CompTIA A+', 'slug': 'a-plus'}, 'instructor': 'Ahmed', 'issued_at': '2026-10-01T10:00:00+05:00', 'url': ''},
      null
    );
  }
  if (path.endsWith('/v1/contact') || path.endsWith('/v1/newsletter')) {
    return (null, null);
  }
  return null;
}

// ---------------------------------------------------------------- Phase 5.1

/// Course 1 is enrolled (course 999 is not: 403 `not_enrolled`).
/// Its player has 2 modules with drip on: lessons 101, 102 done, 103 the
/// current one, 104 locked. Quiz 7 (lesson 103) has one failed attempt (31).
const fakeQuizId = 7;
const fakeLockedLesson = 104;

Map<String, dynamic> myCourseJson(CourseModel c, {int progress = 40, bool expired = false, bool certificate = false}) => {
      'enrollment_id': c.id * 10,
      'course': {
        'id': c.id,
        'slug': c.slug,
        'title': c.title,
        'thumbnail': c.thumbnail,
        'instructor': {'id': c.instructorId, 'name': c.instructor, 'photo': null},
      },
      'total_lessons': 10,
      'done_lessons': progress ~/ 10,
      'progress': progress,
      'watching_lesson_id': 103,
      'expires_at': expired ? '2026-01-01T00:00:00+05:00' : (c.id == 2 ? '2027-06-30T00:00:00+05:00' : null),
      'expired': expired,
      'enrolled_at': '2026-11-01T10:00:00+05:00',
      'certificate': certificate ? {'identifier': 'GOOD-123', 'url': 'https://lms.test/certificate/GOOD-123'} : null,
    };

Map<String, dynamic> fakePlayerJson(int? lessonId) {
  final current = lessonId ?? 103;
  Map<String, dynamic> row(int id, String title, {bool done = false, bool locked = false, bool video = true, int? quiz, int files = 0}) => {
        'id': id,
        'title': title,
        'type': video ? 'video-url' : 'text',
        'is_video': video,
        'duration': video ? '12:30' : '',
        'done': done,
        'locked': locked,
        'quiz_id': quiz,
        'files': files,
      };
  final rows = [
    row(101, 'Welcome and how this course works', done: true),
    row(102, 'Reading: the exam objectives explained in detail for beginners', done: true, video: false, files: 2),
    row(103, 'Networking basics: OSI model, TCP/IP and the most common ports', quiz: fakeQuizId, files: 1),
    row(fakeLockedLesson, 'Subnetting practice lab', locked: true),
  ];
  final i = rows.indexWhere((r) => r['id'] == current);
  final r = rows[i < 0 ? 2 : i];
  final locked = r['locked'] as bool;
  return {
    'course': {
      'id': 1,
      'slug': StaticData.courses.first.slug,
      'title': StaticData.courses.first.title,
      'thumbnail': StaticData.courses.first.thumbnail,
      'dumps_url': 'https://lms.test/uploads/dumps/a-plus.pdf',
      'drip': true,
      'instructor': {'id': 1, 'name': StaticData.courses.first.instructor, 'photo': null},
    },
    'progress': 50,
    'done_lessons': 2,
    'total_lessons': 4,
    'modules': [
      {'id': 1, 'title': 'Module 1: Getting started with the certification', 'done': 2, 'lessons': rows.sublist(0, 2)},
      {'id': 2, 'title': 'Module 2: Networking', 'done': 0, 'lessons': rows.sublist(2)},
    ],
    'lesson': {
      'id': r['id'],
      'title': r['title'],
      'type': r['type'],
      'is_video': r['is_video'],
      'module': (r['id'] as int) < 103 ? 'Module 1: Getting started with the certification' : 'Module 2: Networking',
      'done': r['done'],
      'locked': locked,
      'locked_message': locked ? 'Complete the previous lesson to unlock this one.' : null,
      'duration_seconds': 750,
      'resume_at': 120,
      'summary': 'In this lesson you learn how data moves through a network, layer by layer.',
      'points': ['The seven OSI layers', 'TCP vs UDP', 'Common ports you must remember for the exam'],
      'notes_html': '<p>Read the notes.</p><ul><li>Layer 1: Physical</li><li>Layer 7: Application</li></ul>',
      'files': [
        {'url': 'https://lms.test/uploads/lesson_file/ports-cheat-sheet.pdf', 'name': 'ports-cheat-sheet-with-a-very-long-file-name.pdf', 'ext': 'pdf'}
      ],
      'quiz_id': r['quiz_id'],
      'prev_id': i > 0 ? rows[i - 1]['id'] : null,
      'next_id': i >= 0 && i < rows.length - 1 ? rows[i + 1]['id'] : null,
      'next_locked': i >= 0 && i < rows.length - 1 ? rows[i + 1]['locked'] : false,
      'stream_url': (r['is_video'] as bool) && !locked ? 'https://lms.test/api/v1/lessons/${r['id']}/stream?u=99&signature=x' : null,
    },
    'other_files': [
      {
        'lesson_id': 102,
        'lesson': 'Reading: the exam objectives explained in detail for beginners',
        'files': [
          {'url': 'https://lms.test/uploads/lesson_file/objectives.pdf', 'name': 'objectives.pdf', 'ext': 'pdf'},
          {'url': 'https://lms.test/uploads/lesson_file/labs.zip', 'name': 'labs.zip', 'ext': 'zip'},
        ],
      }
    ],
    'watermark': {'enabled': true, 'speed': 5, 'opacity': 40, 'logo': null, 'name': 'App Buyer', 'email': 'apptest.buyer@example.com'},
    'certificate': {'quiz_passed': false, 'eligible': false, 'request_status': null, 'identifier': null, 'url': null},
  };
}

List<Map<String, dynamic>> fakeQuizQuestions() => [
      {'id': 1, 'type': 'mcq', 'title': 'Which layer of the OSI model does a router work on?', 'options': ['Physical', 'Data link', 'Network', 'Transport'], 'answer_count': 1},
      {'id': 2, 'type': 'mcq', 'title': 'Which protocols use TCP? (choose two)', 'options': ['HTTP', 'DNS over UDP', 'SSH', 'TFTP'], 'answer_count': 2},
      {'id': 3, 'type': 'fill_blanks', 'title': 'HTTPS uses port ___ and SSH uses port ___.', 'options': [], 'answer_count': 2},
      {'id': 4, 'type': 'true_false', 'title': 'UDP checks that every packet arrived.', 'options': [], 'answer_count': 1},
    ];

Map<String, dynamic> fakeQuizResultJson(int id, {required bool passed}) => {
      'id': id,
      'number': id == 31 ? 1 : 2,
      'correct': passed ? 4 : 2,
      'wrong': passed ? 0 : 2,
      'marks': passed ? 10 : 5,
      'passed': passed,
      'submitted_at': '2026-12-09T10:00:00+05:00',
      'quiz_id': fakeQuizId,
      'total_mark': 10,
      'pass_mark': 8,
      'can_retake': !passed,
      'questions': [
        for (final q in fakeQuizQuestions())
          {
            ...q,
            'right_answer': switch (q['id']) {
              1 => ['Network'],
              2 => ['HTTP', 'SSH'],
              3 => ['443', '22'],
              _ => ['false'],
            },
            'your_answer': switch (q['id']) {
              1 => ['Network'],
              2 => ['HTTP', 'SSH'],
              3 => passed ? ['443', '22'] : ['80', '22'],
              _ => [passed ? 'false' : 'true'],
            },
            'is_right': passed || (q['id'] as int) <= 2,
          }
      ],
    };

/// Phase 5.1 addresses (LearningController); null = not one of them.
http.Response? studentLearningResponse(http.Request req) {
  final path = req.url.path;
  final post = req.method == 'POST';
  http.Response answer(Object? data, {int status = 200, String message = 'OK', String? code, Map<String, dynamic>? meta}) => http.Response(
        jsonEncode({'success': status < 300, 'message': message, 'data': data, 'meta': ?meta, 'code': ?code}),
        status,
        headers: {'content-type': 'application/json'},
      );
  RegExpMatch? m(String p) => RegExp(p).firstMatch(path);

  if (path.endsWith('/v1/student/dashboard')) {
    final cs = StaticData.courses;
    return answer({
      'name': 'App Buyer',
      'stats': {'enrolled': 3, 'active': 2, 'completed': 1, 'instructors': 2},
      'continue_learning': [myCourseJson(cs[0]), myCourseJson(cs[1], progress: 100, certificate: true)],
      'counts': {'wishlist': 2, 'certificates': 1, 'vouchers': 1, 'open_tickets': 0, 'upcoming_live_classes': 1},
      'categories': [
        {'id': 1, 'title': cs[0].category},
        {'id': 2, 'title': cs[1].category},
      ],
    });
  }
  if (path.endsWith('/v1/student/courses')) {
    final cs = StaticData.courses;
    final list = [
      myCourseJson(cs[0]),
      myCourseJson(cs[1], progress: 100, certificate: true),
      myCourseJson(cs[2], progress: 0, expired: true),
    ];
    return answer(list, meta: meta(list.length));
  }
  final player = m(r'/v1/student/courses/(\d+)/player$');
  if (player != null) {
    if (player.group(1) == '999') {
      return answer(null, status: 403, message: 'Not registered for this course.', code: 'not_enrolled');
    }
    return answer(fakePlayerJson(int.tryParse(req.url.queryParameters['lesson_id'] ?? '')));
  }
  if (post && m(r'/v1/student/courses/\d+/certificate-request$') != null) {
    return answer({'status': 'pending'}, status: 201, message: 'Certificate request sent successfully.');
  }
  final progress = m(r'/v1/student/lessons/(\d+)/(progress|complete)$');
  if (post && progress != null) {
    final id = int.parse(progress.group(1)!);
    if (id == fakeLockedLesson) {
      return answer(null, status: 403, message: 'Complete the previous lesson to unlock this one.', code: 'locked');
    }
    if (progress.group(2) == 'complete') {
      return answer({'lesson_id': id, 'done': true, 'progress': 75, 'certificate': null}, message: 'Lesson completed.');
    }
    return answer({'lesson_id': id, 'done': false, 'just_completed': false, 'progress': 50});
  }
  if (path.endsWith('/v1/student/quizzes/$fakeQuizId')) {
    return answer({
      'id': fakeQuizId,
      'lesson_id': 103,
      'title': 'Networking basics quiz',
      'summary': 'Four questions about the OSI model and ports.',
      'duration_seconds': 600,
      'total_mark': 10,
      'pass_mark': 8,
      'retake': 3,
      'can_start': true,
      'questions': fakeQuizQuestions(),
      'attempts': [
        {'id': 31, 'number': 1, 'correct': 2, 'wrong': 2, 'marks': 5, 'passed': false, 'submitted_at': '2026-12-08T10:00:00+05:00'}
      ],
    });
  }
  if (post && path.endsWith('/v1/student/quizzes/$fakeQuizId/submit')) {
    return answer(fakeQuizResultJson(32, passed: true), message: 'Your answers have been submitted.');
  }
  final result = m(r'/v1/student/quizzes/\d+/results/(\d+)$');
  if (result != null) {
    final id = int.parse(result.group(1)!);
    return answer(fakeQuizResultJson(id, passed: id != 31));
  }
  if (path.endsWith('/v1/student/certificates')) {
    return answer({
      'certificates': [
        {'identifier': 'GOOD-123', 'course': {'id': 2, 'title': StaticData.courses[1].title, 'slug': StaticData.courses[1].slug}, 'instructor': StaticData.courses[1].instructor, 'issued_at': '2026-11-30T10:00:00+05:00', 'url': 'https://lms.test/certificate/GOOD-123'}
      ],
      'requests': [
        {'id': 5, 'course': {'id': 1, 'title': StaticData.courses.first.title, 'slug': StaticData.courses.first.slug}, 'status': 'pending', 'note': '', 'requested_at': '2026-12-09T09:00:00+05:00'}
      ],
    });
  }
  return null;
}

/// Like [fakePublicApi], but POST /v1/contact answers 422 with field errors.
MockClient fakeValidation() {
  final normal = fakePublicApi();
  return MockClient((req) async {
    if (req.method == 'POST' && req.url.path.endsWith('/v1/contact')) {
      return http.Response(
          jsonEncode({
            'success': false,
            'message': 'The message field is required.',
            'code': 'validation',
            'errors': {
              'message': ['The message field is required.']
            },
          }),
          422,
          headers: {'content-type': 'application/json'});
    }
    return normal.send(req).then(http.Response.fromStream);
  });
}

// ---------------------------------------------------------------- Phase 5.2

const fakeInvoiceId = 23;
const fakeBookingNo = 'EB-261209-OYQK';
const fakeNctaNo = 'NCTA-261209-V7K7';

Map<String, dynamic> fakeInvoiceJson() => {
      'id': fakeInvoiceId,
      'invoice_no': 'INV-2026-000012',
      'status': 'paid',
      'company': {
        'name': 'IT Academy Pro',
        'address': 'Building # 4-C Lane 3, Phase 6, DHA, Karachi',
        'email': 'info@itacademypro.com',
        'phone': '+92 300 0000000',
        'logo': null,
      },
      'billed_to': {'name': 'App Buyer', 'email': 'apptest.buyer@example.com', 'phone': '+923001234567'},
      'issue_date': '09 Dec 2026',
      'payment_date': '09 Dec 2026, 12:30 PM',
      'method': 'Stripe',
      'items': [
        {'title': StaticData.courses.first.title, 'sub': 'Instructor: Sara Khan', 'type': 'course', 'quantity': 1, 'unit': 100, 'unit_text': '\$ 100', 'amount': 100, 'amount_text': '\$ 100'},
        {'title': 'Security+ SY0-701', 'sub': 'Exam Voucher', 'type': 'voucher', 'quantity': 2, 'unit': 150, 'unit_text': '\$ 150', 'amount': 300, 'amount_text': '\$ 300'},
      ],
      'subtotal': 400,
      'subtotal_text': '\$ 400',
      'coupon': 'ITA20',
      'discount': 80,
      'discount_text': '\$ 80',
      'tax': 0,
      'tax_text': '\$ 0',
      'total': 320,
      'total_text': '\$ 320',
      'transaction_id': 'pi_3QabcXYZ',
      'thanks': 'Thank you for your purchase.',
    };

/// Phase 5.2 addresses (PurchaseController); null = not one of them.
http.Response? studentPurchaseResponse(http.Request req) {
  final path = req.url.path;
  http.Response answer(Object? data, {int status = 200, String message = 'OK', String? code, Map<String, dynamic>? meta}) => http.Response(
        jsonEncode({'success': status < 300, 'message': message, 'data': data, 'meta': ?meta, 'code': ?code}),
        status,
        headers: {'content-type': 'application/json'},
      );

  if (path.endsWith('/v1/student/purchases')) {
    return answer([
      {'id': 'op_23', 'kind': 'offline', 'item_type': 'ncta_booking', 'title': 'NCTA Exam Booking - NCTA ($fakeNctaNo)', 'amount': 50, 'amount_text': '\$ 50', 'method': 'Offline', 'status': 'pending', 'note': 'Waiting for admin approval. You will be enrolled once approved.', 'thumbnail': null, 'quantity': 1, 'invoice_id': null, 'invoice_no': null, 'date': '2026-12-09T12:23:48+05:00'},
      {'id': 'op_20', 'kind': 'offline', 'item_type': 'course', 'title': StaticData.courses[1].title, 'amount': 120, 'amount_text': '\$ 120', 'method': 'Offline', 'status': 'rejected', 'note': 'Payment was rejected. Please contact support or submit a new payment.', 'invoice_id': null, 'date': '2026-12-08T10:00:00+05:00'},
      {'id': 'ph_$fakeInvoiceId', 'kind': 'payment', 'item_type': 'course', 'title': StaticData.courses.first.title, 'amount': 100, 'amount_text': '\$ 100', 'method': 'Stripe', 'status': 'paid', 'note': null, 'thumbnail': StaticData.courses.first.thumbnail, 'quantity': 1, 'invoice_id': fakeInvoiceId, 'invoice_no': 'INV-2026-000012', 'date': '2026-12-07T12:30:00+05:00'},
      {'id': 'ph_24', 'kind': 'payment', 'item_type': 'voucher', 'title': 'Security+ SY0-701 × 2', 'amount': 300, 'amount_text': '\$ 300', 'method': 'Stripe', 'status': 'paid', 'invoice_id': fakeInvoiceId, 'invoice_no': 'INV-2026-000012', 'date': '2026-12-07T12:30:00+05:00'},
    ], meta: {'current_page': 1, 'last_page': 1, 'per_page': 10, 'total': 2});
  }
  if (path.endsWith('/v1/student/invoices/$fakeInvoiceId')) return answer(fakeInvoiceJson());
  if (RegExp(r'/v1/student/invoices/\d+$').hasMatch(path)) {
    return answer(null, status: 404, message: 'Invoice not found.', code: 'not_found');
  }
  if (path.endsWith('/v1/student/vouchers')) {
    return answer({
      'vouchers': [
        {'id': 1, 'voucher_id': 3, 'title': 'Security+ SY0-701', 'code': 'SY7-XK2P-91QD-44LM', 'quantity': 2, 'description': 'Valid for 12 months.', 'discount': 20, 'discount_text': '\$20', 'actual_price': 404, 'actual_price_text': '\$404', 'expiry_date': '2027-12-31', 'status': 'active', 'used_at': null},
        {'id': 2, 'voucher_id': 4, 'title': 'Network+ N10-009', 'code': 'NET-0001', 'quantity': 1, 'description': '', 'discount_text': '\$0', 'actual_price_text': '\$369', 'expiry_date': null, 'status': 'used', 'used_at': '2026-11-30T10:00:00+05:00'},
      ],
      'offers': [
        {'course_id': 1, 'course_title': StaticData.courses.first.title, 'voucher_id': 3, 'voucher_title': 'CCNA 200-301', 'discount': 90, 'discount_label': '90% off', 'price': 30, 'price_text': '\$ 30', 'old_price_text': '\$ 300', 'status': 'none', 'request_id': null, 'admin_note': null, 'can_request': true, 'can_pay': false},
        {'course_id': 2, 'course_title': StaticData.courses[1].title, 'voucher_id': 5, 'voucher_title': 'AWS SAA-C03', 'discount': 50, 'discount_label': '50% off', 'price': 75, 'price_text': '\$ 75', 'old_price_text': '\$ 150', 'status': 'approved', 'request_id': 9, 'can_request': false, 'can_pay': true},
        {'course_id': 3, 'course_title': StaticData.courses[2].title, 'voucher_id': 6, 'voucher_title': 'AZ-104', 'discount': 30, 'discount_label': '30% off', 'price_text': '\$ 84', 'old_price_text': '\$ 120', 'status': 'rejected', 'request_id': 10, 'admin_note': 'Finish 50% of the course first.', 'can_request': true, 'can_pay': false},
      ],
    });
  }
  if (path.endsWith('/v1/student/exam-bookings')) {
    return answer({
      'texts': {'title': 'My Exam Bookings', 'subtitle': 'Your proctored exam appointments.', 'empty': 'You have no exam bookings yet.', 'book': 'Book an Exam'},
      'exam_bookings': [
        {'type': 'exam', 'booking_no': fakeBookingNo, 'title': 'AWS SAA', 'center': 'IT Academy PRO – Karachi', 'when': 'Thursday, 10 Dec 2026 · 1:00 PM – 2:00 PM', 'status': 0, 'status_key': 'awaiting', 'status_label': 'Awaiting payment', 'amount': 150, 'amount_text': '\$ 150', 'can_pay': true},
        {'type': 'exam', 'booking_no': 'EB-261201-AAAA', 'title': 'CompTIA Security+', 'center': 'IT Academy PRO – Lahore', 'when': 'Monday, 14 Dec 2026 · 9:00 AM – 10:00 AM', 'status': 2, 'status_key': 'confirmed', 'status_label': 'Confirmed', 'amount_text': '\$ 35', 'can_pay': false},
      ],
      'ncta_bookings': [
        {'type': 'ncta', 'booking_no': fakeNctaNo, 'title': 'NCTA', 'status': 1, 'status_key': 'review', 'status_label': 'Payment review', 'amount_text': '\$ 50', 'can_pay': false},
      ],
    }, meta: {'current_page': 1, 'last_page': 1, 'per_page': 10, 'total': 2});
  }
  if (path.endsWith('/v1/student/exam-bookings/$fakeBookingNo')) {
    return answer({
      'type': 'exam', 'booking_no': fakeBookingNo, 'title': 'AWS SAA', 'when': 'Thursday, 10 Dec 2026 · 1:00 PM – 2:00 PM',
      'status': 0, 'status_key': 'awaiting', 'status_label': 'Awaiting payment',
      'rows': [
        {'label': 'Booking no', 'value': fakeBookingNo},
        {'label': 'Test center', 'value': 'IT Academy PRO – Karachi\nBuilding # 4-C Lane 3, Mezzanine Floor, Rahat Commercial, Phase 6, DHA, Karachi'},
        {'label': 'Date & time', 'value': 'Thursday, 10 Dec 2026 · 1:00 PM – 2:00 PM'},
        {'label': 'University', 'value': ''},
        {'label': 'Documents', 'value': 'CNIC / Passport, University approval / exam instructions'},
        {'label': 'Fee', 'value': '\$ 150'},
      ],
      'box': {'kind': 'warn', 'title': null, 'text': 'This booking is not paid yet. Your seat is held for a short time; complete the payment to confirm it.'},
      'amount': 150, 'amount_text': '\$ 150', 'can_pay': true, 'pay_label': 'Complete Payment',
    });
  }
  if (path.endsWith('/v1/student/ncta-bookings/$fakeNctaNo')) {
    return answer({
      'type': 'ncta', 'booking_no': fakeNctaNo, 'title': 'NCTA', 'status': 1, 'status_key': 'review', 'status_label': 'Payment review',
      'rows': [
        {'label': 'Booking no', 'value': fakeNctaNo},
        {'label': 'Name', 'value': 'App Buyer'},
        {'label': 'Fee', 'value': '\$ 50 · Offline'},
      ],
      'box': {'kind': 'warn', 'title': null, 'text': 'We are checking your payment receipt. You will get an email when your booking is confirmed.'},
      'amount_text': '\$ 50', 'can_pay': false, 'pay_label': 'Pay now',
    });
  }
  if (RegExp(r'/v1/student/(exam|ncta)-bookings/[^/]+$').hasMatch(path)) {
    return answer(null, status: 404, message: 'Booking not found.', code: 'not_found');
  }
  if (path.endsWith('/v1/student/trainings')) {
    const steps = [
      {'key': 'pending', 'label': 'Order received'},
      {'key': 'assigned', 'label': 'Teacher assigned'},
      {'key': 'in_progress', 'label': 'In progress'},
      {'key': 'completed', 'label': 'Completed'},
    ];
    return answer([
      {'id': 1, 'request_no': 'TR-261209-AB12', 'title': 'CCNA 1-on-1 Training', 'schedule': ['1-on-1 Training', 'Dates: 15 Dec – 20 Dec 2026', '2 Hours · Mon, Wed · 7:00 PM (PKT)'], 'bought_with': 'With course: ${StaticData.courses.first.title}', 'amount_text': '\$ 240', 'payment_status': 'paid', 'payment_label': 'Paid', 'status': 'assigned', 'steps': steps, 'step': 1, 'cancelled': false, 'teacher': {'id': 5, 'name': 'Sara Khan', 'email': 'sara@example.com', 'photo': '', 'assigned_at': '09 Dec 2026'}, 'teacher_note': null, 'date_text': '09 Dec 2026'},
      {'id': 2, 'request_no': 'TR-261205-CD34', 'title': 'Security+ Training', 'schedule': ['Public Batch', 'Batch: Weekend 14'], 'bought_with': 'With exam voucher: Security+ SY0-701', 'amount_text': '\$ 100', 'payment_status': 'pending', 'payment_label': 'Payment pending', 'status': 'pending', 'steps': steps, 'step': 0, 'cancelled': false, 'teacher': null, 'teacher_note': 'Your teacher is assigned after the payment is confirmed.', 'date_text': '05 Dec 2026'},
      {'id': 3, 'request_no': 'TR-261101-EF56', 'title': 'PMP Bootcamp', 'schedule': [], 'bought_with': 'Training only', 'amount_text': '\$ 199', 'payment_status': 'declined', 'payment_label': 'Payment declined', 'status': 'cancelled', 'steps': steps, 'step': null, 'cancelled': true, 'cancel_text': 'This training was cancelled. The payment receipt could not be verified. Please contact support.', 'teacher': null, 'teacher_note': null, 'date_text': '01 Nov 2026'},
    ]);
  }
  if (req.method == 'POST' && RegExp(r'/v1/courses/\d+/voucher-request$').hasMatch(path)) {
    return answer(null, status: 201, message: 'Voucher request sent. You can pay after the admin approves it.');
  }
  return null;
}

// ---------------------------------------------------------------- Phase 5.3

const fakeTicketId = 31;
const fakeThreadId = 12;

Map<String, dynamic> fakeUserJson({String name = 'App Buyer', String status = 'none'}) => {
      'id': 99, 'name': name, 'username': 'apptest.buyer', 'email': 'apptest.buyer@example.com', 'phone': '+923001234567',
      'role': 'student', 'photo': '', 'has_photo': false, 'biography': 'I like networks.', 'website': 'https://example.com',
      'skills': ['Networking', 'Linux'], 'social': {'facebook': '', 'twitter': 'https://x.com/buyer', 'linkedin': ''},
      'application_status': status,
    };

Map<String, dynamic> fakeTicketDetailJson({String status = 'open'}) => {
      'id': fakeTicketId, 'ticket_no': 'TKT-000031', 'subject': 'Video does not play', 'category': {'id': 1, 'name': 'Technical'},
      'priority': 'medium', 'status': status, 'can_reply': status != 'closed', 'messages': 2,
      'last_reply_at': '2026-12-09T10:00:00+05:00', 'created_at': '2026-12-08T10:00:00+05:00',
      'message_list': [
        {'id': 1, 'mine': true, 'is_admin': false, 'user': {'name': 'App Buyer', 'photo': ''}, 'text': 'Lesson 3 video does not play on my phone.', 'date': '2026-12-08T10:00:00+05:00'},
        {'id': 2, 'mine': false, 'is_admin': true, 'user': {'name': 'Support Team', 'photo': ''}, 'text': 'Thanks, we are checking it. Please try again now.', 'date': '2026-12-09T10:00:00+05:00'},
      ],
    };

/// Phase 5.3 addresses (AccountController + CommunityController, careers apply); null = not one of them.
http.Response? studentAccountResponse(http.Request req) {
  final path = req.url.path;
  final post = req.method == 'POST';
  http.Response answer(Object? data, {int status = 200, String message = 'OK', String? code, Map<String, dynamic>? meta}) => http.Response(
        jsonEncode({'success': status < 300, 'message': message, 'data': data, 'meta': ?meta, 'code': ?code}),
        status,
        headers: {'content-type': 'application/json'},
      );
  RegExpMatch? m(String p) => RegExp(p).firstMatch(path);

  if (path.endsWith('/v1/student/profile') && post) return answer(fakeUserJson(name: 'App Buyer Updated'), message: 'Profile updated successfully.');
  if (path.endsWith('/v1/student/profile/photo') && post) return answer(fakeUserJson(), message: 'Profile picture updated.');
  if (path.endsWith('/v1/student/password') && post) return answer(null, message: 'Password changed successfully.');
  if (path.endsWith('/v1/student/wishlist')) {
    final list = [for (final c in StaticData.courses.take(2)) courseJson(c)];
    return answer(list, meta: meta(list.length));
  }
  final wish = m(r'/v1/student/wishlist/(\d+)$');
  if (wish != null && post) {
    return answer({'course_id': int.parse(wish.group(1)!), 'in_wishlist': false, 'count': 1}, message: 'Item removed from wishlist.');
  }
  if (path.endsWith('/v1/student/reviews')) {
    final c = StaticData.courses;
    return answer([
      {'course': {'id': c[0].id, 'title': c[0].title, 'slug': c[0].slug, 'thumbnail': c[0].thumbnail, 'rating': 4.5},
        'review': {'id': 5, 'course_id': c[0].id, 'rating': 4, 'review': 'Very clear lessons.', 'date': '2026-12-08T10:00:00+05:00'}},
      {'course': {'id': c[1].id, 'title': c[1].title, 'slug': c[1].slug, 'thumbnail': c[1].thumbnail, 'rating': 0}, 'review': null},
    ]);
  }
  final review = m(r'/v1/student/courses/(\d+)/review$');
  if (review != null && post) {
    final body = jsonDecode(req.body) as Map<String, dynamic>;
    return answer({'id': 6, 'course_id': int.parse(review.group(1)!), 'rating': body['rating'], 'review': body['review'], 'date': '2026-12-10T10:00:00+05:00'},
        status: 201, message: 'You review has been saved.');
  }
  if (m(r'/v1/student/reviews/\d+$') != null && req.method == 'DELETE') return answer(null, message: 'Your review has been deleted.');
  if (path.endsWith('/v1/student/become-instructor')) {
    if (post) return answer(fakeUserJson(status: 'pending'), status: 201, message: 'Your application has been submitted.');
    return answer({'allowed': true, 'status': 'rejected', 'can_apply': true, 'phone': '+923001234567',
      'application': {'id': 3, 'phone': '+923001234567', 'description': 'Old', 'date': '2026-11-01T10:00:00+05:00'},
      'document_types': ['pdf', 'doc', 'docx'], 'document_max_kb': 5120});
  }
  if (path.endsWith('/v1/student/teachers')) {
    return answer({
      'teachers': [
        {'id': 5, 'name': 'Sara Khan', 'photo': '', 'title': 'Networking', 'skills': ['Networking', 'CCNA'], 'students': 120, 'courses': 4},
        {'id': 6, 'name': 'Ali Raza with a very long teacher name here', 'photo': '', 'title': 'Cloud', 'skills': ['AWS'], 'students': 3, 'courses': 1},
      ],
      'categories': [{'id': 1, 'title': 'Networking'}, {'id': 2, 'title': 'Cloud'}],
      'specializations': ['AWS', 'CCNA', 'Networking'],
    });
  }
  if (path.endsWith('/v1/student/live-classes')) {
    Map<String, dynamic> live(int id, String state, String action, {bool paid = false, String price = '\$ 20'}) => {
          'id': id, 'title': 'CCNA live lab $id', 'description': 'Subnetting practice with the teacher.', 'thumbnail': '',
          'course': {'id': 1, 'title': StaticData.courses.first.title}, 'instructor': {'id': 5, 'name': 'Sara Khan', 'photo': ''},
          'starts_at': '2026-12-12T19:00:00+05:00', 'ends_at': '2026-12-12T20:00:00+05:00', 'date_text': 'Sat, 12 Dec 2026',
          'time_text': '7:00 PM - 8:00 PM', 'duration': 60, 'state': state, 'price': 20, 'price_text': price, 'is_free': false,
          'enrolled': action != 'enroll', 'paid': paid, 'action': action,
        };
    return answer([live(1, 'live', 'join', paid: true), live(2, 'upcoming', 'pay'), live(3, 'upcoming', 'enroll'), live(4, 'ended', 'ended', paid: true)],
        meta: {'current_page': 1, 'last_page': 1, 'per_page': 12, 'total': 4, 'upcoming': 3});
  }
  if (m(r'/v1/student/live-classes/\d+/join$') != null && post) {
    return answer({'join_url': 'https://zoom.us/j/123456789', 'meeting_id': '123456789', 'state': 'live'});
  }
  final threadRow = {'id': fakeThreadId, 'user': {'id': 5, 'name': 'Sara Khan', 'photo': '', 'role': 'instructor'},
    'last_message': 'See you in class', 'last_mine': false, 'last_at': '2026-12-09T10:00:00+05:00', 'unread': 1};
  if (path.endsWith('/v1/student/messages')) return answer([threadRow]);
  if (path.endsWith('/v1/student/messages/contacts')) {
    return answer([{'id': 5, 'name': 'Sara Khan', 'photo': '', 'title': 'Networking', 'thread_id': fakeThreadId},
      {'id': 6, 'name': 'Ali Raza', 'photo': '', 'title': 'Cloud', 'thread_id': null}]);
  }
  if (path.endsWith('/v1/student/messages/start') && post) return answer(threadRow, status: 201);
  if (path.endsWith('/v1/student/messages/$fakeThreadId')) {
    if (post) {
      return answer({'id': 90, 'mine': true, 'text': 'Thank you', 'files': [], 'date': '2026-12-10T10:00:00+05:00'},
          status: 201, message: 'Message sent successfully.');
    }
    return answer([
      {'id': 3, 'mine': false, 'text': 'See you in class', 'files': [], 'date': '2026-12-09T10:00:00+05:00'},
      {'id': 2, 'mine': true, 'text': 'Is the class at 7 PM?', 'files': [{'type': 'image', 'url': ''}], 'date': '2026-12-09T09:00:00+05:00'},
    ], meta: {'current_page': 1, 'last_page': 1, 'per_page': 30, 'total': 2, 'thread': threadRow});
  }
  if (path.endsWith('/v1/student/tickets')) {
    if (post) {
      final t = fakeTicketDetailJson()..remove('message_list');
      return answer(t, status: 201, message: 'Ticket created successfully');
    }
    final t = fakeTicketDetailJson()..remove('message_list');
    return answer({
      'tickets': [t..['unread'] = 1, {...t, 'id': 32, 'ticket_no': 'TKT-000032', 'subject': 'Refund', 'status': 'closed', 'can_reply': false, 'unread': 0}],
      'counts': {'open': 1, 'pending': 0, 'resolved': 0, 'closed': 1},
      'categories': [{'id': 1, 'name': 'Technical', 'description': 'App / video problems'}, {'id': 2, 'name': 'Billing', 'description': ''}],
    });
  }
  if (path.endsWith('/v1/student/tickets/$fakeTicketId')) {
    if (req.method == 'DELETE') return answer(null, message: 'Ticket deleted.');
    return answer(fakeTicketDetailJson());
  }
  if (path.endsWith('/v1/student/tickets/$fakeTicketId/reply') && post) return answer(fakeTicketDetailJson());
  if (m(r'/v1/blogs/\d+/like$') != null && post) return answer({'liked': true, 'likes': 8});
  if (m(r'/v1/blogs/\d+/comments$') != null && post) {
    final body = jsonDecode(req.body) as Map<String, dynamic>;
    return answer({
      'comment': {'id': 77, 'user': {'id': 99, 'name': 'App Buyer', 'photo': ''}, 'comment': body['comment'], 'date': '2026-12-10T10:00:00+05:00', 'mine': true, 'replies': []},
      'parent_id': body['parent_id'], 'count': 3,
    }, status: 201, message: 'Your comment has been posted.');
  }
  final comment = m(r'/v1/blogs/comments/(\d+)$');
  if (comment != null) {
    if (req.method == 'DELETE') return answer({'ids': [int.parse(comment.group(1)!)], 'count': 1}, message: 'The comment has been deleted.');
    final body = jsonDecode(req.body) as Map<String, dynamic>;
    return answer({'comment': {'id': int.parse(comment.group(1)!), 'user': {'id': 99, 'name': 'App Buyer', 'photo': ''}, 'comment': body['comment'], 'date': '2026-12-10T10:00:00+05:00', 'mine': true, 'replies': []}});
  }
  if (m(r'/v1/careers/\d+/apply$') != null && post) return answer(null, status: 201, message: 'Application submitted successfully!');
  return null;
}
