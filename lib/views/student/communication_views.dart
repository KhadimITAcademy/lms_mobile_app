import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/open_link.dart';
import '../../data/repositories/account_repository.dart';
import '../../models/account_models.dart';
import '../../models/content_models.dart';
import '../../models/user_model.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../public/info_views.dart';
import '../widgets/report_button.dart';
import '../widgets/upload_picker.dart';

/// Opens the chat with an instructor (makes it on the server the first time).
Future<void> messageInstructor(BuildContext context, int userId, String name, {String? photo}) async {
  if (!FeatureFlags.chat) return;
  if (!context.requireLogin()) return;
  if (!AuthController.instance.isStudent) {
    showSnack(context, 'Only students can message instructors from here.');
    return;
  }
  await context.go(AppRoutes.chat, ChatTarget(userId: userId, name: name, photo: photo));
}

/// S08 – Teachers (GET /v1/student/teachers): the instructors of my courses,
/// filters category / specialization / name like the website's Teachers tab.
class TeachersView extends StatefulWidget {
  const TeachersView({super.key});

  @override
  State<TeachersView> createState() => _TeachersViewState();
}

class _TeachersViewState extends State<TeachersView> {
  final _search = TextEditingController();
  int? _category;
  String? _skill;
  int _version = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _version++);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Teachers')),
      body: ApiLoader<TeachersData>(
        key: ValueKey('teachers$_version'),
        load: () => AccountRepository.instance
            .teachers(category: _category, skill: _skill, search: _search.text),
        builder: (context, d) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _reload(),
              decoration: InputDecoration(
                hintText: 'Search instructors...',
                prefixIcon: const Icon(Icons.search_rounded),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded),
                  onPressed: _reload,
                ),
              ),
            ),
            if (d.categories.length > 1) ...[
              const SizedBox(height: 10),
              _chips<int?>([null, ...d.categories.map((c) => c.id)], _category,
                  (v) => v == null ? 'All Categories' : d.categories.firstWhere((c) => c.id == v).title, (v) {
                _category = v;
                _reload();
              }),
            ],
            if (d.specializations.isNotEmpty) ...[
              const SizedBox(height: 8),
              _chips<String?>([null, ...d.specializations], _skill, (v) => v ?? 'All Specializations', (v) {
                _skill = v;
                _reload();
              }),
            ],
            const SectionHeader('My course teachers', padding: EdgeInsets.fromLTRB(0, 16, 0, 8)),
            if (d.teachers.isEmpty)
              EmptyState(
                icon: Icons.person_search_rounded,
                title: _category != null || _skill != null || _search.text.isNotEmpty
                    ? 'No instructors match your filters'
                    : 'No instructors yet',
                message: 'The instructors of the courses you enroll in will appear here.',
              ),
            for (final t in d.teachers) _card(t),
          ],
        ),
      ),
    );
  }

  Widget _chips<T>(List<T> values, T selected, String Function(T) label, ValueChanged<T> onTap) => SizedBox(
        height: 38,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final v in values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label(v)),
                  selected: v == selected,
                  onSelected: (_) => onTap(v),
                ),
              ),
          ],
        ),
      );

  Widget _card(TeacherItem t) => AppCard(
        margin: const EdgeInsets.only(bottom: 12),
        child: Column(
          children: [
            Row(
              children: [
                UserAvatar(t.name, size: 52, photo: t.photo),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(t.title, style: const TextStyle(fontSize: 12, color: AppColors.text)),
                      Text(
                        '${t.students} students · ${t.courses} course${t.courses == 1 ? '' : 's'}',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (t.skills.length > 1) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final s in t.skills.take(6)) TagChip(s, color: AppColors.purple)],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                    onPressed: () => context.go(
                      AppRoutes.instructorProfile,
                      InstructorModel(
                        id: t.id,
                        name: t.name,
                        title: t.title,
                        skills: t.skills,
                        rating: 0,
                        courses: t.courses,
                        students: t.students,
                        reviews: 0,
                        bio: '',
                        photo: t.photo,
                      ),
                    ),
                    child: const Text('View Profile', style: TextStyle(fontSize: 13)),
                  ),
                ),
                if (FeatureFlags.chat) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(minimumSize: const Size(0, 38)),
                      onPressed: () => messageInstructor(context, t.id, t.name, photo: t.photo),
                      child: const Text('Message', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      );
}

/// S09 – My chats (GET /v1/student/messages). A student starts a new chat with
/// an instructor of their courses (the + button).
class MessagesView extends StatefulWidget {
  const MessagesView({super.key});

  @override
  State<MessagesView> createState() => _MessagesViewState();
}

class _MessagesViewState extends State<MessagesView> {
  int _version = 0;

  Future<void> _open(ChatTarget t) async {
    await context.go(AppRoutes.chat, t);
    if (mounted) setState(() => _version++);
  }

  Future<void> _newChat() async {
    final picked = await showModalBottomSheet<ChatContact>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SizedBox(
        height: MediaQuery.of(c).size.height * 0.6,
        child: ApiLoader<List<ChatContact>>(
          load: AccountRepository.instance.contacts,
          refreshable: false,
          isEmpty: (l) => l.isEmpty,
          empty: const EmptyState(
            icon: Icons.person_search_rounded,
            title: 'No instructors yet',
            message: 'You can message the instructors of your courses.',
          ),
          builder: (c, list) => ListView(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text('New message', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              for (final p in list)
                ListTile(
                  leading: UserAvatar(p.name, size: 42, photo: p.photo),
                  title: Text(p.name),
                  subtitle: Text(p.title),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.pop(c, p),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      await _open(ChatTarget(threadId: picked.threadId, userId: picked.id, name: picked.name, photo: picked.photo));
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = AuthController.instance.isStudent;
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      floatingActionButton: student
          ? FloatingActionButton(
              tooltip: 'New message',
              onPressed: _newChat,
              child: const Icon(Icons.edit_rounded),
            )
          : null,
      body: ApiLoader<List<ChatThread>>(
        key: ValueKey('threads$_version'),
        load: AccountRepository.instance.threads,
        isEmpty: (l) => l.isEmpty,
        empty: EmptyState(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'No messages yet',
          message: student
              ? 'Start a chat with an instructor of your courses.'
              : 'Your chats will appear here.',
          action: student ? 'New message' : null,
          onAction: student ? _newChat : null,
        ),
        builder: (context, list) => ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1, indent: 76),
          itemBuilder: (context, i) {
            final c = list[i];
            return ListTile(
              tileColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              onTap: () => _open(ChatTarget.thread(c)),
              leading: UserAvatar(c.name, size: 48, photo: c.photo),
              title: Text(
                c.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: c.unread > 0 ? FontWeight.w700 : FontWeight.w500),
              ),
              subtitle: Text(
                '${c.lastMine ? 'You: ' : ''}${c.lastMessage.isEmpty ? 'No messages yet' : c.lastMessage}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(timeAgo(c.lastAt), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                  const SizedBox(height: 4),
                  if (c.unread > 0)
                    CircleAvatar(
                      radius: 10,
                      backgroundColor: AppColors.primary,
                      child: Text('${c.unread}', style: const TextStyle(fontSize: 11, color: Colors.white)),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// S09 – One chat (GET / POST /v1/student/messages/{id}): text, pictures and
/// videos (like the website's chat), older messages on "Load earlier".
class ChatView extends StatefulWidget {
  final ChatTarget target;
  const ChatView({super.key, required this.target});

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  static const fileTypes = ['jpg', 'jpeg', 'png', 'webp', 'gif', 'mp4', 'mov', 'webm', '3gp'];

  final _ctrl = TextEditingController();
  final _repo = AccountRepository.instance;
  final List<ChatMsg> _msgs = []; // newest first
  final List<UploadFile> _files = [];
  ChatThread? _thread;
  int _page = 0;
  bool _hasMore = false;
  bool _loading = true;
  bool _sending = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var id = widget.target.threadId;
      if (id == null) {
        final userId = widget.target.userId;
        if (userId == null) throw const ApiException('Open this chat from Messages.');
        _thread = await _repo.startThread(userId,
            asInstructor: AuthController.instance.user?.role == UserRole.instructor);
        id = _thread!.id;
      }
      final p = await _repo.thread(id);
      if (!mounted) return;
      setState(() {
        _thread = p.thread ?? _thread;
        _msgs
          ..clear()
          ..addAll(p.messages);
        _page = p.page;
        _hasMore = p.hasMore;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _older() async {
    final t = _thread;
    if (t == null || !_hasMore) return;
    try {
      final p = await _repo.thread(t.id, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _msgs.addAll(p.messages.where((m) => !_msgs.any((x) => x.id == m.id)));
        _page = p.page;
        _hasMore = p.hasMore;
      });
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  Future<void> _attach() async {
    if (_files.length >= 5) {
      showSnack(context, 'Up to 5 files at a time.');
      return;
    }
    final f = await UploadPicker.pick(context, types: fileTypes, maxKb: 20480);
    if (f != null && mounted) setState(() => _files.add(f));
  }

  Future<void> _send() async {
    final t = _thread;
    final text = _ctrl.text.trim();
    if (t == null || _sending || (text.isEmpty && _files.isEmpty)) return;
    setState(() => _sending = true);
    try {
      final m = await _repo.send(t.id, text, files: List.of(_files));
      if (!mounted) return;
      setState(() {
        _msgs.insert(0, m);
        _files.clear();
      });
      _ctrl.clear();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _thread?.name ?? widget.target.name;
    final photo = _thread?.photo ?? widget.target.photo;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            UserAvatar(name.isEmpty ? '?' : name, size: 38, photo: photo),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15)),
                  if ((_thread?.roleLabel ?? '').isNotEmpty)
                    Text(_thread!.roleLabel, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded), onPressed: _loading ? null : _start),
        ],
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView.of(_error!, onRetry: _start)
              : Column(
                  children: [
                    Expanded(
                      child: _msgs.isEmpty
                          ? const EmptyState(
                              icon: Icons.waving_hand_rounded,
                              title: 'Say hello',
                              message: 'Write your first message below.',
                            )
                          : ListView.builder(
                              reverse: true,
                              padding: const EdgeInsets.all(16),
                              itemCount: _msgs.length + (_hasMore ? 1 : 0),
                              itemBuilder: (context, i) {
                                if (i == _msgs.length) {
                                  return Center(
                                    child: TextButton(onPressed: _older, child: const Text('Load earlier messages')),
                                  );
                                }
                                return _bubble(_msgs[i]);
                              },
                            ),
                    ),
                    if (_files.isNotEmpty)
                      Container(
                        width: double.infinity,
                        color: Colors.white,
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final f in _files)
                              InputChip(
                                avatar: Icon(
                                  ['mp4', 'mov', 'webm', '3gp'].contains(f.extension)
                                      ? Icons.videocam_rounded
                                      : Icons.image_rounded,
                                  size: 18,
                                ),
                                label: Text(UploadPicker.label(f), overflow: TextOverflow.ellipsis),
                                onDeleted: () => setState(() => _files.remove(f)),
                              ),
                          ],
                        ),
                      ),
                    ChatInput(controller: _ctrl, attach: true, onAttach: _attach, onSend: _send, busy: _sending),
                  ],
                ),
    );
  }

  Widget _bubble(ChatMsg m) {
    final when = m.date == null ? '' : '${_day(m.date!)} ${clockTime(m.date)}';
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: m.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          for (final f in m.files)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: f.isVideo
                  ? OutlinedButton.icon(
                      onPressed: () => openLink(context, f.url),
                      icon: const Icon(Icons.play_circle_rounded),
                      label: const Text('Video'),
                    )
                  : GestureDetector(
                      onTap: () => openLink(context, f.url),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: NetImage(f.url, width: 180, height: 140),
                      ),
                    ),
            ),
          if (m.text.isNotEmpty) ChatBubble(message: ChatMessage(m.text, m.mine, when)),
          if (m.text.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(when, style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
            ),
        ],
      ),
    );
  }
}

/// "Today" / "08 Dec" for chat times.
String _day(DateTime t) {
  final now = DateTime.now();
  if (t.year == now.year && t.month == now.month && t.day == now.day) return 'Today';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${t.day.toString().padLeft(2, '0')} ${m[t.month - 1]}';
}

/// S14 / I14 – Support tickets (GET /v1/student/tickets): counters, my
/// tickets, swipe to delete, New Ticket.
class SupportView extends StatefulWidget {
  const SupportView({super.key});

  @override
  State<SupportView> createState() => _SupportViewState();
}

class _SupportViewState extends State<SupportView> {
  int _version = 0;
  List<TicketCategory> _categories = const [];

  void _reload() => setState(() => _version++);

  Future<void> _newTicket() async {
    final t = await context.go<TicketItem>(AppRoutes.newTicket, _categories);
    if (!mounted) return;
    _reload();
    if (t != null) await context.go(AppRoutes.ticketChat, t.id);
  }

  Future<bool> _delete(TicketItem t) async {
    final ok = await confirmDialog(context, 'Delete ticket?', 'Ticket ${t.number} will be deleted.');
    if (!ok || !mounted) return false;
    try {
      await AccountRepository.instance.deleteTicket(t.id);
      return true;
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Support Tickets')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newTicket,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Ticket'),
      ),
      body: ApiLoader<TicketsData>(
        key: ValueKey('tickets$_version'),
        load: () async {
          final d = await AccountRepository.instance.tickets();
          _categories = d.categories;
          return d;
        },
        builder: (context, d) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.mark_email_unread_rounded,
                    value: '${d.count('open')}',
                    label: 'Open',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.pending_rounded,
                    value: '${d.count('pending')}',
                    label: 'Pending',
                    color: AppColors.orange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.task_alt_rounded,
                    value: '${d.count('closed') + d.count('resolved')}',
                    label: 'Closed',
                    color: AppColors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (d.tickets.isEmpty)
              EmptyState(
                icon: Icons.support_agent_rounded,
                title: 'No tickets yet',
                message: 'Need help? Open a ticket and our team will reply.',
                action: 'New Ticket',
                onAction: _newTicket,
              ),
            for (final t in d.tickets)
              Dismissible(
                key: ValueKey('ticket${t.id}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.delete_rounded, color: Colors.white),
                ),
                confirmDismiss: (_) => _delete(t),
                onDismissed: (_) => _reload(),
                child: AppCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  onTap: () async {
                    await context.go(AppRoutes.ticketChat, t.id);
                    if (mounted) _reload();
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '#${t.number}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                                ),
                                if (t.category.isNotEmpty) TagChip(t.category, color: AppColors.purple),
                                if (t.unread > 0) TagChip('${t.unread} new reply', color: AppColors.green),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(_cap(t.status)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(t.subject, style: const TextStyle(fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      Text(
                        'Last reply ${timeAgo(t.lastReplyAt)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// S14 – New ticket (POST /v1/student/tickets): category, subject, message.
/// Pops with the new ticket.
class NewTicketView extends StatefulWidget {
  final List<TicketCategory>? categories;

  /// "Report" on a course, blog or instructor page: subject and message are filled in.
  final ReportItem? report;
  const NewTicketView({super.key, this.categories, this.report});

  @override
  State<NewTicketView> createState() => _NewTicketViewState();
}

class _NewTicketViewState extends State<NewTicketView> {
  late final _subject = TextEditingController(text: widget.report?.subject);
  late final _message = TextEditingController(text: widget.report?.message);
  late Future<List<TicketCategory>> _cats;
  int? _category;
  bool _busy = false;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    final given = widget.categories;
    _cats = given != null && given.isNotEmpty
        ? Future.value(given)
        : AccountRepository.instance.tickets().then((d) => d.categories);
  }

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final errors = <String, String>{
      if (_category == null) 'category_id': 'Please choose a category.',
      if (_subject.text.trim().isEmpty) 'subject': 'Please write a subject.',
      if (_message.text.trim().isEmpty) 'message': 'Please describe your issue.',
    };
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    setState(() => _busy = true);
    try {
      final t = await AccountRepository.instance
          .createTicket(categoryId: _category!, subject: _subject.text, message: _message.text);
      if (!mounted) return;
      showSnack(context,
          widget.report == null ? 'Ticket created. We will reply soon.' : 'Thank you. Our team will check your report.');
      Navigator.pop(context, t);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = {
            for (final f in ['category_id', 'subject', 'message'])
              if (e.field(f) != null) f: e.field(f)!,
          });
      showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.report == null ? 'New Ticket' : 'Report')),
      body: FutureBuilder<List<TicketCategory>>(
        future: _cats,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const LoadingView();
          if (snap.hasError) {
            return ErrorView.of(snap.error!, onRetry: () {
              setState(() {
                _cats = AccountRepository.instance.tickets().then((d) => d.categories);
              });
            });
          }
          final cats = snap.data ?? const <TicketCategory>[];
          if (cats.isEmpty) {
            // no ticket can be sent without a category
            return EmptyState(
              icon: Icons.mail_outline_rounded,
              title: 'Please use the contact form',
              message: 'Send us a message and our team will check it.',
              action: 'Contact form',
              onAction: () => Navigator.of(context)
                  .pushReplacementNamed(AppRoutes.contact, arguments: widget.report),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Category', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                initialValue: _category,
                isExpanded: true,
                hint: const Text('Select a category'),
                decoration: InputDecoration(errorText: _errors['category_id']),
                items: [
                  for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _category = v),
              ),
              const SizedBox(height: 14),
              LabeledField('Subject',
                  hint: 'Short summary of the issue', controller: _subject, errorText: _errors['subject']),
              LabeledField('Message',
                  hint: 'Describe your issue in detail',
                  maxLines: 8,
                  controller: _message,
                  errorText: _errors['message']),
            ],
          );
        },
      ),
      bottomNavigationBar: BottomActionBar(
        child: ElevatedButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
              : Text(widget.report == null ? 'Submit Ticket' : 'Send Report'),
        ),
      ),
    );
  }
}

/// S14 – Ticket chat (GET /v1/student/tickets/{id}, reply). A closed ticket
/// cannot be answered (the website hides the reply box too).
class TicketChatView extends StatefulWidget {
  final int ticketId;
  const TicketChatView({super.key, required this.ticketId});

  @override
  State<TicketChatView> createState() => _TicketChatViewState();
}

class _TicketChatViewState extends State<TicketChatView> {
  final _ctrl = TextEditingController();
  late Future<TicketDetail> _future = AccountRepository.instance.ticket(widget.ticketId);
  bool _sending = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final d = await AccountRepository.instance.replyTicket(widget.ticketId, text);
      if (!mounted) return;
      _ctrl.clear();
      setState(() {
        _future = Future.value(d);
      });
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TicketDetail>(
      future: _future,
      builder: (context, snap) {
        final d = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d == null ? 'Ticket' : '#${d.ticket.number}', style: const TextStyle(fontSize: 15)),
                if (d != null)
                  Text(d.ticket.subject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
            actions: [
              if (d != null)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(child: StatusBadge(_cap(d.ticket.status))),
                ),
            ],
          ),
          body: snap.connectionState != ConnectionState.done && d == null
              ? const LoadingView()
              : snap.hasError
                  ? ErrorView.of(snap.error!,
                      onRetry: () => setState(() {
                        _future = AccountRepository.instance.ticket(widget.ticketId);
                      }))
                  : Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              for (final m in d!.messages) ...[
                                if (!m.mine)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 2, left: 4),
                                    child: Text(m.name,
                                        style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                                  ),
                                ChatBubble(
                                  message: ChatMessage(m.text, m.mine,
                                      m.date == null ? '' : '${_day(m.date!)} ${clockTime(m.date)}'),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!d.ticket.canReply)
                          Container(
                            width: double.infinity,
                            color: AppColors.lightBlue,
                            padding: EdgeInsets.fromLTRB(12, 12, 12, 12 + MediaQuery.of(context).padding.bottom),
                            child: const Text(
                              'This ticket is closed. Open a new ticket if you need more help.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12.5, color: AppColors.primary),
                            ),
                          )
                        else
                          ChatInput(controller: _ctrl, onSend: _send, busy: _sending),
                      ],
                    ),
        );
      },
    );
  }
}

/// "open" → "Open".
String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
