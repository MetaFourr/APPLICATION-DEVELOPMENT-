import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';
import '../widget/add_baby_sheet.dart';
import '../login_page.dart';
import '../theme/app_color.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  String _userName = 'Loading...';
  String _userEmail = '';
  String? _avatarUrl;
  String _status = 'pregnant'; // 'trying', 'pregnant', 'postpartum'
  String _dueDate = '21 Feb 2027';
  String _selectedLanguage = 'English';
  bool _notificationsEnabled = true;
  bool _isLoadingProfile = true;
  bool _isUploadingAvatar = false;
  List<dynamic> _babies = [];

  static const List<String> _allowedImageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
  ];

  @override
  void initState() {
    super.initState();
    _loadUserAndBabies();
  }

  Future<void> _loadUserAndBabies() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      if (!mounted) return;
      setState(() {
        _userName = 'Guest';
        _userEmail = 'Not signed in';
        _babies = [];
        _isLoadingProfile = false;
      });
      return;
    }

    setState(() {
      _userEmail = user.email ?? '';
      _isLoadingProfile = true;
    });

    try {
      final profile = await supabase
          .from('profiles')
          .select('full_name, status, avatar_url')
          .eq('id', user.id)
          .maybeSingle();

      final babyRows = await supabase
          .from('babies')
          .select('id, name, date_of_birth, gender, birth_weight_kg')
          .eq('user_id', user.id)
          .order('created_at', ascending: true);

      if (!mounted) return;
      final fetchedName = (profile?['full_name'] as String?)?.trim();
      final fetchedAvatar = (profile?['avatar_url'] as String?)?.trim();

      setState(() {
        _userName = (fetchedName != null && fetchedName.isNotEmpty)
            ? fetchedName
            : (user.email?.split('@').first ?? 'User');
        _status = (profile?['status'] as String?)?.trim() ?? 'pregnant';
        _avatarUrl = (fetchedAvatar != null && fetchedAvatar.isNotEmpty)
            ? fetchedAvatar
            : null;
        _babies = List.from(babyRows);
        _isLoadingProfile = false;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() {
        _userName = user.email?.split('@').first ?? 'User';
        _isLoadingProfile = false;
      });
      _showErrorPopup('Could Not Load Profile', e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _userName = user.email?.split('@').first ?? 'User';
        _isLoadingProfile = false;
      });
      _showErrorPopup('Unexpected Error', '$e');
    }
  }

  void _openAvatarSourceSheet() {
    if (_isUploadingAvatar) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColor.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sheetHandle(),
            const SizedBox(height: 18),
            const Text(
              'Update Profile Photo',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColor.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColor.softPink,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColor.borderColor),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      size: 16, color: AppColor.primaryPink),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Photos only (JPG, PNG, WEBP). PDF files are not allowed.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColor.primaryPink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: _buildIconBadge(Icons.photo_library_rounded,
                  AppColor.softPink, AppColor.primaryPink),
              title: const Text('Upload from Gallery',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: AppColor.textPrimary)),
              subtitle: const Text('Choose an existing photo from your device',
                  style: TextStyle(fontSize: 12, color: AppColor.textSecondary)),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadAvatar(ImageSource.gallery);
              },
            ),
            const Divider(color: AppColor.borderColor, height: 8),
            ListTile(
              leading: _buildIconBadge(Icons.camera_alt_rounded,
                  AppColor.accentPeach, AppColor.coralAccent),
              title: const Text('Take a Photo',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: AppColor.textPrimary)),
              subtitle: const Text('Use your camera to capture a new photo',
                  style: TextStyle(fontSize: 12, color: AppColor.textSecondary)),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadAvatar(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      _showErrorPopup(
        'Sign In Required',
        'Please log in first before updating your profile photo.',
      );
      return;
    }

    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null) return;

      final fileExt = picked.name.contains('.')
          ? picked.name.split('.').last.toLowerCase().trim()
          : '';
      if (fileExt == 'pdf' || !_allowedImageExtensions.contains(fileExt)) {
        if (!mounted) return;
        _showErrorPopup(
          'Invalid File Type',
          'Only photo files (JPG, PNG, WEBP) are supported. PDFs and other documents are not allowed.',
        );
        return;
      }

      setState(() => _isUploadingAvatar = true);
      final bytes = await picked.readAsBytes();
      final mimeType = fileExt == 'png'
          ? 'image/png'
          : (fileExt == 'webp' ? 'image/webp' : 'image/jpeg');
      final filePath = '${user.id}/avatar.$fileExt';

      await supabase.storage.from('avatars').uploadBinary(
            filePath,
            bytes,
            fileOptions: FileOptions(contentType: mimeType, upsert: true),
          );

      final publicUrl = supabase.storage.from('avatars').getPublicUrl(filePath);
      final freshUrl = '$publicUrl?t=${DateTime.now().millisecondsSinceEpoch}';

      await supabase
          .from('profiles')
          .update({'avatar_url': freshUrl}).eq('id', user.id);

      if (!mounted) return;
      setState(() {
        _avatarUrl = freshUrl;
        _isUploadingAvatar = false;
      });
      _showSuccessPopup(
        'Profile Picture Updated!',
        'Your profile picture has been successfully updated.',
      );
    } on StorageException catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);
      _showErrorPopup('Upload Failed', e.message);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);
      _showErrorPopup('Database Error', e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);
      _showErrorPopup('Camera / Gallery Error', '$e');
    }
  }

  void _showStatusDialog({
    required String title,
    required String message,
    required String buttonLabel,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColor.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColor.borderColor),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 32),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColor.textPrimary)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 13, color: AppColor.textSecondary)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primaryPink,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(buttonLabel,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccessPopup(String title, String message) {
    _showStatusDialog(
      title: title,
      message: message,
      buttonLabel: 'Awesome!',
      icon: Icons.check_circle_rounded,
      iconBg: AppColor.softPink,
      iconColor: AppColor.primaryPink,
    );
  }

  void _showErrorPopup(String title, String message) {
    _showStatusDialog(
      title: title,
      message: message,
      buttonLabel: 'Got it',
      icon: Icons.error_outline_rounded,
      iconBg: AppColor.accentPeach,
      iconColor: AppColor.coralAccent,
    );
  }

  Future<void> _updateProfileInDatabase(
    String newName,
    String newStatus,
    String newDueDate,
  ) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      await supabase.from('profiles').update({
        'full_name': newName,
        'status': newStatus,
      }).eq('id', user.id);

      if (!mounted) return;
      setState(() {
        _userName = newName;
        _status = newStatus;
        if (newDueDate.isNotEmpty) _dueDate = newDueDate;
      });
      _showSnack('Profile & stage updated!');
    } on PostgrestException catch (e) {
      if (!mounted) return;
      _showErrorPopup('Could Not Update Profile', e.message);
    }
  }

  String get _initials {
    final parts = _userName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return _userName.isNotEmpty ? _userName[0].toUpperCase() : 'U';
  }

  String get _mumStageLabel => switch (_status) {
        'trying' => 'Mum journey · Trying to conceive',
        'postpartum' => 'Mum journey · Postpartum & recovery',
        _ => 'Mum journey · Expecting (Due $_dueDate)',
      };

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColor.primaryPink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _sheetHandle() => Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: AppColor.borderColor,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      );

  Widget _buildProfileAvatar({double size = 58}) {
    return GestureDetector(
      onTap: _isUploadingAvatar ? null : _openAvatarSourceSheet,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              gradient: AppColor.avatarGradient,
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: _isUploadingAvatar
                  ? const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      ),
                    )
                  : (_avatarUrl != null
                      ? Image.network(
                          _avatarUrl!,
                          width: size,
                          height: size,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Text(_initials,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: Colors.white)),
                          ),
                        )
                      : Center(
                          child: Text(_initials,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.white)),
                        )),
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: AppColor.primaryPink,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.camera_alt_rounded,
                  size: 11, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _openEditProfileSheet() {
    final nameController = TextEditingController(text: _userName);
    final emailController = TextEditingController(text: _userEmail);
    final dueController = TextEditingController(text: _dueDate);
    String selectedStatus = _status;
    bool isSaving = false;

    const stageOptions = [
      {'value': 'trying', 'label': 'Trying to conceive'},
      {'value': 'pregnant', 'label': 'Expecting'},
      {'value': 'postpartum', 'label': 'Postpartum & recovery'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColor.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 18),
                const Text('Edit Profile',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColor.textPrimary)),
                const SizedBox(height: 14),
                Center(
                  child: Column(
                    children: [
                      _buildProfileAvatar(size: 74),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openAvatarSourceSheet();
                        },
                        child: const Text(
                          'Change profile photo (JPG/PNG only)',
                          style: TextStyle(
                              color: AppColor.primaryPink,
                              fontWeight: FontWeight.w700,
                              fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    filled: true,
                    fillColor: AppColor.bgColor,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColor.borderColor)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    filled: true,
                    fillColor: AppColor.bgColor,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColor.borderColor)),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Maternal Stage',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColor.textPrimary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: stageOptions.map((option) {
                    final isSelected = selectedStatus == option['value'];
                    return ChoiceChip(
                      label: Text(option['label']!),
                      selected: isSelected,
                      selectedColor: AppColor.primaryPink,
                      backgroundColor: AppColor.softPink,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColor.primaryPink,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                            color: isSelected
                                ? AppColor.primaryPink
                                : AppColor.borderColor),
                      ),
                      onSelected: (_) =>
                          setModalState(() => selectedStatus = option['value']!),
                    );
                  }).toList(),
                ),
                if (selectedStatus == 'pregnant') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: dueController,
                    decoration: InputDecoration(
                      labelText: 'Estimated Due Date',
                      filled: true,
                      fillColor: AppColor.bgColor,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: AppColor.borderColor)),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final updatedName = nameController.text.trim();
                            if (updatedName.isEmpty) {
                              _showErrorPopup(
                                  'Name Required', 'Name cannot be empty.');
                              return;
                            }
                            setModalState(() => isSaving = true);
                            await _updateProfileInDatabase(
                              updatedName,
                              selectedStatus,
                              dueController.text.trim(),
                            );
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primaryPink,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Save Changes',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openLanguageSheet() {
    const languages = ['English', 'Bahasa Melayu', '中文 (Mandarin)'];
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColor.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Choose Language',
                style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColor.textPrimary)),
            const SizedBox(height: 12),
            ...languages.map((lang) {
              final isSelected = _selectedLanguage == lang;
              return ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                tileColor: isSelected ? AppColor.softPink : Colors.transparent,
                title: Text(lang,
                    style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected
                            ? AppColor.primaryPink
                            : AppColor.textPrimary)),
                trailing: isSelected
                    ? const Icon(Icons.check_circle,
                        color: AppColor.primaryPink)
                    : null,
                onTap: () {
                  setState(() => _selectedLanguage = lang);
                  Navigator.pop(ctx);
                  _showSnack('Language changed to $lang');
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PROFILE & SETTINGS',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              color: AppColor.primaryPink)),
                      SizedBox(height: 4),
                      Text('Your account',
                          style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppColor.textPrimary)),
                    ],
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColor.cardColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColor.borderColor),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.tune_rounded,
                          color: AppColor.primaryPink, size: 20),
                      onPressed: () =>
                          _showSnack('Appearance & theme preferences'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppColor.profileCardGradient,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColor.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildProfileAvatar(size: 58),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_isLoadingProfile ? 'Loading...' : _userName,
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppColor.textPrimary)),
                              const SizedBox(height: 2),
                              Text(_userEmail,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColor.textSecondary)),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: _openEditProfileSheet,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                                color: AppColor.softPink,
                                borderRadius: BorderRadius.circular(20)),
                            child: const Text('Edit',
                                style: TextStyle(
                                    color: AppColor.primaryPink,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13)),
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14.0),
                      child: Divider(color: AppColor.borderColor, height: 1),
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColor.borderColor),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                    color: AppColor.softPink,
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.favorite_rounded,
                                    color: AppColor.primaryPink, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_mumStageLabel,
                                        style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: AppColor.textPrimary)),
                                    const SizedBox(height: 2),
                                    Text(
                                      _babies.isEmpty
                                          ? 'Optional: add a baby profile when ready'
                                          : '${_babies.length} baby profile(s) linked',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColor.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => showAddBabySheet(
                                  context,
                                  onSaved: _loadUserAndBabies,
                                  onSuccess: _showSuccessPopup,
                                  onError: _showErrorPopup,
                                ),
                                icon: const Icon(Icons.add_rounded,
                                    size: 16, color: AppColor.primaryPink),
                                label: const Text('Add baby',
                                    style: TextStyle(
                                        color: AppColor.primaryPink,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12)),
                              ),
                            ],
                          ),
                          if (_babies.isNotEmpty) ...[
                            const Divider(
                                color: AppColor.borderColor, height: 16),
                            ..._babies.map((baby) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.child_care_rounded,
                                          size: 16, color: AppColor.primaryPink),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${baby['name'] ?? ''} · Born ${baby['date_of_birth'] ?? ''}',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColor.textPrimary),
                                        ),
                                      ),
                                    ],
                                  ),
                                )),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('Settings',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColor.textPrimary)),
              const SizedBox(height: 12),
              _cardWrapper(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          _buildIconBadge(
                              Icons.notifications_active_outlined,
                              AppColor.softPink,
                              AppColor.primaryPink),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Notifications',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColor.textPrimary)),
                                SizedBox(height: 2),
                                Text('Appointments & community updates',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColor.textSecondary)),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              SizedBox(
                                height: 28,
                                child: Switch(
                                  value: _notificationsEnabled,
                                  activeThumbColor: Colors.white,
                                  activeTrackColor: AppColor.primaryPink,
                                  onChanged: (val) => setState(
                                      () => _notificationsEnabled = val),
                                ),
                              ),
                              Text(
                                _notificationsEnabled ? 'On' : 'Off',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: _notificationsEnabled
                                      ? AppColor.primaryPink
                                      : AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _rowDivider(),
                    _buildSettingsTile(
                      icon: Icons.verified_user_outlined,
                      iconBg: AppColor.accentPeach,
                      iconColor: AppColor.coralAccent,
                      title: 'Privacy & data',
                      subtitle: 'Sharing, export or delete account',
                      onTap: () => _showSnack('Privacy & data controls'),
                    ),
                    _rowDivider(),
                    _buildSettingsTile(
                      icon: Icons.lock_outline_rounded,
                      iconBg: AppColor.lavenderBg,
                      iconColor: AppColor.lavenderIcon,
                      title: 'Password & security',
                      subtitle: 'Change password or manage devices',
                      onTap: () => _showSnack('Password & security settings'),
                    ),
                    _rowDivider(),
                    _buildSettingsTile(
                      icon: Icons.language_rounded,
                      iconBg: AppColor.skyBg,
                      iconColor: AppColor.skyIcon,
                      title: 'Language',
                      subtitle: _selectedLanguage,
                      onTap: _openLanguageSheet,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _cardWrapper(
                child: _buildSettingsTile(
                  icon: Icons.support_agent_rounded,
                  iconBg: AppColor.softPink,
                  iconColor: AppColor.primaryPink,
                  title: 'Help & support',
                  subtitle: 'FAQs, contact us & community rules',
                  onTap: () => _showSnack('Opening Mommy Care Support'),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await supabase.auth.signOut();
                    if (!context.mounted) return;
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                  icon: const Icon(Icons.logout_rounded,
                      color: AppColor.primaryPink, size: 20),
                  label: const Text('Log out',
                      style: TextStyle(
                          color: AppColor.primaryPink,
                          fontSize: 15,
                          fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColor.cardColor,
                    side: const BorderSide(
                        color: AppColor.borderColor, width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Center(
                child: Column(
                  children: [
                    Text('HiMommy! · Maternal & Newborn Care',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColor.textSecondary)),
                    SizedBox(height: 4),
                    Text('Terms of Use · Privacy Policy',
                        style: TextStyle(
                            fontSize: 11, color: AppColor.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardWrapper({required Widget child}) => Container(
        decoration: BoxDecoration(
          color: AppColor.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColor.borderColor),
        ),
        child: child,
      );

  Widget _rowDivider() =>
      const Divider(color: AppColor.borderColor, height: 1, indent: 64);

  Widget _buildIconBadge(IconData icon, Color bg, Color iconColor) => Container(
        width: 38,
        height: 38,
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: iconColor, size: 20),
      );

  Widget _buildSettingsTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              _buildIconBadge(icon, iconBg, iconColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColor.textPrimary)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 12, color: AppColor.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColor.textSecondary, size: 22),
            ],
          ),
        ),
      );
}