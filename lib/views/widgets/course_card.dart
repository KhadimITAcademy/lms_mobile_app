import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../controllers/catalog_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/checkout_repository.dart';
import '../../models/course_model.dart';
import 'common_widgets.dart';

/// Course thumbnail (400×267 on the website) with badges.
class CourseThumb extends StatelessWidget {
  final CourseModel course;
  final double? height;
  final double radius;
  final bool badges;

  const CourseThumb(
    this.course, {
    super.key,
    this.height,
    this.radius = 12,
    this.badges = true,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        children: [
          AspectRatio(
            aspectRatio: 400 / 267,
            // server URL or (old static data) an asset
            child: NetImage(
              course.thumbnail,
              height: height,
              fallback: Container(
                color: AppColors.lightBlue,
                child: const Icon(
                  Icons.school_rounded,
                  color: AppColors.primary,
                  size: 40,
                ),
              ),
            ),
          ),
          // admin > course > Course Voucher Offer (as the website's card badge)
          if (FeatureFlags.examSales && badges && course.voucherOfferPercent != null)
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Voucher ${_pct(course.voucherOfferPercent!)} off',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          if (badges && (course.isFeatured || course.isNew))
            Positioned(
              left: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: course.isFeatured ? AppColors.lime : AppColors.yellow,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  course.isFeatured ? 'Featured' : 'New',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A category's logo (uploaded in the admin), else its initials, else its icon.
class CategoryLogo extends StatelessWidget {
  final CategoryModel category;
  final double size;
  const CategoryLogo(this.category, {super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    final c = category;
    final initials = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: c.initials.isEmpty
          ? Icon(c.icon, color: c.color, size: size * 0.7)
          : Text(
              c.initials,
              style: TextStyle(
                color: c.color,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.36,
              ),
            ),
    );
    if (c.image == null) {
      // old static list: its own icon
      return c.slug.isEmpty ? Icon(c.icon, color: c.color, size: size) : initials;
    }
    return NetImage(c.image,
        width: size, height: size, fit: BoxFit.contain, fallback: initials);
  }
}

/// 90.0 → "90%", 12.5 → "12.5%"
String _pct(double v) =>
    '${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1)}%';

class WishlistHeart extends StatelessWidget {
  final CourseModel course;
  final double size;
  const WishlistHeart(this.course, {super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    final c = CatalogController.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final on = c.isWishlisted(course.id);
        return InkWell(
          customBorder: const CircleBorder(),
          onTap: () => toggleWishlist(context, course.id),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Icon(
              on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: size,
              color: on ? AppColors.red : AppColors.text,
            ),
          ),
        );
      },
    );
  }
}

/// Heart tap: log in first, students only, then POST /v1/student/wishlist/{id}
/// (the heart turns at once and back again on an error).
Future<void> toggleWishlist(BuildContext context, int courseId) async {
  if (!context.requireLogin()) return;
  if (!AuthController.instance.isStudent) {
    showSnack(context, 'Only students can add courses to wishlist.');
    return;
  }
  final c = CatalogController.instance;
  final was = c.isWishlisted(courseId);
  try {
    final msg = await c.toggleWishlist(courseId);
    if (context.mounted) {
      showSnack(context, msg ?? (was ? 'Removed from wishlist' : 'Added to wishlist'));
    }
  } on ApiException catch (e) {
    if (context.mounted) showSnack(context, e.message);
  }
}

class PriceText extends StatelessWidget {
  final CourseModel course;
  final double size;
  const PriceText(this.course, {super.key, this.size = 16});

  @override
  Widget build(BuildContext context) {
    // Wrap: the old price moves under the price when space is tight.
    return Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        Text(
          course.price,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w700,
            color: course.isFree ? AppColors.green : AppColors.primary,
          ),
        ),
        if (course.oldPrice != null)
          Text(
            course.oldPrice!,
            style: TextStyle(
              fontSize: size - 3,
              color: AppColors.muted,
              decoration: TextDecoration.lineThrough,
            ),
          ),
      ],
    );
  }
}

/// "Add to Cart" (F06, F07). A student: the website cart. A visitor: the
/// cart on the phone when the admin turned Guest checkout on, else Log In.
/// A free course is enrolled instead. Returns true when it is in the cart.
Future<bool> addToCart(BuildContext context, CourseModel course, {bool quiet = false}) async {
  final cart = CartController.instance;
  if (AuthController.instance.isInstructor) {
    showSnack(context, 'Log in as a student to buy courses.');
    return false;
  }
  if (course.isFree) {
    await enrollFree(context, course);
    return false;
  }
  if (!cart.canBuy) {
    context.go(AppRoutes.login);
    return false;
  }
  try {
    final msg = await cart.add(course.id);
    if (!quiet && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(msg),
            action: SnackBarAction(
              label: 'VIEW CART',
              textColor: AppColors.lime,
              onPressed: () => context.go(AppRoutes.cart),
            ),
          ),
        );
    }
    return true;
  } on ApiException catch (e) {
    if (context.mounted) showSnack(context, e.message);
    return false;
  }
}

/// "Buy Now": into the cart, then the cart page (website: purchase/course).
Future<void> buyNow(BuildContext context, CourseModel course) async {
  if (await addToCart(context, course, quiet: true) && context.mounted) {
    context.go(AppRoutes.cart);
  }
}

/// "Enroll Free" (website: purchase/course for a free course).
Future<void> enrollFree(BuildContext context, CourseModel course) async {
  if (!context.requireLogin()) return;
  if (!AuthController.instance.isStudent) {
    showSnack(context, 'Log in as a student to enroll.');
    return;
  }
  try {
    final msg = await CheckoutRepository.instance.enrollFree(course.id);
    if (context.mounted) showSnack(context, msg);
  } on ApiException catch (e) {
    if (context.mounted) showSnack(context, e.message);
  }
}

/// Vertical course card used in horizontal lists and grids (F03, F06).
class CourseCard extends StatelessWidget {
  final CourseModel course;
  final double width;

  const CourseCard(this.course, {super.key, this.width = 250});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: AppCard(
        padding: const EdgeInsets.all(10),
        onTap: () => context.go(AppRoutes.courseDetails, course),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                CourseThumb(course),
                Positioned(right: 6, top: 6, child: WishlistHeart(course)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              course.category.toUpperCase(),
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              course.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'by ${course.instructor}',
              style: const TextStyle(fontSize: 12, color: AppColors.text),
            ),
            const SizedBox(height: 6),
            // Narrow card (2 per screen): stars shrink a little, and
            // "lessons / hours" may go to two lines instead of overflowing.
            if (FeatureFlags.reviews) ...[
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: RatingStars(
                  course.rating,
                  size: 13,
                  count: course.reviewCount,
                ),
              ),
              const SizedBox(height: 6),
            ],
            Wrap(
              spacing: 10,
              runSpacing: 2,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.play_lesson_outlined,
                      size: 14,
                      color: AppColors.muted,
                    ),
                    Flexible(
                      child: Text(
                        ' ${course.lessons} lessons',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppColors.muted,
                    ),
                    Flexible(
                      child: Text(
                        ' ${course.hours}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: PriceText(course)),
                SizedBox(
                  height: 34,
                  child: IconButton.filled(
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.lightBlue,
                      foregroundColor: AppColors.primary,
                    ),
                    onPressed: () => addToCart(context, course),
                    icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal course row used in lists (F06 list view, S10, search).
class CourseListTile extends StatelessWidget {
  final CourseModel course;
  final Widget? trailing;
  final VoidCallback? onTap;

  const CourseListTile(this.course, {super.key, this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(bottom: 12),
      onTap: onTap ?? () => context.go(AppRoutes.courseDetails, course),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 118, child: CourseThumb(course, radius: 10)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'by ${course.instructor} · ${course.lessons} lessons',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.text),
                ),
                const SizedBox(height: 4),
                if (FeatureFlags.reviews) ...[
                  RatingStars(course.rating, size: 12, count: course.reviewCount),
                  const SizedBox(height: 4),
                ],
                Row(
                  children: [
                    Expanded(child: PriceText(course, size: 14.5)),
                    ?trailing,
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Carousel of course cards: two full cards per phone screen (three on a
/// tablet), with ‹ › arrow buttons for the previous / next card. Swiping
/// also works; after a swipe the row snaps to the nearest card.
class CourseCarousel extends StatefulWidget {
  final List<CourseModel> courses;

  const CourseCarousel(this.courses, {super.key});

  @override
  State<CourseCarousel> createState() => _CourseCarouselState();
}

class _CourseCarouselState extends State<CourseCarousel> {
  static const _side = 16.0;
  static const _gap = 12.0;

  final _scroll = ScrollController();
  bool _canBack = false;
  bool _canNext = false;
  double _step = 1;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateArrows);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _updateArrows() {
    if (!mounted || !_scroll.hasClients) return;
    final p = _scroll.position;
    final back = p.pixels > 1;
    final next = p.pixels < p.maxScrollExtent - 1;
    if (back != _canBack || next != _canNext) {
      setState(() {
        _canBack = back;
        _canNext = next;
      });
    }
  }

  /// Scrolls so that card [index] is the first one shown.
  void _goTo(int index) {
    final max = _scroll.position.maxScrollExtent;
    _scroll.animateTo(
      (index * _step).clamp(0.0, max),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOut,
    );
  }

  int get _first => (_scroll.offset / _step).round();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final perView = box.maxWidth >= 600 ? 3 : 2;
        final cardWidth =
            (box.maxWidth - 2 * _side - _gap * (perView - 1)) / perView;
        _step = cardWidth + _gap;
        // Arrows sit on the middle of the thumbnail (10 = card padding).
        final arrowTop = 10 + (cardWidth - 20) * 267 / 400 / 2 - 18;
        WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
        return Stack(
          children: [
            NotificationListener<ScrollEndNotification>(
              // Snap to a card after a swipe.
              onNotification: (n) {
                final target = _first * _step;
                if ((_scroll.offset - target).abs() > 1) {
                  Future.microtask(() => _goTo(_first));
                }
                return false;
              },
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: _side),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < widget.courses.length; i++) ...[
                        if (i > 0) const SizedBox(width: _gap),
                        CourseCard(widget.courses[i], width: cardWidth),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (_canBack)
              Positioned(
                left: 4,
                top: arrowTop,
                child: SizedBox(
                  child: _Arrow(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Previous',
                    onTap: () => _goTo(_first - 1),
                  ),
                ),
              ),
            if (_canNext)
              Positioned(
                right: 4,
                top: arrowTop,
                child: SizedBox(
                  child: _Arrow(
                    icon: Icons.chevron_right_rounded,
                    tooltip: 'Next',
                    onTap: () => _goTo(_first + 1),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Arrow extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _Arrow({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        elevation: 3,
        shadowColor: Colors.black26,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
        ),
      ),
    );
  }
}
