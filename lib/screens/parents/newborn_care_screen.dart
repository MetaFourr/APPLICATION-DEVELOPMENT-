import 'package:flutter/material.dart';
import '../../models/lesson_model.dart';
import 'tutorial_detail_screen.dart';

class NewbornCareScreen extends StatefulWidget {
  const NewbornCareScreen({super.key});

  @override
  State<NewbornCareScreen> createState() => _NewbornCareScreenState();
}

class _NewbornCareScreenState extends State<NewbornCareScreen> {
  int _selectedCategoryIndex = 0;
  final List<String> _categories = ['All', 'Feeding', 'Sleep', 'Hygiene'];
  String _searchQuery = '';
  bool _showSavedOnly = false;
  bool _videosOnly = false;
  final TextEditingController _searchController = TextEditingController();

  // Soft Pink / Rose Editorial Palette
  static const Color _bgColor = Color(0xFFFFF7F8);
  static const Color _cardColor = Color(0xFFFFFFFF);
  static const Color _borderColor = Color(0xFFF3D6DD);
  static const Color _primaryPink = Color(0xFFD95D78);
  static const Color _deepRose = Color(0xFF8C2D46);
  static const Color _softPink = Color(0xFFFDECEF);
  static const Color _textPrimary = Color(0xFF2A1B20);
  static const Color _textSecondary = Color(0xFF7D6269);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _hasVideo(Lesson lesson) {
    try {
      final dynamic l = lesson;
      final Map? map = l.youtubeVideoIdsByLang as Map?;
      if (map != null && map.isNotEmpty) return true;
      final String? singleId = l.youtubeVideoId as String?;
      return singleId != null && singleId.isNotEmpty;
    } catch (_) {
      return lesson.format.toLowerCase().contains('video');
    }
  }

  List<String> _availableLanguages(Lesson lesson) {
    try {
      final dynamic l = lesson;
      final Map? map = l.youtubeVideoIdsByLang as Map?;
      if (map != null && map.isNotEmpty) {
        return map.keys
            .map((k) => k.toString().toUpperCase())
            .toList(growable: false);
      }
    } catch (_) {}
    return const ['EN'];
  }

  bool _isCompleted(Lesson lesson) {
    try {
      final dynamic l = lesson;
      return l.isCompleted == true;
    } catch (_) {
      return false;
    }
  }

  List<Lesson> get _filteredLessons {
    return sampleLessons.where((lesson) {
      final matchesCategory = _selectedCategoryIndex == 0 ||
          lesson.category == _categories[_selectedCategoryIndex];
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          lesson.title.toLowerCase().contains(q) ||
          lesson.category.toLowerCase().contains(q);
      final matchesSaved = !_showSavedOnly || lesson.isSaved;
      final matchesVideo = !_videosOnly || _hasVideo(lesson);
      return matchesCategory && matchesSearch && matchesSaved && matchesVideo;
    }).toList();
  }

  int get _savedCount => sampleLessons.where((l) => l.isSaved).length;
  int get _completedCount => sampleLessons.where(_isCompleted).length;

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _primaryPink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Map<String, Color> _getCategoryColors(String category) {
    switch (category) {
      case 'Feeding':
        return {
          'bg': const Color(0xFFFDECEF),
          'accent': const Color(0xFFD95D78),
        };
      case 'Sleep':
        return {
          'bg': const Color(0xFFF3ECFF),
          'accent': const Color(0xFF7D58B8),
        };
      case 'Hygiene':
        return {
          'bg': const Color(0xFFFFEFE9),
          'accent': const Color(0xFFD46A4E),
        };
      default:
        return {
          'bg': _softPink,
          'accent': _primaryPink,
        };
    }
  }

  void _openLesson(Lesson lesson) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TutorialDetailScreen(lesson: lesson),
      ),
    ).then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final lessons = _filteredLessons;
    final spotlightLesson = lessons.isNotEmpty ? lessons.first : null;
    final restLessons =
        lessons.length > 1 ? lessons.sublist(1) : const <Lesson>[];
    final totalCount = sampleLessons.isEmpty ? 1 : sampleLessons.length;
    final progressValue = (_completedCount / totalCount).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                _buildHeader(),
                const SizedBox(height: 16),
                _buildProgressStrip(progressValue),
                const SizedBox(height: 14),
                _buildSearchBar(),
                const SizedBox(height: 14),
                _buildFilterRow(),
                const SizedBox(height: 18),
                if (lessons.isEmpty)
                  _buildEmptyState()
                else ...[
                  if (spotlightLesson != null && !_showSavedOnly) ...[
                    _buildSpotlightCard(spotlightLesson),
                    const SizedBox(height: 22),
                  ],
                  _buildSectionHeader(
                    title: _showSavedOnly
                        ? 'Your saved guides'
                        : (_selectedCategoryIndex == 0
                            ? 'More in the hub'
                            : '${_categories[_selectedCategoryIndex]} guides'),
                    count: _showSavedOnly ? lessons.length : restLessons.length,
                  ),
                  const SizedBox(height: 12),
                  if (_showSavedOnly)
                    ...lessons.map((l) => _buildEditorialTile(l))
                  else if (restLessons.isEmpty)
                    _buildSingleLessonNote()
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 700;
                        if (!isWide) {
                          return Column(
                            children: restLessons
                                .map((l) => _buildEditorialTile(l))
                                .toList(),
                          );
                        }
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: restLessons.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 118,
                          ),
                          itemBuilder: (_, i) =>
                              _buildEditorialTile(restLessons[i], compact: true),
                        );
                      },
                    ),
                ],
                const SizedBox(height: 22),
                const Center(
                  child: Text(
                    'Educational sample content. Follow the advice of your own\nmaternity or newborn care team.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 11.5,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'NEWBORN HUB · EDITORIAL',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
                color: _primaryPink,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Newborn care',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: _textPrimary,
                height: 1.1,
              ),
            ),
          ],
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                color: _showSavedOnly ? _primaryPink : _cardColor,
                border: Border.all(
                  color: _showSavedOnly ? _primaryPink : _borderColor,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: IconButton(
                tooltip: _showSavedOnly
                    ? 'Show all lessons'
                    : 'Show saved lessons',
                icon: Icon(
                  _showSavedOnly
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: _showSavedOnly ? Colors.white : _primaryPink,
                ),
                onPressed: () {
                  setState(() => _showSavedOnly = !_showSavedOnly);
                  _showSnack(_showSavedOnly
                      ? 'Showing saved lessons'
                      : 'Showing all lessons');
                },
              ),
            ),
            if (_savedCount > 0)
              Positioned(
                top: -5,
                right: -5,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: _deepRose,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    '$_savedCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressStrip(double progressValue) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: const BoxDecoration(
              color: _softPink,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.spa_rounded, color: _primaryPink, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$_completedCount/${sampleLessons.length} completed',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    Text(
                      '$_savedCount saved',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _primaryPink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progressValue,
                    minHeight: 6,
                    backgroundColor: _softPink,
                    valueColor: const AlwaysStoppedAnimation<Color>(_primaryPink),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: const TextStyle(color: _textPrimary, fontSize: 14),
        decoration: InputDecoration(
          icon: const Icon(Icons.search_rounded, color: _primaryPink),
          hintText: 'Search feeding, sleep, latch, bath...',
          hintStyle: const TextStyle(color: _textSecondary, fontSize: 13.5),
          border: InputBorder.none,
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded,
                      size: 18, color: _textSecondary),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildFilterRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ...List.generate(_categories.length, (index) {
            final isSelected = _selectedCategoryIndex == index;
            final category = _categories[index];
            final count = index == 0
                ? sampleLessons.length
                : sampleLessons.where((l) => l.category == category).length;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                showCheckmark: false,
                label: Text('$category ($count)'),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : _textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
                selected: isSelected,
                selectedColor: _primaryPink,
                backgroundColor: _cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                  side: BorderSide(
                    color: isSelected ? _primaryPink : _borderColor,
                  ),
                ),
                onSelected: (_) => setState(() => _selectedCategoryIndex = index),
              ),
            );
          }),
          FilterChip(
            label: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.play_circle_outline_rounded, size: 15),
                SizedBox(width: 4),
                Text('Video'),
              ],
            ),
            selected: _videosOnly,
            selectedColor: _deepRose,
            checkmarkColor: Colors.white,
            labelStyle: TextStyle(
              color: _videosOnly ? Colors.white : _deepRose,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
            backgroundColor: _softPink,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
              side: BorderSide(color: _videosOnly ? _deepRose : _borderColor),
            ),
            onSelected: (v) => setState(() => _videosOnly = v),
          ),
        ],
      ),
    );
  }

  Widget _buildSpotlightCard(Lesson lesson) {
    final hasVideo = _hasVideo(lesson);
    final langs = _availableLanguages(lesson);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFDE5EB), Color(0xFFFFF8F9)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _borderColor),
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _deepRose,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'PICKED FOR TODAY',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      lesson.category.toUpperCase(),
                      style: const TextStyle(
                        color: _primaryPink,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  lesson.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${lesson.format} · ${lesson.duration} · ${langs.join(' / ')}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: _textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => _openLesson(lesson),
                  style: FilledButton.styleFrom(
                    backgroundColor: _primaryPink,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    hasVideo
                        ? Icons.play_arrow_rounded
                        : Icons.auto_stories_rounded,
                  ),
                  label: Text(
                    hasVideo ? 'Watch lesson' : 'Open guide',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          InkWell(
            onTap: () => _openLesson(lesson),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 104,
              height: 128,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _borderColor),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(lesson.icon, size: 44, color: _primaryPink),
                  if (hasVideo)
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: _deepRose,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({required String title, required int count}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _textPrimary,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _softPink,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count ${count == 1 ? 'lesson' : 'lessons'}',
            style: const TextStyle(
              color: _primaryPink,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditorialTile(Lesson lesson, {bool compact = false}) {
    final palette = _getCategoryColors(lesson.category);
    final hasVideo = _hasVideo(lesson);
    final langs = _availableLanguages(lesson);

    return Container(
      margin: EdgeInsets.only(bottom: compact ? 0 : 12),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openLesson(lesson),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: palette['bg'],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(lesson.icon, color: palette['accent'], size: 26),
                    if (hasVideo)
                      Positioned(
                        bottom: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            size: 12,
                            color: palette['accent'],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${lesson.category.toUpperCase()} · ${lesson.duration}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: palette['accent'],
                          ),
                        ),
                        if (_isCompleted(lesson)) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.check_circle_rounded,
                              size: 14, color: _primaryPink),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      lesson.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (hasVideo)
                          _miniTag('Video', _softPink, _deepRose),
                        _miniTag(
                            langs.join(' · '), _bgColor, _textSecondary),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  lesson.isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: lesson.isSaved ? _primaryPink : _textSecondary,
                ),
                onPressed: () {
                  setState(() => lesson.isSaved = !lesson.isSaved);
                  _showSnack(lesson.isSaved
                      ? 'Saved "${lesson.title}"'
                      : 'Removed from saved');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniTag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }

  Widget _buildSingleLessonNote() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor),
      ),
      child: const Text(
        'Only 1 lesson matches this filter—it is featured above. Add more items to sampleLessons to fill out this section.',
        style: TextStyle(fontSize: 13, color: _textSecondary),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 38, color: _primaryPink),
          const SizedBox(height: 10),
          const Text(
            'No lessons match your filters',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try turning off Video only or clearing your search.',
            style: TextStyle(fontSize: 12.5, color: _textSecondary),
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: () {
              _searchController.clear();
              setState(() {
                _searchQuery = '';
                _selectedCategoryIndex = 0;
                _showSavedOnly = false;
                _videosOnly = false;
              });
            },
            child: const Text(
              'Reset filters',
              style: TextStyle(color: _primaryPink, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}