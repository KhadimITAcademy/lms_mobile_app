import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../controllers/catalog_controller.dart';
import '../student/player_quiz_views.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/html_text.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../models/catalog_models.dart';
import '../../models/content_models.dart';
import '../../models/course_model.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/course_card.dart';
import '../widgets/report_button.dart';

/// F07 – Course details (web: /course/{slug}, API: GET /v1/courses/{slug}).
/// [course] is the card that was tapped: its title shows while the rest loads.
class CourseDetailsView extends StatefulWidget {
  final CourseModel course;
  const CourseDetailsView({super.key, required this.course});

  @override
  State<CourseDetailsView> createState() => _CourseDetailsViewState();
}

class _CourseDetailsViewState extends State<CourseDetailsView> {
  late Future<CourseDetails> _future = _load();

  Future<CourseDetails> _load() async {
    final key = widget.course.slug.isNotEmpty
        ? widget.course.slug
        : '${widget.course.id}';
    final d = await CatalogRepository.instance.course(key);
    CatalogController.instance.remember([d.course, ...d.related]);
    return d;
  }

  void _retry() => setState(() {
        _future = _load();
      });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CourseDetails>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasData) {
          return _CourseDetailsPage(
            details: snap.data!,
            onRefresh: () async {
              final f = _load();
              setState(() => _future = f);
              await f;
            },
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.course.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: snap.hasError
              ? ErrorView.of(snap.error!, onRetry: _retry)
              : const LoadingView(),
        );
      },
    );
  }
}

class _CourseDetailsPage extends StatelessWidget {
  final CourseDetails details;
  final Future<void> Function() onRefresh;
  const _CourseDetailsPage({required this.details, required this.onRefresh});

  CourseModel get course => details.course;

  @override
  Widget build(BuildContext context) {
    final auth = AuthController.instance;
    final enrolled = auth.isStudent && details.isEnrolled;
    final owner = auth.isInstructor && auth.user?.id == course.instructorId;
    final description = htmlToText(details.description);

    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 250,
              backgroundColor: AppColors.dark,
              foregroundColor: Colors.white,
              actions: [
                ReportButton(
                  ReportItem(kind: 'course', name: course.title, link: course.url),
                  color: Colors.white,
                ),
                IconButton(
                  tooltip: 'Copy link',
                  icon: const Icon(Icons.share_rounded),
                  onPressed: () =>
                      _copy(context, course.url, 'Course link copied'),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: WishlistHeart(course, size: 18),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    NetImage(details.banner ?? course.thumbnail),
                    Container(color: Colors.black26),
                    if (details.previewVideo != null) ...[
                      Center(
                        child: InkWell(
                          onTap: () => _copy(
                            context,
                            details.previewVideo!,
                            'Preview video link copied',
                          ),
                          customBorder: const CircleBorder(),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: AppColors.primary,
                              size: 38,
                            ),
                          ),
                        ),
                      ),
                      const Positioned(
                        bottom: 12,
                        left: 0,
                        right: 0,
                        child: Text(
                          'Preview this course',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (course.category.isNotEmpty) TagChip(course.category),
                    const SizedBox(height: 10),
                    Text(
                      course.title,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (course.subtitle.isNotEmpty)
                      Text(
                        course.subtitle,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 14,
                        ),
                      ),
                    const SizedBox(height: 10),
                    // no reviews yet: no "0.0" rating (as the website)
                    if (FeatureFlags.reviews && details.reviewTotal > 0)
                      RatingStars(
                        details.reviewAverage,
                        size: 15,
                        count: details.reviewTotal,
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      children: [
                        if (course.students > 0)
                          _meta(
                            Icons.people_alt_outlined,
                            '${course.students} students',
                          ),
                        if (course.level.isNotEmpty)
                          _meta(
                            Icons.signal_cellular_alt_rounded,
                            course.level,
                          ),
                        if (course.language.isNotEmpty)
                          _meta(Icons.language_rounded, course.language),
                        _meta(
                          Icons.play_lesson_outlined,
                          '${details.lessonCount} lessons',
                        ),
                        if (course.durationSeconds > 0)
                          _meta(Icons.schedule_rounded, course.hours),
                        _meta(Icons.all_inclusive_rounded, details.access),
                        if (course.lastUpdated.isNotEmpty)
                          _meta(
                            Icons.update_rounded,
                            'Updated ${course.lastUpdated}',
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _priceBox(context, enrolled, owner),
                    if (details.trainingFormats.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _trainingFormats(context),
                    ],
                    if (FeatureFlags.examSales && details.voucherOffer != null)
                      _voucherOffer(context, details.voucherOffer!, enrolled),
                    _block("What you'll learn", CheckList(details.outcomes)),
                    _block(
                      'This course includes',
                      CheckList(
                        [for (final i in details.includes) if (!FeatureFlags.hidesText(i)) i],
                        icon: Icons.task_alt_rounded,
                      ),
                    ),
                    _block(
                      'Requirements',
                      CheckList(
                        details.requirements,
                        icon: Icons.arrow_right_rounded,
                      ),
                    ),
                    _block(
                      'Who this course is for',
                      CheckList(details.audiences, icon: Icons.person_rounded),
                    ),
                    if (description.isNotEmpty)
                      _block(
                        'Description',
                        Text(
                          description,
                          style: const TextStyle(
                            color: AppColors.text,
                            height: 1.6,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    if (details.sections.isNotEmpty) _curriculum(),
                    if (details.instructor != null)
                      _instructorCard(context, details.instructor!),
                    if (FeatureFlags.reviews) _reviews(),
                    if (FeatureFlags.faqs(details.faqs).isNotEmpty)
                      _block(
                        'FAQs',
                        Column(
                          children: [
                            for (final f in FeatureFlags.faqs(details.faqs))
                              ExpansionTile(
                                tilePadding: EdgeInsets.zero,
                                title: Text(
                                  f.question,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Text(
                                      htmlToText(f.answer),
                                      style: const TextStyle(
                                        color: AppColors.text,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                            ),
                            onPressed: () => _copy(
                              context,
                              details.outlineUrl,
                              'Outline link copied – open it in your browser',
                            ),
                            icon: const Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Outline',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                            ),
                            onPressed: () => _requestInfo(context),
                            icon: const Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Request Info',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (details.related.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SectionHeader('Related Courses')),
              SliverToBoxAdapter(
                child: HorizontalCards(
                  children: [for (final c in details.related) CourseCard(c)],
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: owner
            ? const _OwnerBar()
            : enrolled
            ? ElevatedButton.icon(
                onPressed: () =>
                    context.go(AppRoutes.player, PlayerArgs(course.id)),
                icon: const Icon(Icons.play_circle_rounded),
                label: const Text('Continue learning'),
              )
            : Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => addToCart(context, course),
                      child: const Text('Add to Cart'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => course.isFree
                          ? enrollFree(context, course)
                          : buyNow(context, course),
                      child: Text(course.isFree ? 'Enroll Free' : 'Buy Now'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  static void _copy(BuildContext context, String text, String message) {
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    showSnack(context, message);
  }

  Widget _meta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: AppColors.primary),
      const SizedBox(width: 4),
      Text(text, style: const TextStyle(fontSize: 12.5, color: AppColors.text)),
    ],
  );

  Widget _block(String title, Widget child) => Padding(
    padding: const EdgeInsets.only(top: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );

  Widget _priceBox(BuildContext context, bool enrolled, bool owner) => AppCard(
    color: AppColors.lightBlue,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PriceText(course, size: 24),
              if (course.oldPrice != null)
                const Text(
                  'Limited time discount',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.red,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ),
        if (!enrolled && !owner && !course.isFree)
          TextButton.icon(
            onPressed: () async {
              // a gift needs an account (website: student cart > Gift)
              if (!context.requireLogin()) return;
              if (await addToCart(context, course, quiet: true) &&
                  context.mounted) {
                context.go(
                  AppRoutes.checkout,
                  CartController.instance.checkoutRequest(gift: true),
                );
              }
            },
            icon: const Icon(Icons.card_giftcard_rounded, size: 18),
            label: const Text('Gift'),
          ),
      ],
    ),
  );

  /// admin > Training > Trainings: 1-on-1 / Public Batch / Self-paced.
  Widget _trainingFormats(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.cast_for_education_rounded, color: AppColors.purple),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Training Formats & Pricing',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Learn live with a teacher',
          style: TextStyle(fontSize: 12.5, color: AppColors.text),
        ),
        const SizedBox(height: 10),
        for (final f in details.trainingFormats)
          InkWell(
            onTap: () => context.go(AppRoutes.training, course),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              f.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (f.badge.isNotEmpty)
                              TagChip(f.badge, color: AppColors.purple),
                          ],
                        ),
                        for (final line in f.description.take(2))
                          Text(
                            line,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.text,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        f.priceText,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      if (f.oldPriceText != null)
                        Text(
                          f.oldPriceText!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      if (f.priceNote.isNotEmpty)
                        Text(
                          f.priceNote,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                    ],
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  Widget _curriculum() {
    final sections = details.sections;
    return _block(
      'Curriculum',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${sections.length} sections · ${details.lessonCount} lessons'
            '${course.durationSeconds > 0 ? ' · ${course.hours}' : ''}',
            style: const TextStyle(color: AppColors.text, fontSize: 12.5),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < sections.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: ExpansionTile(
                shape: const Border(),
                initiallyExpanded: i == 0,
                title: Text(
                  sections[i].title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  '${sections[i].lessons.length} lessons',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                children: [
                  for (final l in sections[i].lessons)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        l.isDocument
                            ? Icons.description_outlined
                            : l.hasQuiz
                            ? Icons.quiz_outlined
                            : Icons.play_circle_outline_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      title: Text(
                        l.title,
                        style: const TextStyle(fontSize: 13),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (l.isPreview)
                            const Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: TagChip('Preview', color: AppColors.green),
                            ),
                          Text(
                            l.duration,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _instructorCard(BuildContext context, InstructorBrief i) => _block(
    'Instructor',
    AppCard(
      onTap: () => context.go(
        AppRoutes.instructorProfile,
        InstructorModel(
          id: i.id,
          name: i.name,
          title: i.skills.isNotEmpty ? i.skills.first : 'Instructor',
          skills: i.skills,
          rating: i.rating,
          courses: i.courses,
          students: i.students,
          reviews: 0,
          bio: i.biography,
          photo: i.photo,
        ),
      ),
      child: Row(
        children: [
          UserAvatar(i.name, size: 56, photo: i.photo),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  i.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                if (i.skills.isNotEmpty)
                  Text(
                    i.skills.take(3).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.text,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  '${i.courses} courses · ${i.students} students',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    ),
  );

  Widget _reviews() {
    final total = details.reviewTotal;
    return _block(
      'Reviews',
      Column(
        children: [
          AppCard(
            color: AppColors.lightBlue,
            child: Row(
              children: [
                Column(
                  children: [
                    Text(
                      details.reviewAverage.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    RatingStars(details.reviewAverage, size: 13),
                    Text(
                      '$total reviews',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    children: [
                      for (final star in [5, 4, 3, 2, 1])
                        Row(
                          children: [
                            Text('$star', style: const TextStyle(fontSize: 12)),
                            const Icon(
                              Icons.star_rounded,
                              size: 12,
                              color: AppColors.star,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: LinearProgressIndicator(
                                value: total == 0
                                    ? 0
                                    : (details.stars[star] ?? 0) / total,
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(6),
                                color: AppColors.star,
                                backgroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (details.reviews.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No reviews yet. Students who take this course can rate it.',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ),
          for (final r in details.reviews)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserAvatar(r.user, size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.user,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              r.date,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                        RatingStars(r.rating, size: 12),
                        const SizedBox(height: 4),
                        Text(
                          r.text,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// "Course Voucher Offer" (admin > course): students of this course get
  /// the exam voucher at a discount. Requesting it is a student-phase action.
  Widget _voucherOffer(
    BuildContext context,
    VoucherOffer o,
    bool enrolled,
  ) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: AppCard(
      color: AppColors.mint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_offer_rounded, color: AppColors.green),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${o.discountLabel} off the ${o.voucherName} exam voucher',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Students of this course get the voucher for ${o.offerPriceText} '
            '(was ${o.priceText}, save ${o.savingText}).',
            style: const TextStyle(fontSize: 12.5, color: AppColors.text),
          ),
          if (enrolled)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => showSnack(
                  context,
                  'Voucher offer requested. Wait for approval.',
                ),
                child: const Text('Request'),
              ),
            ),
        ],
      ),
    ),
  );

  void _requestInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(c).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Request More Info',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            const LabeledField('Full name', hint: 'Your name'),
            const LabeledField(
              'Phone',
              hint: '+92 300 1234567',
              keyboard: TextInputType.phone,
            ),
            const LabeledField(
              'Message',
              hint: 'What would you like to know?',
              maxLines: 3,
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(c);
                  showSnack(context, 'Thank you! Our team will contact you.');
                },
                child: const Text('Send Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerBar extends StatelessWidget {
  const _OwnerBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'You own this course',
        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
      ),
    );
  }
}
