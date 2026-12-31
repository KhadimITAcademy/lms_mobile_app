import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/html_text.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/public_repository.dart';
import '../../models/content_models.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/report_button.dart';

/// F13 – Blog list (GET /v1/blogs, 9 a page; categories from
/// /v1/blogs/categories; search). When the admin hides the blog the server
/// answers "The blog is not available." and that is shown.
class BlogListView extends StatefulWidget {
  const BlogListView({super.key});

  @override
  State<BlogListView> createState() => _BlogListViewState();
}

class _BlogListViewState extends State<BlogListView> {
  final _search = TextEditingController();
  String _query = '';
  String? _cat; // slug; null = all
  late final Future<List<BlogCategory>> _cats =
      PublicRepository.instance.blogCategories();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _run() {
    final q = _search.text.trim();
    if (q != _query) setState(() => _query = q);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Blog')),
      body: PagedList<BlogModel>(
        key: ValueKey('$_cat|$_query'),
        spacing: 0,
        load: (page) => PublicRepository.instance
            .blogs(page: page, search: _query, category: _cat),
        header: Column(
          children: [
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _run(),
              decoration: InputDecoration(
                hintText: 'Search posts',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded),
                  onPressed: _run,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<BlogCategory>>(
              future: _cats,
              builder: (context, snap) {
                final cats = (snap.data ?? const <BlogCategory>[])
                    .where((c) => c.count > 0)
                    .toList();
                if (cats.isEmpty) return const SizedBox.shrink();
                return SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final c in [null, ...cats])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c == null ? 'All' : '${c.title} (${c.count})'),
                            selected: _cat == c?.slug,
                            onSelected: (_) => setState(() => _cat = c?.slug),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
          ],
        ),
        empty: const EmptyState(
          icon: Icons.article_outlined,
          title: 'No posts found',
          message: 'Try another search or category.',
        ),
        itemBuilder: (context, b) => BlogCard(blog: b),
      ),
    );
  }
}

class BlogCard extends StatelessWidget {
  final BlogModel blog;
  const BlogCard({super.key, required this.blog});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.only(bottom: 14),
      onTap: () => context.go(AppRoutes.blogDetails, blog),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(14)),
            child: AspectRatio(
              aspectRatio: 2,
              child: NetImage(blog.thumbnail),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (blog.category.isNotEmpty) ...[
                  TagChip(blog.category),
                  const SizedBox(height: 8),
                ],
                Text(blog.title,
                    style: const TextStyle(
                        fontSize: 15.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(blog.excerpt,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(fontSize: 13, color: AppColors.text)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    UserAvatar(blog.author, size: 24, photo: blog.authorPhoto),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(blog.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12)),
                    ),
                    const Icon(Icons.calendar_today_rounded,
                        size: 13, color: AppColors.muted),
                    Text(' ${blog.date}',
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.muted)),
                    const SizedBox(width: 10),
                    const Icon(Icons.visibility_outlined,
                        size: 14, color: AppColors.muted),
                    Text(' ${blog.views}',
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.muted)),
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

/// F13 – Blog details (GET /v1/blogs/{slug}): content, likes, comments with
/// replies, related posts. Logged in (student / instructor): like / unlike
/// (POST /v1/blogs/{id}/like), comment + reply (POST /v1/blogs/{id}/comments),
/// edit / delete my own comment (PUT / DELETE /v1/blogs/comments/{id}).
/// Guests are sent to Log In.
class BlogDetailsView extends StatefulWidget {
  final BlogModel blog;
  const BlogDetailsView({super.key, required this.blog});

  @override
  State<BlogDetailsView> createState() => _BlogDetailsViewState();
}

class _BlogDetailsViewState extends State<BlogDetailsView> {
  // a new key reloads (after logging in, "liked" / "mine" come from the server)
  int _version = 0;
  bool _wasLoggedIn = AuthController.instance.isLoggedIn;

  @override
  Widget build(BuildContext context) {
    final blog = widget.blog;
    final key = blog.slug.isNotEmpty ? blog.slug : '${blog.id}';
    return ListenableBuilder(
      listenable: AuthController.instance,
      builder: (context, _) {
        final logged = AuthController.instance.isLoggedIn;
        if (logged != _wasLoggedIn) {
          _wasLoggedIn = logged;
          _version++;
        }
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            actions: [
              ReportButton(ReportItem(
                kind: 'blog post',
                name: blog.title,
                link: blog.url.isNotEmpty ? blog.url : '${AppConfig.baseUrl}/blogs',
              )),
              IconButton(
                icon: const Icon(Icons.share_rounded),
                onPressed: () => showSnack(context, blog.url.isNotEmpty ? blog.url : 'Share link copied'),
              ),
            ],
          ),
          body: ApiLoader<BlogDetails>(
            key: ValueKey('blog$_version'),
            load: () => PublicRepository.instance.blog(key),
            builder: (context, d) => BlogDetailsBody(d),
          ),
        );
      },
    );
  }
}

/// The post with its like button and comments (kept here after each change).
class BlogDetailsBody extends StatefulWidget {
  final BlogDetails details;
  const BlogDetailsBody(this.details, {super.key});

  @override
  State<BlogDetailsBody> createState() => _BlogDetailsBodyState();
}

class _BlogDetailsBodyState extends State<BlogDetailsBody> {
  late bool _liked = widget.details.liked;
  late int _likes = widget.details.blog.likes;
  late int _count = widget.details.blog.comments;
  late List<CommentModel> _comments = List.of(widget.details.comments);
  final _text = TextEditingController();
  final _focus = FocusNode();
  CommentModel? _replyTo;
  bool _liking = false;
  bool _sending = false;

  int get _blogId => widget.details.blog.id;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool _canAct() {
    if (!context.requireLogin()) return false;
    final auth = AuthController.instance;
    if (!auth.isStudent && !auth.isInstructor) {
      showSnack(context, 'Please use the website for this account.');
      return false;
    }
    return true;
  }

  Future<void> _like() async {
    if (_liking || !_canAct()) return;
    setState(() => _liking = true);
    try {
      final r = await AccountRepository.instance.likeBlog(_blogId);
      if (mounted) {
        setState(() {
          _liked = r.liked;
          _likes = r.likes;
        });
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  void _startReply(CommentModel c) {
    if (!_canAct()) return;
    setState(() => _replyTo = c);
    _focus.requestFocus();
  }

  Future<void> _send() async {
    if (_sending || !_canAct()) return;
    final text = _text.text.trim();
    if (text.isEmpty) {
      showSnack(context, 'Please write a comment.');
      return;
    }
    setState(() => _sending = true);
    final parent = _replyTo;
    try {
      final c = await AccountRepository.instance.comment(_blogId, text, parentId: parent?.id);
      if (!mounted) return;
      setState(() {
        if (parent == null) {
          _comments = [c, ..._comments];
        } else {
          _comments = [
            for (final x in _comments) x.id == parent.id ? x.copyWith(replies: [...x.replies, c]) : x,
          ];
        }
        _count++;
        _replyTo = null;
        _text.clear();
      });
      FocusScope.of(context).unfocus();
      showSnack(context, 'Your comment has been posted.');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.field('comment') ?? e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _edit(CommentModel c) async {
    final ctrl = TextEditingController(text: c.text);
    final text = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Edit comment'),
        content: TextField(controller: ctrl, maxLines: 4, maxLength: 2000, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, ctrl.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    ctrl.dispose();
    if (text == null || text.isEmpty || text == c.text || !mounted) return;
    try {
      final updated = await AccountRepository.instance.editComment(c.id, text);
      if (!mounted) return;
      setState(() => _comments = _replace(_comments, c.id, (x) => x.copyWith(text: updated.text)));
      showSnack(context, 'Your comment has been updated.');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.field('comment') ?? e.message);
    }
  }

  Future<void> _delete(CommentModel c) async {
    if (!await confirmDialog(
        context, 'Delete comment', c.replies.isEmpty ? 'Delete this comment?' : 'Delete this comment and its replies?')) {
      return;
    }
    try {
      final msg = await AccountRepository.instance.deleteComment(c.id);
      if (!mounted) return;
      setState(() {
        final top = _comments.where((x) => x.id == c.id).isNotEmpty;
        _count -= 1 + (top ? c.replies.length : 0);
        if (_count < 0) _count = 0;
        _comments = top
            ? _comments.where((x) => x.id != c.id).toList()
            : [for (final x in _comments) x.copyWith(replies: x.replies.where((r) => r.id != c.id).toList())];
        if (_replyTo?.id == c.id) _replyTo = null;
      });
      showSnack(context, msg);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  static List<CommentModel> _replace(List<CommentModel> list, int id, CommentModel Function(CommentModel) f) => [
        for (final x in list)
          x.id == id ? f(x) : x.copyWith(replies: [for (final r in x.replies) r.id == id ? f(r) : r]),
      ];

  @override
  Widget build(BuildContext context) {
    final d = widget.details;
    final b = d.blog;
    final content = htmlToText(d.content);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (b.category.isNotEmpty) TagChip(b.category),
        const SizedBox(height: 10),
        Text(b.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.3)),
        const SizedBox(height: 12),
        Row(
          children: [
            UserAvatar(b.author, size: 36, photo: b.authorPhoto),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.author, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                      [
                        b.date,
                        '${b.views} views',
                        if (b.readMinutes > 0) '${b.readMinutes} min read',
                      ].where((x) => x.isNotEmpty).join(' · '),
                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(aspectRatio: 2, child: NetImage(d.banner ?? b.thumbnail)),
        ),
        const SizedBox(height: 16),
        Text(content.isNotEmpty ? content : b.excerpt,
            style: const TextStyle(fontSize: 14.5, height: 1.7, color: AppColors.text)),
        for (final g in d.gallery) ...[
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(12), child: NetImage(g)),
        ],
        if (d.keywords.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: d.keywords.map((k) => TagChip('#$k', color: AppColors.purple)).toList(),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            OutlinedButton.icon(
              key: const ValueKey('likeBtn'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                foregroundColor: _liked ? AppColors.primary : null,
              ),
              onPressed: _like,
              icon: Icon(_liked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined),
              label: Text('$_likes'),
            ),
          ],
        ),
        if (FeatureFlags.reviews) ..._commentBlock(),
        if (d.related.isNotEmpty) ...[
          const SectionHeader('Related posts', padding: EdgeInsets.fromLTRB(0, 18, 0, 10)),
          for (final r in d.related) BlogCard(blog: r),
        ],
      ],
    );
  }

  List<Widget> _commentBlock() => [
        const Divider(height: 36),
        Text('Comments ($_count)', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        if (_replyTo != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text('Replying to ${_replyTo!.user}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.primary, fontWeight: FontWeight.w600)),
                ),
                TextButton(onPressed: () => setState(() => _replyTo = null), child: const Text('Cancel')),
              ],
            ),
          ),
        TextField(
          key: const ValueKey('commentBox'),
          controller: _text,
          focusNode: _focus,
          minLines: 1,
          maxLines: 4,
          maxLength: 2000,
          enabled: !_sending,
          onTap: () {
            if (!AuthController.instance.isLoggedIn) {
              _focus.unfocus();
              context.requireLogin();
            }
          },
          decoration: InputDecoration(
            hintText: _replyTo == null ? 'Write a comment…' : 'Write a reply…',
            counterText: '',
            suffixIcon: IconButton(
              key: const ValueKey('sendComment'),
              tooltip: 'Post',
              icon: _sending
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send_rounded, color: AppColors.primary),
              onPressed: _send,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_comments.isEmpty)
          const Text('No comments yet. Be the first to comment.', style: TextStyle(color: AppColors.muted)),
        for (final c in _comments) _comment(c, 0),
      ];

  Widget _comment(CommentModel c, int depth) => Padding(
        padding: EdgeInsets.only(left: depth * 40.0, bottom: 12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UserAvatar(c.user, size: 34, photo: c.photo),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(c.user, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            ),
                            Text(c.date, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(c.text, style: const TextStyle(fontSize: 13)),
                        Wrap(
                          spacing: 14,
                          children: [
                            if (depth == 0) _action('Reply', () => _startReply(c)),
                            if (c.mine) _action('Edit', () => _edit(c)),
                            if (c.mine) _action('Delete', () => _delete(c), color: AppColors.red),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final r in c.replies) _comment(r, depth + 1),
          ],
        ),
      );

  Widget _action(String label, VoidCallback onTap, {Color color = AppColors.primary}) => GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
        ),
      );
}
