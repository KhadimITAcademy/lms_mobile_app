import 'package:material_ui/material_ui.dart';

import '../models/commerce_models.dart';
import '../models/content_models.dart';
import '../models/course_model.dart';

/// Static data used while the app is built UI-first.
/// Later every list here is replaced by a call to the /api/v1 backend
/// (see documentation section 9) inside the controllers.
class StaticData {
  StaticData._();

  static const _img = 'assets/images/courses';

  static const categories = <CategoryModel>[
    CategoryModel(
        id: 1,
        name: 'CompTIA',
        icon: Icons.security_rounded,
        color: Color(0xFFE11D48),
        courseCount: 14,
        subCategories: ['A+', 'Network+', 'Security+', 'CySA+', 'PenTest+']),
    CategoryModel(
        id: 2,
        name: 'AWS',
        icon: Icons.cloud_rounded,
        color: Color(0xFFF59E0B),
        courseCount: 7,
        subCategories: ['Cloud Practitioner', 'Solutions Architect', 'DevOps']),
    CategoryModel(
        id: 3,
        name: 'Microsoft',
        icon: Icons.window_rounded,
        color: Color(0xFF0EA5E9),
        courseCount: 9,
        subCategories: ['Azure', 'Security', 'Power Platform']),
    CategoryModel(
        id: 4,
        name: 'PMI',
        icon: Icons.account_tree_rounded,
        color: Color(0xFF7C3AED),
        courseCount: 5,
        subCategories: ['PMP', 'PMI-ACP', 'PgMP']),
    CategoryModel(
        id: 5,
        name: 'Cisco',
        icon: Icons.router_rounded,
        color: Color(0xFF0891B2),
        courseCount: 4,
        subCategories: ['CCNA', 'CCNP', 'CCIE']),
    CategoryModel(
        id: 6,
        name: 'EC-Council',
        icon: Icons.shield_moon_rounded,
        color: Color(0xFFDC2626),
        courseCount: 4,
        subCategories: ['CEH', 'CHFI', 'ECSA']),
    CategoryModel(
        id: 7,
        name: 'Google',
        icon: Icons.g_mobiledata_rounded,
        color: Color(0xFF16A34A),
        courseCount: 3),
    CategoryModel(
        id: 8,
        name: 'Six Sigma',
        icon: Icons.insights_rounded,
        color: Color(0xFF0D9488),
        courseCount: 3),
  ];

  static const courses = <CourseModel>[
    CourseModel(
        id: 1,
        slug: 'comptia-security-plus',
        title: 'CompTIA Security+ (SY0-701)',
        subtitle: 'Master core cybersecurity skills and pass Security+',
        thumbnail: '$_img/security_plus.png',
        category: 'CompTIA',
        instructorId: 1,
        instructor: 'Ahmed Raza',
        rating: 4.8,
        reviewCount: 126,
        lessons: 48,
        hours: '32h',
        price: '\$149',
        oldPrice: '\$249',
        isFeatured: true,
        level: 'Intermediate',
        students: 1240),
    CourseModel(
        id: 2,
        slug: 'comptia-network-plus',
        title: 'CompTIA Network+ (N10-009)',
        subtitle: 'Networking fundamentals for IT professionals',
        thumbnail: '$_img/network_plus.png',
        category: 'CompTIA',
        instructorId: 2,
        instructor: 'Sara Khan',
        rating: 4.7,
        reviewCount: 88,
        lessons: 42,
        hours: '28h',
        price: '\$129',
        oldPrice: '\$199',
        isNew: true,
        students: 860),
    CourseModel(
        id: 3,
        slug: 'aws-solutions-architect-associate',
        title: 'AWS Certified Solutions Architect – Associate',
        subtitle: 'Design resilient, high-performing AWS architectures',
        thumbnail: '$_img/aws_saa.png',
        category: 'AWS',
        instructorId: 3,
        instructor: 'Usman Ali',
        rating: 4.9,
        reviewCount: 203,
        lessons: 64,
        hours: '41h',
        price: '\$179',
        oldPrice: '\$299',
        isFeatured: true,
        level: 'Intermediate',
        students: 2100,
        vendor: 'AWS'),
    CourseModel(
        id: 4,
        slug: 'cisco-ccna',
        title: 'Cisco Certified Network Associate (CCNA)',
        subtitle: 'Routing, switching and network security',
        thumbnail: '$_img/ccna.png',
        category: 'Cisco',
        instructorId: 2,
        instructor: 'Sara Khan',
        rating: 4.6,
        reviewCount: 74,
        lessons: 55,
        hours: '36h',
        price: '\$159',
        students: 640,
        vendor: 'Cisco'),
    CourseModel(
        id: 5,
        slug: 'pmp',
        title: 'Project Management Professional (PMP)',
        subtitle: '35 contact hours, exam-focused PMP prep',
        thumbnail: '$_img/pmp.png',
        category: 'PMI',
        instructorId: 4,
        instructor: 'Fatima Noor',
        rating: 4.8,
        reviewCount: 152,
        lessons: 38,
        hours: '35h',
        price: '\$199',
        oldPrice: '\$349',
        isFeatured: true,
        level: 'Advanced',
        students: 1530,
        vendor: 'PMI'),
    CourseModel(
        id: 6,
        slug: 'az-104',
        title: 'Microsoft Azure Administrator (AZ-104)',
        subtitle: 'Manage Azure identities, storage and networking',
        thumbnail: '$_img/az104.png',
        category: 'Microsoft',
        instructorId: 3,
        instructor: 'Usman Ali',
        rating: 4.7,
        reviewCount: 61,
        lessons: 46,
        hours: '30h',
        price: '\$139',
        isNew: true,
        students: 720,
        vendor: 'Microsoft'),
    CourseModel(
        id: 7,
        slug: 'comptia-a-plus',
        title: 'CompTIA A+ Core 2 (220-1102)',
        subtitle: 'Operating systems, security and troubleshooting',
        thumbnail: '$_img/a_plus.png',
        category: 'CompTIA',
        instructorId: 1,
        instructor: 'Ahmed Raza',
        rating: 4.5,
        reviewCount: 39,
        lessons: 36,
        hours: '24h',
        price: 'Free',
        isFree: true,
        level: 'Beginner',
        students: 3200),
    CourseModel(
        id: 8,
        slug: 'chfi',
        title: 'Computer Hacking Forensic Investigator (CHFI)',
        subtitle: 'Digital forensics and incident investigation',
        thumbnail: '$_img/chfi.png',
        category: 'EC-Council',
        instructorId: 1,
        instructor: 'Ahmed Raza',
        rating: 4.6,
        reviewCount: 27,
        lessons: 40,
        hours: '29h',
        price: '\$189',
        oldPrice: '\$259',
        level: 'Advanced',
        students: 310,
        vendor: 'EC-Council'),
    CourseModel(
        id: 9,
        slug: 'comptia-cysa',
        title: 'CompTIA CySA+ Cybersecurity Analyst',
        subtitle: 'Threat detection, analysis and response',
        thumbnail: '$_img/cysa.png',
        category: 'CompTIA',
        instructorId: 1,
        instructor: 'Ahmed Raza',
        rating: 4.7,
        reviewCount: 44,
        lessons: 50,
        hours: '33h',
        price: '\$169',
        level: 'Advanced',
        students: 410),
    CourseModel(
        id: 10,
        slug: 'six-sigma-green-belt',
        title: 'Six Sigma Green Belt',
        subtitle: 'Process improvement and quality management',
        thumbnail: '$_img/six_sigma.png',
        category: 'Six Sigma',
        instructorId: 4,
        instructor: 'Fatima Noor',
        rating: 4.4,
        reviewCount: 18,
        lessons: 30,
        hours: '20h',
        price: '\$99',
        students: 280,
        vendor: 'Six Sigma'),
  ];

  static CourseModel course(int id) =>
      courses.firstWhere((c) => c.id == id, orElse: () => courses.first);

  static const sections = <SectionModel>[
    SectionModel(id: 1, title: 'Introduction', lessons: [
      LessonModel(
          id: 1, title: 'Welcome to the course', duration: '04:12', isPreview: true),
      LessonModel(
          id: 2, title: 'Exam objectives & how to study', duration: '09:30', isPreview: true),
      LessonModel(
          id: 3, title: 'Course outline (PDF)', duration: '2 pages', isDocument: true),
    ]),
    SectionModel(id: 2, title: 'General Security Concepts', lessons: [
      LessonModel(id: 4, title: 'Security controls', duration: '18:05'),
      LessonModel(id: 5, title: 'CIA triad & non-repudiation', duration: '14:40', hasQuiz: true),
      LessonModel(id: 6, title: 'Zero Trust architecture', duration: '16:22'),
    ]),
    SectionModel(id: 3, title: 'Threats, Vulnerabilities & Mitigations', lessons: [
      LessonModel(id: 7, title: 'Threat actors and motivations', duration: '21:10'),
      LessonModel(id: 8, title: 'Malware and attack vectors', duration: '19:48', isLocked: true),
      LessonModel(id: 9, title: 'Section quiz', duration: '10 Qs', hasQuiz: true, isLocked: true),
    ]),
    SectionModel(id: 4, title: 'Security Architecture', lessons: [
      LessonModel(id: 10, title: 'Cloud & on-prem models', duration: '22:15', isLocked: true),
      LessonModel(id: 11, title: 'Network infrastructure security', duration: '25:01', isLocked: true),
    ]),
  ];

  static const outcomes = [
    'Understand core security concepts and controls',
    'Identify threats, attacks and vulnerabilities',
    'Implement secure network and cloud architecture',
    'Pass the CompTIA Security+ SY0-701 exam',
  ];
  static const requirements = [
    'Basic networking knowledge (Network+ recommended)',
    'A computer with internet access',
  ];
  static const audience = [
    'IT support staff moving into security',
    'Students preparing for their first security certification',
  ];
  static const includes = [
    '32 hours on-demand video',
    'Practice quizzes',
    'Downloadable resources',
    'Certificate of completion',
  ];

  static const trainingFormats = <TrainingFormat>[
    TrainingFormat('1-on-1', '\$450', 'Most flexible', 'per training'),
    TrainingFormat('Public Batch', '\$220', 'Popular', 'per seat'),
    TrainingFormat('Self-paced', '\$149', 'Best value', 'lifetime access'),
  ];

  static const batches = <TrainingBatch>[
    TrainingBatch('Batch 14 – Weekend', '10 Jan – 28 Feb 2027', 'Sat & Sun · 10:00 AM', 8),
    TrainingBatch('Batch 15 – Evening', '18 Jan – 15 Mar 2027', 'Mon–Wed–Fri · 7:00 PM', 12),
    TrainingBatch('Batch 16 – Fast track', '1 Feb – 20 Feb 2027', 'Daily · 6:00 PM', 4),
  ];

  static const reviews = <ReviewModel>[
    ReviewModel(
        user: 'Bilal Ahmed',
        rating: 5,
        text: 'Passed Security+ on my first attempt. The practice quizzes were spot on!',
        date: '2 weeks ago',
        likes: 14),
    ReviewModel(
        user: 'Ayesha Malik',
        rating: 4.5,
        text: 'Very clear explanations and the instructor answers questions quickly.',
        date: '1 month ago',
        likes: 8),
    ReviewModel(
        user: 'Hamza Tariq',
        rating: 5,
        text: 'The live 1-on-1 training plus voucher bundle saved me a lot of money.',
        date: '2 months ago',
        likes: 5),
  ];

  static const courseFaqs = <FaqModel>[
    FaqModel('Is the exam voucher included?',
        'No, but you can add an official exam voucher at a discount from the Vouchers section.'),
    FaqModel('How long do I have access?',
        'You get lifetime access to all lessons and future updates.'),
    FaqModel('Do I get a certificate?',
        'Yes. A certificate is created automatically when your progress reaches 100%.'),
  ];

  static const generalFaqs = <FaqModel>[
    FaqModel('How do I buy an exam voucher?',
        'Open Vouchers, choose the vendor and exam, select quantity and pay. Your code appears in My Vouchers.'),
    FaqModel('Can I pay with a bank transfer?',
        'Yes. Choose Offline payment at checkout and upload your bank receipt. We confirm it within 24 hours.'),
    FaqModel('Where are your exam centers?',
        'We have NCTA proctored exam centers in Lahore, Karachi and Islamabad.'),
    FaqModel('Can I get a refund?',
        'Please read our Refund Policy. Courses can be refunded within 7 days if less than 20% is watched.'),
  ];

  static const instructors = <InstructorModel>[
    InstructorModel(
        id: 1,
        name: 'Ahmed Raza',
        title: 'Cybersecurity Trainer · CISSP',
        skills: ['Security+', 'CySA+', 'Ethical Hacking'],
        rating: 4.8,
        courses: 6,
        students: 5100,
        reviews: 236,
        bio: 'Ahmed has 12+ years of experience in network security and has trained more than 5,000 professionals for CompTIA and EC-Council certifications.'),
    InstructorModel(
        id: 2,
        name: 'Sara Khan',
        title: 'Network Engineer · CCNP',
        skills: ['CCNA', 'Network+', 'Routing'],
        rating: 4.7,
        courses: 4,
        students: 2300,
        reviews: 162,
        bio: 'Sara is a Cisco certified network engineer who loves making networking simple.'),
    InstructorModel(
        id: 3,
        name: 'Usman Ali',
        title: 'Cloud Architect · AWS & Azure',
        skills: ['AWS', 'Azure', 'DevOps'],
        rating: 4.9,
        courses: 5,
        students: 3900,
        reviews: 274,
        bio: 'Usman designs cloud solutions for enterprises and teaches AWS and Azure certification tracks.'),
    InstructorModel(
        id: 4,
        name: 'Fatima Noor',
        title: 'Project Manager · PMP, PMI-ACP',
        skills: ['PMP', 'Agile', 'Six Sigma'],
        rating: 4.8,
        courses: 3,
        students: 1800,
        reviews: 170,
        bio: 'Fatima has managed IT projects for 10 years and coaches students to pass PMP on the first try.'),
  ];

  static InstructorModel instructor(int id) =>
      instructors.firstWhere((i) => i.id == id, orElse: () => instructors.first);

  static const education = <EducationModel>[
    EducationModel('MS Information Security', 'NUST, Islamabad', '2012 – 2014',
        'Thesis on intrusion detection systems.'),
    EducationModel('BS Computer Science', 'FAST, Lahore', '2008 – 2012'),
  ];

  static const vendors = <VendorModel>[
    VendorModel(1, 'CompTIA', Color(0xFFE11D48), 12),
    VendorModel(2, 'AWS', Color(0xFFF59E0B), 6),
    VendorModel(3, 'Microsoft', Color(0xFF0EA5E9), 8),
    VendorModel(4, 'Cisco', Color(0xFF0891B2), 4),
    VendorModel(5, 'PMI', Color(0xFF7C3AED), 3),
    VendorModel(6, 'EC-Council', Color(0xFFDC2626), 5),
  ];

  static const vouchers = <VoucherModel>[
    VoucherModel(id: 1, vendorId: 1, examName: 'CompTIA Security+', examCode: 'SY0-701', price: 299, oldPrice: 404),
    VoucherModel(id: 2, vendorId: 1, examName: 'CompTIA Network+', examCode: 'N10-009', price: 279, oldPrice: 369),
    VoucherModel(id: 3, vendorId: 1, examName: 'CompTIA A+ Core 1', examCode: '220-1101', price: 199, oldPrice: 253),
    VoucherModel(id: 4, vendorId: 1, examName: 'CompTIA CySA+', examCode: 'CS0-003', price: 329, oldPrice: 404),
    VoucherModel(id: 5, vendorId: 2, examName: 'AWS Solutions Architect Associate', examCode: 'SAA-C03', price: 140, oldPrice: 150),
    VoucherModel(id: 6, vendorId: 3, examName: 'Azure Administrator', examCode: 'AZ-104', price: 120, oldPrice: 165),
  ];

  static const blogs = <BlogModel>[
    BlogModel(
        id: 1,
        title: 'How to pass CompTIA Security+ on your first attempt',
        category: 'Certification Tips',
        author: 'Ahmed Raza',
        date: '04 Dec 2026',
        views: 1820,
        likes: 64,
        excerpt: 'A 6-week study plan, the best practice tests and the mistakes most students make.',
        thumbnail: '$_img/security_plus.png'),
    BlogModel(
        id: 2,
        title: 'AWS vs Azure: which cloud certification first?',
        category: 'Cloud',
        author: 'Usman Ali',
        date: '27 Nov 2026',
        views: 1240,
        likes: 41,
        excerpt: 'Job market in Pakistan, salaries and the easiest path into cloud careers.',
        thumbnail: '$_img/aws_saa.png'),
    BlogModel(
        id: 3,
        title: 'PMP exam changes in 2027 – what you need to know',
        category: 'Project Management',
        author: 'Fatima Noor',
        date: '15 Nov 2026',
        views: 980,
        likes: 22,
        excerpt: 'New exam content outline, agile focus and how to update your preparation.',
        thumbnail: '$_img/pmp.png'),
  ];

  static const comments = <CommentModel>[
    CommentModel('Zain Abbas', 'Very helpful, thanks! Which practice test do you recommend?', '2 days ago', [
      CommentModel('Ahmed Raza', 'Try the quizzes inside our Security+ course, they match the exam style.', '1 day ago'),
    ]),
    CommentModel('Maryam Iqbal', 'Booked my exam at the Lahore center after reading this.', '3 days ago'),
  ];

  static const liveClasses = <LiveClassModel>[
    LiveClassModel(id: 1, title: 'Security+ Exam Q&A Session', instructor: 'Ahmed Raza', category: 'CompTIA', date: 'Today, 08 Dec', time: '07:00 PM', duration: '60 min', price: '\$10', status: 'live', paid: true, studentsPaid: 34),
    LiveClassModel(id: 2, title: 'AWS VPC Deep Dive', instructor: 'Usman Ali', category: 'AWS', date: '10 Dec 2026', time: '08:00 PM', duration: '90 min', price: '\$15', status: 'upcoming', studentsPaid: 21),
    LiveClassModel(id: 3, title: 'PMP Agile Mindset Workshop', instructor: 'Fatima Noor', category: 'PMI', date: '14 Dec 2026', time: '06:00 PM', duration: '120 min', price: 'Free', status: 'upcoming', paid: true, studentsPaid: 58),
    LiveClassModel(id: 4, title: 'Subnetting Made Easy', instructor: 'Sara Khan', category: 'Cisco', date: '01 Dec 2026', time: '07:30 PM', duration: '60 min', price: '\$10', status: 'ended', paid: true, studentsPaid: 40),
  ];

  static const examTypes = ['CompTIA (Pearson VUE)', 'AWS', 'Microsoft', 'Cisco', 'NCTA Proctored'];
  static const examCenters = ['Lahore – Gulberg Center', 'Karachi – Shahrah-e-Faisal', 'Islamabad – Blue Area'];
  static const universities = ['NUST', 'FAST-NUCES', 'LUMS', 'COMSATS', 'University of Punjab', 'Other'];
  static const timeSlots = ['09:00 AM', '10:00 AM', '11:30 AM', '01:00 PM', '02:00 PM', '03:30 PM', '05:00 PM'];

  static const tickets = <TicketModel>[
    TicketModel('TK-2045', 'Video not playing on lesson 12', 'Technical', 'open', '2 h ago'),
    TicketModel('TK-2031', 'Need invoice with company name', 'Billing', 'pending', 'Yesterday'),
    TicketModel('TK-1988', 'Change exam date', 'Exam Booking', 'closed', '1 week ago'),
  ];

  static const ticketMessages = <ChatMessage>[
    ChatMessage('Hello, lesson 12 video of Security+ is not playing. It shows a black screen.', true, '10:02 AM'),
    ChatMessage('Hi! Thanks for reaching out. Could you tell us which device and app version you are using?', false, '10:15 AM'),
    ChatMessage('Android 15, app version 1.0.0', true, '10:18 AM'),
    ChatMessage('Thanks, we have re-processed the video. Please try again now.', false, '11:40 AM'),
  ];

  static const conversations = <ConversationModel>[
    ConversationModel('Ahmed Raza', 'Sure, I will share the notes after class.', '10:24 AM', 2),
    ConversationModel('Sara Khan', 'Your CCNA lab schedule is ready.', 'Yesterday', 0),
    ConversationModel('Usman Ali', 'Great progress on the AWS course!', 'Mon', 0),
  ];

  static const chat = <ChatMessage>[
    ChatMessage('Assalam o Alaikum sir, can you share the notes of today\'s class?', true, '10:12 AM'),
    ChatMessage('Walaikum Assalam! Yes, they will be in the Resources tab.', false, '10:20 AM'),
    ChatMessage('Sure, I will share the notes after class.', false, '10:24 AM'),
  ];

  static const certificates = <CertificateModel>[
    CertificateModel('ITA-CERT-7F21A9', 'CompTIA A+ Core 2 (220-1102)', '03 Dec 2026', 'Muhammad Ali'),
    CertificateModel('ITA-CERT-5C88D2', 'Six Sigma Green Belt', '18 Oct 2026', 'Muhammad Ali'),
  ];

  static const quiz = QuizModel(
    title: 'CIA Triad & Security Controls',
    totalMarks: 50,
    passMark: 30,
    duration: '00:15:00',
    attemptsLeft: 2,
    questions: [
      QuestionModel('Which part of the CIA triad makes sure data is not changed without permission?',
          QuestionType.mcq, ['Confidentiality', 'Integrity', 'Availability', 'Authentication'], [1]),
      QuestionModel('Select ALL the examples of technical (logical) controls.', QuestionType.multi,
          ['Firewall', 'Security guard', 'Encryption', 'Acceptable use policy'], [0, 2]),
      QuestionModel('Multi-factor authentication increases security.', QuestionType.trueFalse,
          ['True', 'False'], [0]),
      QuestionModel('A ______ is a weakness that can be exploited by a threat.', QuestionType.fillBlank,
          ['vulnerability'], [0]),
      QuestionModel('Which control type is a CCTV camera?', QuestionType.mcq,
          ['Corrective', 'Detective', 'Compensating', 'Directive'], [1]),
    ],
  );

  static const payouts = <PayoutModel>[
    PayoutModel('\$300.00', 'USDT · TQ7x…3nXv', 'pending', '06 Dec 2026'),
    PayoutModel('\$450.00', 'USDT · TQ7x…3nXv', 'paid', '20 Nov 2026', txHash: '0x8fa3…c21d'),
    PayoutModel('\$200.00', 'Bitcoin · bc1q…7h2e', 'rejected', '02 Nov 2026', note: 'Wallet address did not match the network.'),
    PayoutModel('\$620.00', 'USDT · TQ7x…3nXv', 'paid', '10 Oct 2026', txHash: '0x11be…e90a'),
  ];

  static const wallets = <WalletModel>[
    WalletModel('USDT', 'TQ7xF3mZp1aBcD8eRt5yU2iH9KpLwQ3nXv'),
    WalletModel('Bitcoin', 'bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx7h2e'),
  ];

  static const sales = <SaleModel>[
    SaleModel('INV-10234', 'CompTIA Security+', 'Bilal Ahmed', '\$149.00', '\$104.30', '08 Dec 2026'),
    SaleModel('INV-10229', 'CompTIA CySA+', 'Ayesha Malik', '\$169.00', '\$118.30', '07 Dec 2026'),
    SaleModel('INV-10215', 'CompTIA Security+', 'Hamza Tariq', '\$149.00', '\$104.30', '05 Dec 2026'),
    SaleModel('INV-10201', 'CHFI', 'Zain Abbas', '\$189.00', '\$132.30', '03 Dec 2026'),
    SaleModel('INV-10190', 'CompTIA Security+', 'Maryam Iqbal', '\$149.00', '\$104.30', '01 Dec 2026'),
  ];

  static const students = <StudentModel>[
    StudentModel('Bilal Ahmed', 'bilal@example.com', 'CompTIA Security+', '08 Dec 2026', 0.12),
    StudentModel('Ayesha Malik', 'ayesha@example.com', 'CompTIA CySA+', '07 Dec 2026', 0.45),
    StudentModel('Hamza Tariq', 'hamza@example.com', 'CompTIA Security+', '05 Dec 2026', 0.78),
    StudentModel('Zain Abbas', 'zain@example.com', 'CHFI', '03 Dec 2026', 1.0),
    StudentModel('Maryam Iqbal', 'maryam@example.com', 'CompTIA Security+', '01 Dec 2026', 0.33),
  ];

  static const jobs = <JobModel>[
    JobModel('Cybersecurity Trainer', 'Full time', 'Lahore', '3 days ago'),
    JobModel('Sales Executive – Training', 'Full time', 'Karachi', '1 week ago'),
    JobModel('Flutter Developer', 'Remote', 'Pakistan', '2 weeks ago'),
  ];

  static const helpTopics = <(IconData, String, int)>[
    (Icons.person_outline_rounded, 'Account & Login', 6),
    (Icons.payments_outlined, 'Payments & Refunds', 8),
    (Icons.play_circle_outline_rounded, 'Courses & Videos', 10),
    (Icons.confirmation_number_outlined, 'Exam Vouchers', 5),
    (Icons.event_available_outlined, 'Exam Booking', 7),
    (Icons.workspace_premium_outlined, 'Certificates', 4),
  ];

  static const monthlyRevenue = <double>[320.0, 410, 380, 520, 610, 560, 720, 690, 810, 760, 880, 940];
  static const lastYearRevenue = <double>[210.0, 260, 300, 280, 350, 400, 380, 450, 470, 520, 560, 600];
  static const profileViews = <double>[42.0, 55, 38, 61, 70, 66, 81];

}
