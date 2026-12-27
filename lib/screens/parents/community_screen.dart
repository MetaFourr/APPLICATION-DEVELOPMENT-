import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final _supabase = Supabase.instance.client;

  int _selectedTabIndex = 0; // 0: For you, 1: My circles, 2: Saved
  String _searchQuery = '';
  bool _isJoinedCircle = false;
  bool _isLoading = true;

  var _posts = <Map<String, dynamic>>[];
  Set<String> _savedPostIds = {};
  Set<String> _likedPostIds = {};
  final Set<String> _busy = {};
  String? _circleId;
  int _memberCount = 0;
  static const String _circleName = 'February 2027 circle';

  // Color palette: pink to match the dashboard
  static const Color bgCream = Color(0xFFFBFBFB);
  static const Color pink = Color(0xFFFF4081); // Colors.pinkAccent
  static const Color pinkLight = Color(0xFFFCE4EC);
  static const Color tabBg = Color(0xFFF8EDF0);
  static const Color textDark = Color(0xFF222523);
  static const Color textMuted = Color(0xFF6B706C);

  @override
  void initState() {
    super.initState();
    _fetchCommunityData();
  }

  String? get _userId => _supabase.auth.currentUser?.id;

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<String> _authorName() async {
    final profile = await _supabase
        .from('profiles')
        .select('full_name')
        .eq('id', _userId!)
        .maybeSingle();
    final name = (profile?['full_name'] as String?)?.trim() ?? '';
    return name.isEmpty ? 'Mommy' : name;
  }

  /// Runs one database action, ignoring double taps and showing any error.
  Future<void> _run(String key, Future<void> Function() action) async {
    if (_userId == null) {
      _showMessage('Please log in first.');
      return;
    }
    if (!_busy.add(key)) return;
    try {
      await action();
    } catch (e) {
      debugPrint('Community error: $e');
      _showMessage('Something went wrong: $e');
    } finally {
      _busy.remove(key);
    }
  }

  Future<void> _fetchCommunityData({bool showSpinner = true}) async {
    if (!mounted) return;
    if (showSpinner) setState(() => _isLoading = true);
    try {
      final posts = await _supabase
          .from('community_posts')
          .select()
          .order('created_at', ascending: false);
      final circle = await _supabase
          .from('circles')
          .select('id, member_count')
          .eq('name', 'Due in February 2027')
          .limit(1)
          .maybeSingle();

      var saved = <String>{};
      var liked = <String>{};
      var joined = false;
      final userId = _userId;
      if (userId != null) {
        final savedRows = await _supabase
            .from('saved_posts')
            .select('post_id')
            .eq('user_id', userId);
        saved = savedRows.map((e) => e['post_id'].toString()).toSet();
        final likedRows = await _supabase
            .from('post_likes')
            .select('post_id')
            .eq('user_id', userId);
        liked = likedRows.map((e) => e['post_id'].toString()).toSet();
        if (circle != null) {
          final member = await _supabase
              .from('circle_members')
              .select('circle_id')
              .eq('circle_id', circle['id'])
              .eq('user_id', userId)
              .maybeSingle();
          joined = member != null;
        }
      }

      if (!mounted) return;
      setState(() {
        _posts = posts;
        _savedPostIds = saved;
        _likedPostIds = liked;
        _circleId = circle?['id'] as String?;
        _memberCount = (circle?['member_count'] as int?) ?? 0;
        _isJoinedCircle = joined;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Supabase fetch error: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Could not load the community: $e');
    }
  }

  Future<void> _toggleLike(Map<String, dynamic> post) {
    final postId = post['id'].toString();
    return _run('like$postId', () async {
      if (_likedPostIds.contains(postId)) {
        await _supabase
            .from('post_likes')
            .delete()
            .match({'post_id': postId, 'user_id': _userId!});
      } else {
        await _supabase
            .from('post_likes')
            .insert({'post_id': postId, 'user_id': _userId});
      }
      await _fetchCommunityData(showSpinner: false);
    });
  }

  Future<void> _toggleSave(String postId) {
    return _run('save$postId', () async {
      if (_savedPostIds.contains(postId)) {
        await _supabase
            .from('saved_posts')
            .delete()
            .match({'post_id': postId, 'user_id': _userId!});
      } else {
        await _supabase
            .from('saved_posts')
            .insert({'post_id': postId, 'user_id': _userId});
      }
      await _fetchCommunityData(showSpinner: false);
    });
  }

  Future<void> _toggleJoin() {
    return _run('join', () async {
      if (_circleId == null) return;
      if (_isJoinedCircle) {
        await _supabase
            .from('circle_members')
            .delete()
            .match({'circle_id': _circleId!, 'user_id': _userId!});
      } else {
        await _supabase
            .from('circle_members')
            .insert({'circle_id': _circleId, 'user_id': _userId});
      }
      await _fetchCommunityData(showSpinner: false);
    });
  }

  Future<void> _reportPost(String postId) {
    return _run('report$postId', () async {
      try {
        await _supabase
            .from('post_reports')
            .insert({'post_id': postId, 'user_id': _userId});
        _showMessage('Post reported.');
      } on PostgrestException catch (e) {
        if (e.code != '23505') rethrow; // 23505: already reported
        _showMessage('You already reported this post.');
      }
    });
  }

  Future<void> _deletePost(String postId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run('delete$postId', () async {
      await _supabase.from('community_posts').delete().eq('id', postId);
      await _fetchCommunityData(showSpinner: false);
    });
  }

  Future<void> _showReplies(Map<String, dynamic> post) async {
    final postId = post['id'].toString();
    final controller = TextEditingController();
    Future<List<Map<String, dynamic>>> load() => _supabase
        .from('post_replies')
        .select()
        .eq('post_id', postId)
        .order('created_at', ascending: true);
    var replies = load();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          Future<void> send() async {
            final text = controller.text.trim();
            if (text.isEmpty) return;
            await _run('reply$postId', () async {
              await _supabase.from('post_replies').insert({
                'post_id': postId,
                'user_id': _userId,
                'author_name': await _authorName(),
                'content': text,
              });
              controller.clear();
              if (context.mounted) setSheetState(() {
              replies = load();
            });
            });
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
                20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 16),
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.55,
              child: Column(
                children: [
                  const Text('Replies',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  Expanded(
                    child: FutureBuilder<List<Map<String, dynamic>>>(
                      future: replies,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                              child: Text('Could not load: ${snapshot.error}'));
                        }
                        final rows = snapshot.data;
                        if (rows == null) {
                          return const Center(
                              child: CircularProgressIndicator(color: pink));
                        }
                        if (rows.isEmpty) {
                          return const Center(child: Text('No replies yet.'));
                        }
                        return ListView(
                          children: [
                            for (final reply in rows)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(reply['author_name'].toString()),
                                subtitle: Text(reply['content'].toString()),
                                trailing: reply['user_id'] == _userId
                                    ? IconButton(
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: () =>
                                            _run('r${reply['id']}', () async {
                                          await _supabase
                                              .from('post_replies')
                                              .delete()
                                              .eq('id', reply['id']);
                                          if (context.mounted) {
                                            setSheetState(() {
              replies = load();
            });
                                          }
                                        }),
                                      )
                                    : null,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  TextField(
                    controller: controller,
                    maxLength: 2000,
                    decoration: InputDecoration(
                      hintText: 'Write a reply...',
                      counterText: '',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.send, color: pink),
                        onPressed: send,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    await _fetchCommunityData(showSpinner: false);
  }

  Future<void> _showNotifications() {
    return _run('notifications', () async {
      final rows = await _supabase
          .from('post_replies')
          .select('author_name, content, community_posts!inner(title, user_id)')
          .eq('community_posts.user_id', _userId!)
          .neq('user_id', _userId!)
          .order('created_at', ascending: false)
          .limit(20);
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        builder: (context) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Replies to your posts',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (rows.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text('No notifications yet.'),
              ),
            for (final row in rows)
              ListTile(
                title: Text(
                    '${row['author_name']} replied to "${row['community_posts']['title']}"'),
                subtitle: Text(row['content'].toString()),
              ),
          ],
        ),
      );
    });
  }

  String _timeAgo(dynamic value) {
    final time = DateTime.tryParse(value?.toString() ?? '');
    if (time == null) return '';
    final age = DateTime.now().difference(time);
    if (age.inMinutes < 1) return 'now';
    if (age.inHours < 1) return '${age.inMinutes}m';
    if (age.inDays < 1) return '${age.inHours}h';
    return '${age.inDays}d';
  }

  void _showWritePostModal() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(modalContext).viewInsets.bottom + 20,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Start a discussion',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textDark,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                hintText: 'Question or topic title...',
                border: OutlineInputBorder(),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: pink, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: contentController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Share your thoughts with your village...',
                border: OutlineInputBorder(),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: pink, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: pink,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  final title = titleController.text.trim();
                  final content = contentController.text.trim();
                  if (title.isEmpty || content.isEmpty) return;

                  await _run('post', () async {
                    final name = await _authorName();
                    await _supabase.from('community_posts').insert({
                      'user_id': _userId,
                      'author_name': name,
                      'author_initials': name
                          .substring(0, name.length >= 2 ? 2 : 1)
                          .toUpperCase(),
                      'circle_name': _circleName,
                      'title': title,
                      'content': content,
                    });
                    if (modalContext.mounted) Navigator.pop(modalContext);
                    await _fetchCommunityData(showSpinner: false);
                  });
                },
                child: const Text(
                  'Post to Village',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredPosts {
    return _posts.where((post) {
      final matchesSearch = post['title']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          post['content']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;
      if (_selectedTabIndex == 1) {
        return _isJoinedCircle && post['circle_name'] == _circleName;
      }
      if (_selectedTabIndex == 2) {
        return _savedPostIds.contains(post['id'].toString());
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgCream,
      appBar: AppBar(
        backgroundColor: Colors.pinkAccent,
        title: const Text(
          'Community',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _fetchCommunityData(showSpinner: false),
          color: pink,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            children: [
              // 1. Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'COMMUNITY · DISCUSSIONS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.1,
                          color: textMuted,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Your village',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: textDark,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: textDark,
                      ),
                      onPressed: _showNotifications,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Search Bar
              TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Search discussions or circles',
                  hintStyle: const TextStyle(color: textMuted, fontSize: 14),
                  prefixIcon: const Icon(Icons.search, color: textMuted, size: 20),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade400),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: pink, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 3. Segmented Tab Control
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: tabBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    _buildTabItem('For you', 0),
                    _buildTabItem('My circles', 1),
                    _buildTabItem('Saved', 2),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4. Due-date Circle Banner
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: pinkLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.people_outline_rounded,
                      color: textMuted,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Due in February 2027',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$_memberCount parents · Your due-date circle',
                            style: const TextStyle(fontSize: 12, color: textMuted),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _toggleJoin,
                      child: Text(
                        _isJoinedCircle ? 'Joined ✓' : 'Join +',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: pink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 5. Write a Post CTA Button
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pink,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _showWritePostModal,
                  icon: const Icon(
                    Icons.edit_note_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  label: const Text(
                    'Write a post',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 6. Discussion Post Cards
              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(color: pink),
                  ),
                )
              else if (_filteredPosts.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No discussions found.',
                      style: TextStyle(color: textMuted),
                    ),
                  ),
                )
              else
                ..._filteredPosts.map((post) => _buildPostCard(post)),

              // 7. Community Disclaimer Footer
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                child: Text(
                  'Be kind. Protect your privacy. Use ••• to report a post. Peer support does not replace medical advice.',
                  style: TextStyle(fontSize: 11.5, color: textMuted, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem(String label, int index) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? textDark : textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPostCard(Map<String, dynamic> post) {
    final postId = post['id'].toString();
    final isLiked = _likedPostIds.contains(postId);
    final isSaved = _savedPostIds.contains(postId);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: tabBg,
                child: Text(
                  post['author_initials'] ?? 'U',
                  style: const TextStyle(
                    color: textDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post['author_name'] ?? 'Parent',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${post['circle_name']} · ${_timeAgo(post['created_at'])}',
                      style: const TextStyle(fontSize: 12, color: textMuted),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz, color: textMuted),
                onSelected: (choice) => choice == 'delete'
                    ? _deletePost(postId)
                    : _reportPost(postId),
                itemBuilder: (context) => [
                  if (post['user_id'] == _userId)
                    const PopupMenuItem(
                        value: 'delete', child: Text('Delete post'))
                  else
                    const PopupMenuItem(
                        value: 'report', child: Text('Report post')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            post['title'] ?? '',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            post['content'] ?? '',
            style: const TextStyle(fontSize: 13.5, color: textDark, height: 1.4),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              GestureDetector(
                onTap: () => _toggleLike(post),
                child: Row(
                  children: [
                    Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                      color: isLiked ? Colors.redAccent : textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${post['likes_count'] ?? 0}',
                      style: const TextStyle(fontSize: 12.5, color: textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: () => _showReplies(post),
                child: Row(
                children: [
                  const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 18,
                    color: textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${post['replies_count'] ?? 0} replies',
                    style: const TextStyle(fontSize: 12.5, color: textMuted),
                  ),
                ],
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _toggleSave(postId),
                child: Icon(
                  isSaved ? Icons.bookmark : Icons.bookmark_border,
                  size: 20,
                  color: isSaved ? pink : textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}