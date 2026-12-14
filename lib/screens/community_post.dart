import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({Key? key}) : super(key: key);

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final _supabase = Supabase.instance.client;
  
  int _selectedTabIndex = 0; // 0: For you, 1: My circles, 2: Saved
  String _searchQuery = '';
  bool _isJoinedCircle = false;
  bool _isLoading = true;

  List<Map<String, dynamic>> _posts = [];
  Set<String> _savedPostIds = {};
  Set<String> _likedPostIds = {};

  // Color Palette matching your mockup
  static const Color bgCream = Color(0xFFF6F7F4);
  static const Color sageDark = Color(0xFF5D6B60);
  static const Color sageLight = Color(0xFFE8EDE8);
  static const Color sageNavActive = Color(0xFFE6ECE6);
  static const Color tabBg = Color(0xFFECECE8);
  static const Color textDark = Color(0xFF222523);
  static const Color textMuted = Color(0xFF6B706C);

  @override
  void initState() {
    super.initState();
    _fetchCommunityData();
  }

  Future<void> _fetchCommunityData() async {
    setState(() => _isLoading = true);
    try {
      final postsResponse = await _supabase
          .from('community_posts')
          .select()
          .order('created_at', ascending: false);

      final userId = _supabase.auth.currentUser?.id;
      if (userId != null) {
        final savedResponse = await _supabase
            .from('saved_posts')
            .select('post_id')
            .eq('user_id', userId);
        _savedPostIds =
            savedResponse.map<String>((e) => e['post_id'].toString()).toSet();
      }

      setState(() {
        _posts = List<Map<String, dynamic>>.from(postsResponse);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Supabase fetch error: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleLike(Map<String, dynamic> post) async {
    final postId = post['id'].toString();
    final isLiked = _likedPostIds.contains(postId);
    final newCount = (post['likes_count'] ?? 0) + (isLiked ? -1 : 1);

    setState(() {
      if (isLiked) {
        _likedPostIds.remove(postId);
      } else {
        _likedPostIds.add(postId);
      }
      post['likes_count'] = newCount;
    });

    await _supabase
        .from('community_posts')
        .update({'likes_count': newCount}).eq('id', postId);
  }

  Future<void> _toggleSave(String postId) async {
    final userId = _supabase.auth.currentUser?.id;
    final isSaved = _savedPostIds.contains(postId);

    setState(() {
      if (isSaved) {
        _savedPostIds.remove(postId);
      } else {
        _savedPostIds.add(postId);
      }
    });

    if (userId == null) return; // Works locally if user is testing without auth

    if (isSaved) {
      await _supabase
          .from('saved_posts')
          .delete()
          .match({'post_id': postId, 'user_id': userId});
    } else {
      await _supabase
          .from('saved_posts')
          .insert({'post_id': postId, 'user_id': userId});
    }
  }

  void _showWritePostModal() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();
    String selectedCircle = 'February 2027 circle';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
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
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textDark),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                hintText: 'Question or topic title...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: contentController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Share your thoughts with your village...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: sageDark,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  if (titleController.text.trim().isEmpty) return;
                  final user = _supabase.auth.currentUser;
                  final name = user?.userMetadata?['full_name'] ?? 'Mommy';
                  final initials = name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();

                  await _supabase.from('community_posts').insert({
                    'user_id': user?.id,
                    'author_name': name,
                    'author_initials': initials,
                    'circle_name': selectedCircle,
                    'title': titleController.text.trim(),
                    'content': contentController.text.trim(),
                  });

                  if (mounted) Navigator.pop(context);
                  _fetchCommunityData();
                },
                child: const Text('Post to Village', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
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
        return _isJoinedCircle && post['circle_name'] == 'February 2027 circle';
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
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _fetchCommunityData,
                color: sageDark,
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
                              'COMMUNITY · SAMPLE DISCUSSIONS',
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
                            icon: const Icon(Icons.notifications_none_rounded, color: textDark),
                            onPressed: () {},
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
                          borderSide: const BorderSide(color: sageDark, width: 1.5),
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
                        color: sageLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.people_outline_rounded, color: textMuted, size: 24),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Due in February 2027',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: textDark,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  '128 parents · Your due-date circle',
                                  style: TextStyle(fontSize: 12, color: textMuted),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _isJoinedCircle = !_isJoinedCircle),
                            child: Text(
                              _isJoinedCircle ? 'Joined ✓' : 'Join +',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: sageDark,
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
                          backgroundColor: sageDark,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _showWritePostModal,
                        icon: const Icon(Icons.edit_note_rounded, color: Colors.white, size: 20),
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
                      const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: sageDark)))
                    else if (_filteredPosts.isEmpty)
                      const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No discussions found.', style: TextStyle(color: textMuted))))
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

            // 8. Bottom Navigation Bar matching your mockup
            _buildBottomNavBar(),
          ],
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
                ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 1))]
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
                  style: const TextStyle(color: textDark, fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post['author_name'] ?? 'Parent',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: textDark),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${post['circle_name']} · 2h',
                      style: const TextStyle(fontSize: 12, color: textMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_horiz, color: textMuted),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Post reported to moderators.')),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            post['title'] ?? '',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textDark),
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
                    Text('${post['likes_count'] ?? 0}', style: const TextStyle(fontSize: 12.5, color: textMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Row(
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: textMuted),
                  const SizedBox(width: 6),
                  Text('${post['replies_count'] ?? 0} replies', style: const TextStyle(fontSize: 12.5, color: textMuted)),
                ],
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _toggleSave(postId),
                child: Icon(
                  isSaved ? Icons.bookmark : Icons.bookmark_border,
                  size: 20,
                  color: isSaved ? sageDark : textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.home_outlined, 'Home', false, () => Navigator.pop(context)),
          _navItem(Icons.menu_book_outlined, 'Learn', false, () {}),
          _navItem(Icons.volunteer_activism_outlined, 'Care', false, () {}),
          _navItem(Icons.forum_outlined, 'Community', true, () {}),
          _navItem(Icons.person_outline, 'Account', false, () {}),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? sageNavActive : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: isActive ? sageDark : textMuted),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive ? sageDark : textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}