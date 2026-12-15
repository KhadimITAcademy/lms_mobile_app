import 'package:material_ui/material_ui.dart';

import '../core/network/api_client.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/static_data.dart';
import '../models/catalog_models.dart';
import '../models/course_model.dart';
import '../views/widgets/async_views.dart';

enum PriceFilter { all, free, paid }

enum SortOption { newest, popular, priceLow, priceHigh }

/// Course catalogue: search, filters, sort and wishlist (F04, F05, F06, S10).
///
/// The list comes from GET /api/v1/courses, a page at a time (same search and
/// filters as the website). Filter options come from /v1/courses/filters.
/// The wishlist lives on the server for a logged-in student
/// (POST /v1/student/wishlist/{id}); without a token (tests, demo users) it is
/// kept on the phone.
class CatalogController extends ChangeNotifier {
  CatalogController._();
  static final CatalogController instance = CatalogController._();

  final _repo = CatalogRepository.instance;

  // ---------------- wishlist ----------------

  final Set<int> _wishlist = {};

  /// Every course card seen from the server, so the wishlist can show them.
  final Map<int, CourseModel> _known = {};

  bool isWishlisted(int id) => _wishlist.contains(id);
  int get wishlistCount => _wishlist.length;
  List<CourseModel> get wishlist => [
        for (final id in _wishlist)
          if (_known[id] != null)
            _known[id]!
          else
            ...StaticData.courses.where((c) => c.id == id),
      ];

  /// Adds / removes at once (the heart turns), then asks the server. Returns
  /// the server's message; on an error the heart turns back and it throws.
  Future<String?> toggleWishlist(int id) async {
    final had = _wishlist.contains(id);
    had ? _wishlist.remove(id) : _wishlist.add(id);
    notifyListeners();
    if (!ApiClient.instance.hasToken) return null;
    try {
      final r = await AccountRepository.instance.toggleWishlist(id);
      r.inWishlist ? _wishlist.add(id) : _wishlist.remove(id);
      notifyListeners();
      return r.message;
    } catch (_) {
      had ? _wishlist.add(id) : _wishlist.remove(id);
      notifyListeners();
      rethrow;
    }
  }

  /// The Wishlist screen read the server list: these are the saved courses.
  void wishlistLoaded(Iterable<CourseModel> courses, {bool firstPage = false}) {
    if (firstPage) _wishlist.clear();
    for (final c in courses) {
      _known[c.id] = c;
      _wishlist.add(c.id);
    }
    notifyListeners();
  }

  /// Logged out: forget the wishlist of that account.
  void clearWishlist() {
    _wishlist.clear();
    notifyListeners();
  }

  /// Remembers cards from any screen (home, details, related …); the server
  /// says which ones are already in a logged-in student's wishlist.
  void remember(Iterable<CourseModel> courses) {
    for (final c in courses) {
      _known[c.id] = c;
      if (c.inWishlist) _wishlist.add(c.id);
    }
  }

  static double priceOf(CourseModel c) => c.isFree
      ? 0
      : c.priceValue > 0
          ? c.priceValue
          : double.tryParse(c.price.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

  // ---------------- search ----------------

  final List<String> recentSearches = [];

  /// Live suggestions from the server (2+ letters).
  Future<List<CourseSuggestion>> suggestions(String text) async {
    try {
      return await _repo.suggestions(text);
    } on ApiException {
      return const [];
    }
  }

  // ---------------- filters ----------------

  String query = '';

  /// Picked categories: slug → name (the name is shown on chips).
  final Map<String, String> _categories = {};
  Set<String> get selectedCategories => _categories.keys.toSet();
  String? get singleCategoryName =>
      _categories.length == 1 ? _categories.values.first : null;
  PriceFilter price = PriceFilter.all;
  String? level; // beginner | intermediate | advanced
  String? language;
  double minRating = 0;
  SortOption sort = SortOption.newest;
  bool gridView = false;

  CourseFilters options = const CourseFilters();
  bool _optionsLoaded = false;

  /// Category options for chips: from the server, else the home categories.
  List<FilterOption> get categoryOptions => options.categories;

  Future<void> loadOptions() async {
    if (_optionsLoaded) return;
    try {
      options = await _repo.filters();
      _optionsLoaded = true;
      notifyListeners();
    } on ApiException {
      // chips stay empty; the list still works
    }
  }

  String _sortValue() => switch (sort) {
        SortOption.newest => 'newest',
        SortOption.popular => 'trending',
        SortOption.priceLow => 'low',
        SortOption.priceHigh => 'high',
      };

  CourseQuery get currentQuery => CourseQuery(
        search: query,
        categories: selectedCategories.toList(),
        price: switch (price) {
          PriceFilter.free => 'free',
          PriceFilter.paid => 'paid',
          PriceFilter.all => null,
        },
        level: level,
        language: language,
        rating: minRating > 0 ? minRating : null,
        sort: _sortValue(),
      );

  int get activeFilterCount =>
      _categories.length +
      (price != PriceFilter.all ? 1 : 0) +
      (level != null ? 1 : 0) +
      (language != null ? 1 : 0) +
      (minRating > 0 ? 1 : 0);

  void search(String text) {
    query = text.trim();
    if (query.isNotEmpty) {
      recentSearches.remove(query);
      recentSearches.insert(0, query);
      if (recentSearches.length > 8) recentSearches.removeLast();
    }
    reload();
  }

  /// [slug] null = all categories.
  void setCategory(String? slug, [String? name]) {
    _categories.clear();
    if (slug != null && slug.isNotEmpty) _categories[slug] = name ?? _nameOf(slug);
    reload();
  }

  void toggleCategory(String slug, [String? name]) {
    _categories.containsKey(slug)
        ? _categories.remove(slug)
        : _categories[slug] = name ?? _nameOf(slug);
    reload();
  }

  String _nameOf(String slug) => options.categories
      .firstWhere((o) => o.value == slug, orElse: () => FilterOption(slug, slug))
      .title;

  void setPrice(PriceFilter p) {
    price = p;
    reload();
  }

  void setLevel(String? l) {
    level = l;
    reload();
  }

  void setLanguage(String? l) {
    language = l;
    reload();
  }

  void setRating(double r) {
    minRating = r;
    reload();
  }

  void setSort(SortOption s) {
    sort = s;
    reload();
  }

  void toggleView() {
    gridView = !gridView;
    notifyListeners();
  }

  /// Clears every filter. [load] false: only the state (the caller loads).
  void resetFilters({bool load = true}) {
    _categories.clear();
    price = PriceFilter.all;
    level = null;
    language = null;
    minRating = 0;
    sort = SortOption.newest;
    query = '';
    if (load) {
      reload();
    } else {
      notifyListeners();
    }
  }

  // ---------------- the list (paged) ----------------

  final List<CourseModel> results = [];
  int total = 0;
  int _page = 0;
  int _lastPage = 1;
  LoadStatus status = LoadStatus.idle;
  bool loadingMore = false;
  Object? error;

  /// Each reload gets a number; an older answer that comes late is ignored.
  int _request = 0;

  bool get hasMore => _page < _lastPage;

  Future<void> reload() async {
    final id = ++_request;
    status = LoadStatus.loading;
    error = null;
    notifyListeners();
    try {
      final page = await _repo.courses(currentQuery);
      if (id != _request) return;
      results
        ..clear()
        ..addAll(page.items);
      remember(page.items);
      total = page.total;
      _page = page.page;
      _lastPage = page.lastPage;
      status = LoadStatus.done;
    } catch (e) {
      if (id != _request) return;
      error = e;
      status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (loadingMore || !hasMore || status != LoadStatus.done) return;
    final id = _request;
    loadingMore = true;
    notifyListeners();
    try {
      final page = await _repo.courses(currentQuery, page: _page + 1);
      if (id == _request) {
        results.addAll(page.items);
        remember(page.items);
        _page = page.page;
        _lastPage = page.lastPage;
        total = page.total;
      }
    } catch (_) {
      // the next scroll tries again
    }
    loadingMore = false;
    notifyListeners();
  }
}
