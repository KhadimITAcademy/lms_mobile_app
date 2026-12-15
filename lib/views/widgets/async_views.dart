import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../models/catalog_models.dart';
import 'common_widgets.dart';

/// State of data that comes from the API.
enum LoadStatus { idle, loading, done, error }

/// Spinner shown while data loads.
class LoadingView extends StatelessWidget {
  final String? message;
  const LoadingView({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(strokeWidth: 2.6),
            ),
            if (message != null) ...[
              const SizedBox(height: 14),
              Text(message!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.text, fontSize: 13)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error with a "Try again" button (no internet, server error ...).
class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final bool network;

  const ErrorView(
      {super.key, required this.message, this.onRetry, this.network = false});

  /// From any error thrown by a repository.
  factory ErrorView.of(Object error, {VoidCallback? onRetry}) {
    final api = error is ApiException ? error : null;
    return ErrorView(
      message: api?.message ?? 'Something went wrong. Please try again.',
      network: api?.isNetwork ?? false,
      onRetry: onRetry,
    );
  }

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: network ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      title: network ? 'You are offline' : 'Could not load',
      message: message,
      action: onRetry == null ? null : 'Try again',
      onAction: onRetry,
    );
  }
}

/// Loads data once with [load] and shows a spinner, an error with
/// "Try again", an empty message, or [builder] with the data.
/// Pull-to-refresh is on when the child scrolls.
///
///   ApiLoader(   // ApiLoader of List of Course
///     load: CourseRepository.instance.featured,
///     isEmpty: (list) => list.isEmpty,
///     builder: (context, list) => ListView(...),
///   )
class ApiLoader<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final bool refreshable;

  const ApiLoader({
    super.key,
    required this.load,
    required this.builder,
    this.isEmpty,
    this.empty,
    this.refreshable = true,
  });

  @override
  State<ApiLoader<T>> createState() => _ApiLoaderState<T>();
}

class _ApiLoaderState<T> extends State<ApiLoader<T>> {
  late Future<T> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.load();
  }

  Future<void> _reload() async {
    final f = widget.load();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {
      // shown by the FutureBuilder
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const LoadingView();
        }
        if (snap.hasError) {
          return ErrorView.of(snap.error!, onRetry: _reload);
        }
        final data = snap.data as T;
        if (widget.isEmpty?.call(data) ?? false) {
          return widget.empty ??
              const EmptyState(
                  icon: Icons.inbox_rounded,
                  title: 'Nothing here yet',
                  message: 'There is nothing to show right now.');
        }
        final child = widget.builder(context, data);
        return widget.refreshable
            ? RefreshIndicator(onRefresh: _reload, child: child)
            : child;
      },
    );
  }
}

/// A server list page by page ({data, meta}): first page with a spinner /
/// error / empty message, the next page when the user scrolls near the end,
/// pull-to-refresh. [header] scrolls above the items (search box, counters).
///
/// ```dart
/// PagedList<BlogModel>(
///   load: (page) => PublicRepository.instance.blogs(page: page),
///   itemBuilder: (context, b) => BlogCard(b),
/// )
/// ```
///
/// Give a new [key] to start again from page 1 (a new search).
class PagedList<T> extends StatefulWidget {
  final Future<Paged<T>> Function(int page) load;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget? header;
  final Widget? empty;
  final EdgeInsetsGeometry padding;
  final double spacing;

  const PagedList({
    super.key,
    required this.load,
    required this.itemBuilder,
    this.header,
    this.empty,
    this.padding = const EdgeInsets.all(16),
    this.spacing = 12,
  });

  @override
  State<PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<PagedList<T>> {
  final _items = <T>[];
  int _page = 0;
  bool _hasMore = true;
  bool _busy = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _next();
  }

  Future<void> _next() async {
    if (_busy || !_hasMore) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final p = await widget.load(_page + 1);
      if (!mounted) return;
      setState(() {
        _items.addAll(p.items);
        _page = p.page;
        _hasMore = p.hasMore;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _items.clear();
      _page = 0;
      _hasMore = true;
      _busy = false;
    });
    await _next();
  }

  @override
  Widget build(BuildContext context) {
    // first page not here yet
    if (_items.isEmpty) {
      final Widget body;
      if (_error != null) {
        body = ErrorView.of(_error!, onRetry: _next);
      } else if (_busy || _hasMore) {
        body = const LoadingView();
      } else {
        body = widget.empty ??
            const EmptyState(
                icon: Icons.inbox_rounded,
                title: 'Nothing here yet',
                message: 'There is nothing to show right now.');
      }
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: widget.padding,
          children: [?widget.header, body],
        ),
      );
    }

    final extra = widget.header == null ? 0 : 1;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.pixels > n.metrics.maxScrollExtent - 400) _next();
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: widget.padding,
          itemCount: _items.length + extra + 1,
          separatorBuilder: (_, i) =>
              i < extra ? const SizedBox.shrink() : SizedBox(height: widget.spacing),
          itemBuilder: (context, i) {
            if (i < extra) return widget.header!;
            final n = i - extra;
            if (n < _items.length) return widget.itemBuilder(context, _items[n]);
            // footer: spinner / "Try again" / nothing
            if (_error != null) {
              return Center(
                child: TextButton.icon(
                  onPressed: _next,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try again'),
                ),
              );
            }
            return _hasMore
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(
                        child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.4))),
                  )
                : const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
