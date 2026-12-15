import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../models/catalog_models.dart';
import '../../models/course_model.dart';

/// The filters of a course list request (GET /v1/courses).
class CourseQuery {
  final String search;
  final List<String> categories; // slugs
  final String? price; // free | paid | discount
  final String? level; // beginner | intermediate | advanced
  final String? language;
  final double? rating;
  final String sort; // newest | trending | rating | low | high

  const CourseQuery({
    this.search = '',
    this.categories = const [],
    this.price,
    this.level,
    this.language,
    this.rating,
    this.sort = 'newest',
  });

  Map<String, dynamic> toQuery(int page, int perPage) => {
        'page': page,
        'per_page': perPage,
        if (search.trim().isNotEmpty) 'search': search.trim(),
        // several categories: categories[0]=..&categories[1]=..
        for (var i = 0; i < categories.length; i++) 'categories[$i]': categories[i],
        'price': price,
        'level': level,
        'language': language,
        if (rating != null && rating! > 0) 'rating': rating,
        if (sort != 'newest') 'sort': sort,
      };
}

/// Phase 3: home, categories, courses (F03–F08).
class CatalogRepository {
  CatalogRepository._();
  static final CatalogRepository instance = CatalogRepository._();

  final _api = ApiClient.instance;

  /// Home + the "Popular Courses" row (most enrolled), loaded together.
  Future<HomeData> home() async {
    final results = await Future.wait([
      _api.v1Get(ApiEndpoints.home),
      _api.v1Get(ApiEndpoints.courses, query: {'sort': 'trending', 'per_page': 4}),
    ]);
    return HomeData.fromJson(
      results[0].map,
      popular: [
        for (final c in results[1].list)
          if (c is Map<String, dynamic>) CourseModel.fromJson(c)
      ],
    );
  }

  Future<Paged<CategoryModel>> categories({int page = 1, String search = ''}) async {
    final res = await _api.v1Get(ApiEndpoints.categories,
        query: {'page': page, 'per_page': 50, 'search': search});
    return Paged.from(res.list, res.meta, CategoryModel.fromJson);
  }

  Future<Paged<CourseModel>> courses(CourseQuery q, {int page = 1, int perPage = 12}) async {
    final res = await _api.v1Get(ApiEndpoints.courses, query: q.toQuery(page, perPage));
    return Paged.from(res.list, res.meta, CourseModel.fromJson);
  }

  Future<CourseFilters> filters() async =>
      CourseFilters.fromJson((await _api.v1Get(ApiEndpoints.courseFilters)).map);

  Future<List<CourseSuggestion>> suggestions(String q) async {
    if (q.trim().length < 2) return const [];
    final res = await _api.v1Get(ApiEndpoints.courseSuggestions, query: {'q': q.trim()});
    return [
      for (final s in res.list)
        if (s is Map<String, dynamic>) CourseSuggestion.fromJson(s)
    ];
  }

  Future<CourseDetails> course(String slugOrId) async =>
      CourseDetails.fromJson((await _api.v1Get(ApiEndpoints.course(slugOrId))).map);

  Future<Paged<ReviewModel>> reviews(String slug, {int page = 1}) async {
    final res = await _api.v1Get(ApiEndpoints.courseReviews(slug), query: {'page': page});
    return Paged.from(res.list, res.meta, CourseDetails.reviewFromJson);
  }
}
