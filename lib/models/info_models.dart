import 'catalog_models.dart';
import 'content_models.dart';
import 'course_model.dart';
import 'json.dart';

/// API Phase 3 – info pages (F15, F16): About, Contact, Policies, Help
/// Center, NCTA, certificate verification. Texts come from the same admin
/// settings as the website.

FaqModel faqFromJson(Map<String, dynamic> j) =>
    FaqModel(J.str(j['question']), J.str(j['answer']));

/// GET /v1/pages/about
class AboutData {
  final SiteStats stats;
  final Leadership? leadership;
  final List<InstructorModel> instructors;

  const AboutData(
      {this.stats = const SiteStats(),
      this.leadership,
      this.instructors = const []});

  factory AboutData.fromJson(Map<String, dynamic> j) {
    final l = J.mapOrNull(j['leadership']);
    return AboutData(
      stats: SiteStats.fromJson(J.map(j['stats'])),
      leadership: l == null ? null : Leadership.fromJson(l),
      instructors: J.objects(j['instructors'], (i) => InstructorModel(
            id: J.integer(i['id']),
            name: J.str(i['name']),
            title: J.strings(i['skills']).firstOrNull ?? 'Instructor',
            skills: J.strings(i['skills']),
            rating: 0,
            courses: 0,
            students: 0,
            reviews: 0,
            bio: '',
            photo: J.strOrNull(i['photo']),
          )),
    );
  }
}

/// "Leadership" block of the About page (admin > About page).
class Leadership {
  final String tag;
  final String title;
  final List<String> paragraphs;
  final String name;
  final String designation;
  final String? photo;

  const Leadership(this.tag, this.title, this.paragraphs, this.name,
      this.designation, this.photo);

  factory Leadership.fromJson(Map<String, dynamic> j) => Leadership(
        J.str(j['tag']),
        J.str(j['title']),
        J.strings(j['paragraphs']),
        J.str(j['name']),
        J.str(j['designation']),
        J.strOrNull(j['photo']),
      );
}

/// GET /v1/pages/contact
class ContactPageData {
  final String phone;
  final String whatsapp;
  final String? whatsappLink;
  final String email;
  final String address;
  final String officeHours;
  final String title;
  final String highlight;
  final String subtitle;
  final List<String> subjects;
  final List<OfficeLocation> locations;
  final List<Affiliation> affiliations;

  const ContactPageData({
    this.phone = '',
    this.whatsapp = '',
    this.whatsappLink,
    this.email = '',
    this.address = '',
    this.officeHours = '',
    this.title = '',
    this.highlight = '',
    this.subtitle = '',
    this.subjects = const [],
    this.locations = const [],
    this.affiliations = const [],
  });

  factory ContactPageData.fromJson(Map<String, dynamic> j) {
    final info = J.map(j['info']);
    return ContactPageData(
      phone: J.str(info['phone']),
      whatsapp: J.str(info['whatsapp']),
      whatsappLink: J.strOrNull(info['whatsapp_link']),
      email: J.str(info['email']),
      address: J.str(info['address']),
      officeHours: J.str(info['office_hours']),
      title: J.str(j['title']),
      highlight: J.str(j['highlight']),
      subtitle: J.str(j['subtitle']),
      subjects: J.strings(j['subjects']),
      locations: J.objects(j['locations'], OfficeLocation.fromJson),
      affiliations: J.objects(j['affiliations'], Affiliation.fromJson),
    );
  }
}

class OfficeLocation {
  final String tag;
  final String city;
  final String address;
  final String? mapUrl;
  const OfficeLocation(this.tag, this.city, this.address, this.mapUrl);

  factory OfficeLocation.fromJson(Map<String, dynamic> j) => OfficeLocation(
      J.str(j['tag']), J.str(j['city']), J.str(j['address']), J.strOrNull(j['map_url']));
}

class Affiliation {
  final String name;
  final String fullName;
  final String tag;
  final String text;
  final String details;
  final String website;
  final String? image;

  const Affiliation(this.name, this.fullName, this.tag, this.text, this.details,
      this.website, this.image);

  factory Affiliation.fromJson(Map<String, dynamic> j) => Affiliation(
        J.str(j['name']),
        J.str(j['full_name']),
        J.str(j['tag']),
        J.str(j['text']),
        J.str(j['details']),
        J.str(j['website']),
        J.strOrNull(j['image']),
      );
}

/// GET /v1/pages/policy/{privacy|refund|terms|cookie}
class PolicyPage {
  final String title;
  final String subtitle;
  final String updated;
  final String intro; // editor HTML
  final List<(String, String)> sections; // title, HTML
  final String helpTitle;
  final String helpText;

  const PolicyPage({
    this.title = '',
    this.subtitle = '',
    this.updated = '',
    this.intro = '',
    this.sections = const [],
    this.helpTitle = '',
    this.helpText = '',
  });

  /// The app's menu names → the API page names.
  static String slugFor(String title) {
    final t = title.toLowerCase();
    if (t.contains('term')) return 'terms';
    if (t.contains('refund')) return 'refund';
    if (t.contains('cookie')) return 'cookie';
    return 'privacy';
  }

  factory PolicyPage.fromJson(Map<String, dynamic> j) => PolicyPage(
        title: J.str(j['title']),
        subtitle: J.str(j['subtitle']),
        updated: J.str(j['updated']),
        intro: J.str(j['intro']),
        sections: [
          for (final s in J.list(j['sections']))
            if (s is Map<String, dynamic>) (J.str(s['title']), J.str(s['html']))
        ],
        helpTitle: J.str(j['help_title']),
        helpText: J.str(j['help_text']),
      );
}

/// One page of GET /v1/help-center: knowledge base groups with their
/// article titles (+ the first FAQs on page 1).
class HelpGroup {
  final int id;
  final String title;
  final List<(int, String)> articles; // id, title

  const HelpGroup(this.id, this.title, this.articles);

  factory HelpGroup.fromJson(Map<String, dynamic> j) => HelpGroup(
        J.integer(j['id']),
        J.str(j['title']),
        [
          for (final a in J.list(j['articles']))
            if (a is Map<String, dynamic>) (J.integer(a['id']), J.str(a['title']))
        ],
      );
}

class HelpCenterData {
  final List<HelpGroup> groups;
  final List<FaqModel> faqs;
  const HelpCenterData(this.groups, this.faqs);

  factory HelpCenterData.fromJson(Map<String, dynamic> j) => HelpCenterData(
        J.objects(j['groups'], HelpGroup.fromJson),
        J.objects(j['faqs'], faqFromJson),
      );
}

/// GET /v1/help-center/articles/{id}
class HelpArticle {
  final int id;
  final String title;
  final String group;
  final String content; // editor HTML
  final String updated;
  final List<(int, String)> related;

  const HelpArticle(this.id, this.title, this.group, this.content, this.updated,
      this.related);

  factory HelpArticle.fromJson(Map<String, dynamic> j) => HelpArticle(
        J.integer(j['id']),
        J.str(j['title']),
        J.str(J.map(j['group'])['title']),
        J.str(j['content']),
        J.date(j['updated_at']),
        [
          for (final a in J.list(j['related']))
            if (a is Map<String, dynamic>) (J.integer(a['id']), J.str(a['title']))
        ],
      );
}

/// GET /v1/pages/ncta (404 "not_found" when the admin turned the page off).
class NctaPageData {
  final String title;
  final String subtitle;
  final String buttonLabel;
  final String body; // editor HTML
  final double fee;
  final String feeText;
  final List<String> options; // the NCTAs to choose from (admin list)

  const NctaPageData({
    this.title = '',
    this.subtitle = '',
    this.buttonLabel = '',
    this.body = '',
    this.fee = 0,
    this.feeText = '',
    this.options = const [],
  });

  factory NctaPageData.fromJson(Map<String, dynamic> j) => NctaPageData(
        title: J.str(j['title']),
        subtitle: J.str(j['subtitle']),
        buttonLabel: J.str(j['button_label']),
        body: J.str(j['body']),
        fee: J.dbl(j['fee']),
        feeText: J.str(j['fee_text']),
        options: J.strings(j['options']),
      );
}

/// GET /v1/certificates/verify?code= (404 = no such certificate).
class CertificateCheck {
  final String identifier;
  final String student;
  final String course;
  final String courseSlug;
  final String instructor;
  final String issued;
  final String url;

  const CertificateCheck({
    required this.identifier,
    required this.student,
    required this.course,
    this.courseSlug = '',
    this.instructor = '',
    this.issued = '',
    this.url = '',
  });

  factory CertificateCheck.fromJson(Map<String, dynamic> j) {
    final c = J.map(j['course']);
    return CertificateCheck(
      identifier: J.str(j['identifier']),
      student: J.str(j['student']),
      course: J.str(c['title']),
      courseSlug: J.str(c['slug']),
      instructor: J.str(j['instructor']),
      issued: J.date(j['issued_at']),
      url: J.str(j['url']),
    );
  }
}

/// GET /v1/exam-booking: what the 6-step form needs (centers, courses,
/// universities, countries, documents, open days, fee). Sending the booking
/// (with payment) is API Phase 4.
class ExamBookingInfo {
  final String title;
  final String subtitle;
  final List<ExamCenter> centers;
  final List<(int, String)> courses; // id, title
  final Map<String, List<String>> universities; // country → names
  final List<(String, String, String)> countries; // code, name, dial code
  final List<ExamDocument> documents;
  final Set<String> openDates; // yyyy-mm-dd
  final String hoursLabel;
  final double fee;
  final bool canBook;
  final bool showExamCode;
  final bool showStudentId;
  final bool showRequirements;
  final Map<String, String> labels;

  const ExamBookingInfo({
    this.title = '',
    this.subtitle = '',
    this.centers = const [],
    this.courses = const [],
    this.universities = const {},
    this.countries = const [],
    this.documents = const [],
    this.openDates = const {},
    this.hoursLabel = '',
    this.fee = 0,
    this.canBook = true,
    this.showExamCode = false,
    this.showStudentId = false,
    this.showRequirements = false,
    this.labels = const {},
  });

  /// An admin text of the form, or [fallback].
  String label(String key, String fallback) {
    final v = labels[key];
    return v == null || v.isEmpty ? fallback : v;
  }

  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool isOpen(DateTime d) => openDates.contains(dateKey(d));

  /// The first open day (the calendar starts there).
  DateTime? get firstOpenDate {
    final sorted = openDates.toList()..sort();
    return sorted.isEmpty ? null : DateTime.tryParse(sorted.first);
  }

  DateTime? get lastOpenDate {
    final sorted = openDates.toList()..sort();
    return sorted.isEmpty ? null : DateTime.tryParse(sorted.last);
  }

  factory ExamBookingInfo.fromJson(Map<String, dynamic> j) {
    final hero = J.map(j['hero']);
    final form = J.map(j['form']);
    final fields = J.map(form['fields']);
    final cal = J.map(j['calendar']);
    final labels = J.map(form['labels']);
    return ExamBookingInfo(
      title: '${J.str(hero['title'])} ${J.str(hero['highlight'])}'.trim(),
      subtitle: J.str(hero['subtitle']),
      centers: J.objects(j['centers'], ExamCenter.fromJson),
      courses: [
        for (final c in J.list(j['courses']))
          if (c is Map<String, dynamic>) (J.integer(c['id']), J.str(c['title']))
      ],
      universities: {
        for (final u in J.list(j['universities']))
          if (u is Map<String, dynamic>) J.str(u['country']): J.strings(u['names'])
      },
      countries: [
        for (final c in J.list(j['countries']))
          if (c is Map<String, dynamic>)
            (J.str(c['code']), J.str(c['name']), J.str(c['dial_code']))
      ],
      documents: J.objects(j['documents'], ExamDocument.fromJson),
      openDates: J.strings(cal['open_dates']).toSet(),
      hoursLabel: J.str(cal['hours_label']),
      fee: J.dbl(j['fee']),
      canBook: J.boolean(j['can_book'], true),
      showExamCode: J.boolean(fields['exam_code']),
      showStudentId: J.boolean(fields['student_id']),
      showRequirements: J.boolean(fields['requirements']),
      labels: {for (final e in labels.entries) e.key: J.str(e.value)},
    );
  }
}

class ExamCenter {
  final int index; // sent as "center" to the slots / booking calls
  final String name;
  final String city;
  final String address;
  final List<String> examTypes;

  const ExamCenter(this.index, this.name, this.city, this.address, this.examTypes);

  factory ExamCenter.fromJson(Map<String, dynamic> j) => ExamCenter(
        J.integer(j['index']),
        J.str(j['name']),
        J.str(j['city']),
        J.str(j['address']),
        J.strings(j['exam_types']),
      );
}

class ExamDocument {
  final String label;
  final String hint;
  final bool required;
  const ExamDocument(this.label, this.hint, this.required);

  factory ExamDocument.fromJson(Map<String, dynamic> j) => ExamDocument(
      J.str(j['label']), J.str(j['hint']), J.boolean(j['required']));
}

/// One time slot of a day (GET /v1/exam-booking/slots).
class ExamSlot {
  final String start;
  final String label;
  final int left;
  const ExamSlot(this.start, this.label, this.left);

  factory ExamSlot.fromJson(Map<String, dynamic> j) =>
      ExamSlot(J.str(j['start']), J.str(j['label']), J.integer(j['left']));
}
