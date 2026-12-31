import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../controllers/catalog_controller.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../models/catalog_models.dart';
import '../../models/course_model.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/course_card.dart';

/// F04 – Search with live suggestions (from the server), recent searches and
/// popular categories.
class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final _ctrl = TextEditingController();
  final c = CatalogController.instance;
  Timer? _debounce;
  List<CourseSuggestion> _suggestions = const [];
  bool _asking = false;
  late final Future<Paged<CategoryModel>> _categories =
      CatalogRepository.instance.categories();

  void _submit(String text) {
    if (text.trim().isEmpty) return;
    c.resetFilters(load: false);
    c.search(text);
    Navigator.of(context).pushReplacementNamed(AppRoutes.courseList);
  }

  void _openCategory(CategoryModel cat) {
    c.resetFilters(load: false);
    Navigator.of(context).pushReplacementNamed(AppRoutes.courseList,
        arguments: CategoryArg(cat.slug, cat.name));
  }

  /// Asks the server 300 ms after the last key press.
  void _changed(String text) {
    setState(() {});
    _debounce?.cancel();
    if (text.trim().length < 2) {
      setState(() => _suggestions = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      setState(() => _asking = true);
      final list = await c.suggestions(text);
      if (!mounted || _ctrl.text != text) return;
      setState(() {
        _suggestions = list;
        _asking = false;
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: _changed,
            onSubmitted: _submit,
            decoration: InputDecoration(
              hintText: 'Search courses…',
              prefixIcon: const Icon(Icons.search_rounded),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              suffixIcon: _ctrl.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _ctrl.clear();
                        _changed('');
                      },
                    ),
            ),
          ),
        ),
      ),
      body: _ctrl.text.isNotEmpty
          ? ListView(
              children: [
                if (_asking)
                  const LinearProgressIndicator(minHeight: 2),
                for (final s in _suggestions)
                  ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        width: 54,
                        height: 36,
                        child: NetImage(s.thumbnail),
                      ),
                    ),
                    title: Text(s.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14)),
                    trailing: const Icon(Icons.north_west_rounded,
                        size: 18, color: AppColors.muted),
                    // a suggestion opens that course
                    onTap: () => context.go(
                        AppRoutes.courseDetails,
                        CourseModel(
                          id: s.id,
                          slug: s.slug,
                          title: s.title,
                          subtitle: '',
                          thumbnail: s.thumbnail,
                          category: '',
                          instructorId: 0,
                          instructor: '',
                          rating: 0,
                          reviewCount: 0,
                          lessons: 0,
                          hours: '',
                          price: '',
                        )),
                  ),
                ListTile(
                  leading: const Icon(Icons.search_rounded),
                  title: Text('Search for "${_ctrl.text}"'),
                  onTap: () => _submit(_ctrl.text),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (c.recentSearches.isNotEmpty) ...[
                  Row(
                    children: [
                      const Text('Recent searches',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      TextButton(
                        onPressed: () =>
                            setState(() => c.recentSearches.clear()),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: c.recentSearches
                        .map((s) => ActionChip(
                              avatar:
                                  const Icon(Icons.history_rounded, size: 16),
                              label: Text(s),
                              onPressed: () => _submit(s),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 24),
                ],
                const Text('Popular categories',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                FutureBuilder<Paged<CategoryModel>>(
                  future: _categories,
                  builder: (context, snap) {
                    if (!snap.hasData) {
                      return snap.hasError
                          ? const SizedBox.shrink()
                          : const LoadingView();
                    }
                    return Column(
                      children: [
                        for (final cat in snap.data!.items.take(6))
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CategoryLogo(cat, size: 32),
                            title: Text(cat.name),
                            subtitle: Text('${cat.courseCount} courses'),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _openCategory(cat),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
    );
  }
}

/// F05 – All categories with sub-categories (GET /v1/categories).
class CategoriesView extends StatelessWidget {
  const CategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All Categories')),
      body: ApiLoader<Paged<CategoryModel>>(
        load: () => CatalogRepository.instance.categories(),
        isEmpty: (p) => p.items.isEmpty,
        builder: (context, page) => ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: page.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final cat = page.items[i];
            void open() => context.go(
                AppRoutes.courseList, CategoryArg(cat.slug, cat.name));
            final leading = CategoryLogo(cat, size: 40);
            final subtitle = Text('${cat.courseCount} courses',
                style: const TextStyle(fontSize: 12, color: AppColors.muted));
            if (cat.children.isEmpty) {
              return AppCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: leading,
                  title: Text(cat.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: subtitle,
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: open,
                ),
              );
            }
            return AppCard(
              padding: EdgeInsets.zero,
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  leading: leading,
                  title: Text(cat.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: subtitle,
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ActionChip(
                            label: Text('All ${cat.name}'),
                            onPressed: open,
                          ),
                          for (final s in cat.children)
                            ActionChip(
                              label: Text('${s.name} (${s.courseCount})'),
                              onPressed: () => context.go(AppRoutes.courseList,
                                  CategoryArg(s.slug, s.name)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// F06 – Course list (GET /v1/courses) with grid / list toggle, filter sheet
/// and "load more" while scrolling.
class CourseListView extends StatefulWidget {
  final CategoryArg? category;
  final bool asTab;
  const CourseListView({super.key, this.category, this.asTab = false});

  @override
  State<CourseListView> createState() => _CourseListViewState();
}

class _CourseListViewState extends State<CourseListView> {
  final c = CatalogController.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      c.loadOptions();
      final cat = widget.category;
      if (cat != null) {
        c.resetFilters(load: false);
        c.setCategory(cat.slug, cat.name);
      } else if (c.status == LoadStatus.idle || c.status == LoadStatus.error) {
        // first open (a search has already started its own load)
        c.reload();
      }
    });
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.pixels > n.metrics.maxScrollExtent - 400) c.loadMore();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final list = c.results;
        final one = c.singleCategoryName;
        final title = one != null ? '$one Courses' : 'All Courses';
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: !widget.asTab,
            title: Text(title),
            actions: [
              IconButton(
                icon: const Icon(Icons.search_rounded),
                onPressed: () => context.go(AppRoutes.search),
              ),
              IconButton(
                icon: Icon(c.gridView
                    ? Icons.view_list_rounded
                    : Icons.grid_view_rounded),
                onPressed: c.toggleView,
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: c.reload,
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _filterBar(context)),
                  if (c.status == LoadStatus.loading ||
                      c.status == LoadStatus.idle)
                    const SliverFillRemaining(
                        hasScrollBody: false, child: LoadingView())
                  else if (c.status == LoadStatus.error)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: ErrorView.of(c.error!, onRetry: c.reload),
                    )
                  else if (list.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No courses found',
                        message: 'Try another search term or clear the filters.',
                        action: 'Clear filters',
                        onAction: c.resetFilters,
                      ),
                    )
                  else if (c.gridView)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 330,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => CourseCard(list[i], width: double.infinity),
                          childCount: list.length,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      sliver: SliverList.builder(
                        itemCount: list.length,
                        itemBuilder: (_, i) => CourseListTile(list[i]),
                      ),
                    ),
                  if (c.loadingMore)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 24),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _filterBar(BuildContext context) {
    final active = c.activeFilterCount;
    final cats = c.categoryOptions;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (c.query.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InputChip(
                label: Text('"${c.query}"'),
                onDeleted: () => c.search(''),
              ),
            ),
          Row(
            children: [
              Text(
                  c.status == LoadStatus.done
                      ? '${c.total} results'
                      : 'Searching…',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, color: AppColors.text)),
              const Spacer(),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14)),
                onPressed: () => _openFilters(context),
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Text(active > 0 ? 'Filters ($active)' : 'Filters'),
              ),
            ],
          ),
          if (cats.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: c.selectedCategories.isEmpty,
                      onSelected: (_) => c.setCategory(null),
                    ),
                  ),
                  for (final cat in cats.where((o) => o.count > 0))
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat.title),
                        selected: c.selectedCategories.contains(cat.value),
                        onSelected: (_) => c.toggleCategory(cat.value, cat.title),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openFilters(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => ListenableBuilder(
        listenable: c,
        builder: (context, _) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          maxChildSize: 0.95,
          builder: (context, scroll) => Column(
            children: [
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    const Text('Filter & Sort',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    if (c.categoryOptions.isNotEmpty) ...[
                      _label('Category'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final cat in c.categoryOptions)
                            FilterChip(
                              label: Text('${cat.title} (${cat.count})'),
                              selected: c.selectedCategories.contains(cat.value),
                              onSelected: (_) =>
                                  c.toggleCategory(cat.value, cat.title),
                            ),
                        ],
                      ),
                    ],
                    _label('Price'),
                    SegmentedButton<PriceFilter>(
                      segments: const [
                        ButtonSegment(value: PriceFilter.all, label: Text('All')),
                        ButtonSegment(value: PriceFilter.free, label: Text('Free')),
                        ButtonSegment(value: PriceFilter.paid, label: Text('Paid')),
                      ],
                      selected: {c.price},
                      onSelectionChanged: (s) => c.setPrice(s.first),
                    ),
                    _label('Level'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final l in c.options.levels)
                          ChoiceChip(
                            label: Text(l.count > 0 ? '${l.title} (${l.count})' : l.title),
                            selected: c.level == l.value,
                            onSelected: (v) => c.setLevel(v ? l.value : null),
                          ),
                      ],
                    ),
                    if (c.options.languages.isNotEmpty) ...[
                      _label('Language'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final l in c.options.languages)
                            ChoiceChip(
                              label: Text('${l.title} (${l.count})'),
                              selected: c.language == l.value,
                              onSelected: (v) =>
                                  c.setLanguage(v ? l.value : null),
                            ),
                        ],
                      ),
                    ],
                    if (FeatureFlags.reviews) _label('Rating'),
                    if (FeatureFlags.reviews) Wrap(
                      spacing: 8,
                      children: [
                        for (final r in [0.0, 4.0, 4.5])
                          ChoiceChip(
                            avatar: r == 0
                                ? null
                                : const Icon(Icons.star_rounded,
                                    color: AppColors.star, size: 18),
                            label: Text(r == 0 ? 'Any' : '${r.toString()} & up'),
                            selected: c.minRating == r,
                            onSelected: (_) => c.setRating(r),
                          ),
                      ],
                    ),
                    _label('Sort by'),
                    RadioGroup<SortOption>(
                      groupValue: c.sort,
                      onChanged: (v) => c.setSort(v!),
                      child: const Column(
                        children: [
                          RadioListTile(
                              contentPadding: EdgeInsets.zero,
                              value: SortOption.newest,
                              title: Text('Newest')),
                          RadioListTile(
                              contentPadding: EdgeInsets.zero,
                              value: SortOption.popular,
                              title: Text('Most popular')),
                          RadioListTile(
                              contentPadding: EdgeInsets.zero,
                              value: SortOption.priceLow,
                              title: Text('Price: low to high')),
                          RadioListTile(
                              contentPadding: EdgeInsets.zero,
                              value: SortOption.priceHigh,
                              title: Text('Price: high to low')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              BottomActionBar(
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: c.resetFilters,
                        child: const Text('Reset'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(c.status == LoadStatus.done
                            ? 'Show ${c.total} results'
                            : 'Show results'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
      );
}
