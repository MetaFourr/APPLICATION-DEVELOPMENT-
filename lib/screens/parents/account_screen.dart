import 'package:flutter/material.dart' hide Text;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';
import '../widget/add_baby_sheet.dart';
import '../theme/app_color.dart';
import '../theme/app_language.dart';
import 'account_pages.dart';
import '../login_page.dart';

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
  String get _selectedLanguage => languageNames[appLocale.value.languageCode]!;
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

  // Small reusable bottom-sheet handle.
  Widget _sheetHandle() {
    return Center(
      child: Container(
        width: 42,
        height: 5,
        decoration: BoxDecoration(
          color: AppColor.borderColor,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  // Reusable icon badge for menu items.
  Widget _buildIconBadge(IconData icon, Color background, Color foreground) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: foreground, size: 21),
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColor.textPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'trying':
        return 'Trying to conceive';
      case 'pregnant':
        return 'Pregnant';
      case 'postpartum':
        return 'Postpartum';
      default:
        return status;
    }
  }

  Future<void> _editProfileDialog() async {
    final nameController = TextEditingController(text: _userName);
    String selectedStatus = _status;
    String selectedDueDate = _dueDate;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColor.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Text(
                'Edit Profile',
                style: TextStyle(
                  color: AppColor.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your name',
                      style: TextStyle(
                        color: AppColor.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        hintText: 'Enter your name',
                        filled: true,
                        fillColor: AppColor.softPink,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Your current stage',
                      style: TextStyle(
                        color: AppColor.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 7),
                    DropdownButtonFormField<String>(
                      initialValue: ['trying', 'pregnant', 'postpartum']
                              .contains(selectedStatus)
                          ? selectedStatus
                          : 'pregnant',
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColor.softPink,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'trying',
                          child: Text('Trying to conceive'),
                        ),
                        DropdownMenuItem(
                          value: 'pregnant',
                          child: Text('Pregnant'),
                        ),
                        DropdownMenuItem(
                          value: 'postpartum',
                          child: Text('Postpartum'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => selectedStatus = value);
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Due date / date',
                      style: TextStyle(
                        color: AppColor.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 7),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: DateTime.now().add(
                            const Duration(days: 180),
                          ),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );

                        if (picked != null) {
                          setDialogState(() {
                            selectedDueDate =
                                '${picked.day.toString().padLeft(2, '0')} '
                                '${_monthName(picked.month)} ${picked.year}';
                          });
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 15,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.softPink,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_rounded,
                              color: AppColor.primaryPink,
                              size: 19,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                selectedDueDate,
                                style: const TextStyle(
                                  color: AppColor.textPrimary,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: AppColor.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppColor.textSecondary),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primaryPink,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final newName = nameController.text.trim();

                    if (newName.isEmpty) {
                      _showSnack('Please enter your name.');
                      return;
                    }

                    Navigator.pop(dialogContext);
                    await _updateProfileInDatabase(
                      newName,
                      selectedStatus,
                      selectedDueDate,
                    );
                  },
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
  }

  String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }

  Future<void> _showAddBabyDialog() async {
    final nameController = TextEditingController();
    final weightController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    String selectedGender = 'Not specified';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColor.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Text(
                'Add Baby',
                style: TextStyle(
                  color: AppColor.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Baby name',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedGender,
                      decoration: const InputDecoration(labelText: 'Gender'),
                      items: const [
                        DropdownMenuItem(
                          value: 'Not specified',
                          child: Text('Not specified'),
                        ),
                        DropdownMenuItem(
                          value: 'Male',
                          child: Text('Male'),
                        ),
                        DropdownMenuItem(
                          value: 'Female',
                          child: Text('Female'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => selectedGender = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: weightController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Birth weight (kg)',
                        hintText: 'Optional',
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.calendar_month_rounded,
                        color: AppColor.primaryPink,
                      ),
                      title: const Text('Date of birth'),
                      subtitle: Text(
                        '${selectedDate.day} ${_monthName(selectedDate.month)} '
                        '${selectedDate.year}',
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primaryPink,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final user = supabase.auth.currentUser;
                    final babyName = nameController.text.trim();
                    final weightText = weightController.text.trim();
                    final weight = double.tryParse(weightText);

                    if (user == null) {
                      _showSnack('Please sign in first.');
                      return;
                    }
                    if (babyName.isEmpty) {
                      _showSnack('Please enter the baby name.');
                      return;
                    }
                    if (weightText.isNotEmpty &&
                        (weight == null || weight <= 0)) {
                      _showSnack('Please enter a valid birth weight.');
                      return;
                    }

                    Navigator.pop(dialogContext);

                    try {
                      final newBaby = <String, dynamic>{
                        'user_id': user.id,
                        'name': babyName,
                        'date_of_birth':
                            '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                        'gender': selectedGender == 'Not specified'
                            ? null
                            : selectedGender,
                        'birth_weight_kg': weight,
                      };

                      await supabase.from('babies').insert(newBaby);
                      await _loadUserAndBabies();

                      if (mounted) {
                        _showSnack('Baby information added successfully!');
                      }
                    } on PostgrestException catch (e) {
                      if (mounted) {
                        _showErrorPopup('Could Not Add Baby', e.message);
                      }
                    } catch (e) {
                      if (mounted) {
                        _showErrorPopup('Unexpected Error', '$e');
                      }
                    }
                  },
                  child: const Text('Add Baby'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    weightController.dispose();
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColor.cardColor,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColor.borderColor),
      boxShadow: [
        BoxShadow(
          color: AppColor.primaryPink.withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _buildBabyCard(Map<String, dynamic> baby) {
    final name = baby['name']?.toString() ?? 'Baby';
    final dob = baby['date_of_birth']?.toString() ?? '';
    final gender = baby['gender']?.toString() ?? 'Not specified';
    final weight = baby['birth_weight_kg'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          _buildIconBadge(
            Icons.child_care_rounded,
            AppColor.accentPeach,
            AppColor.coralAccent,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColor.textPrimary,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Date of birth: ${dob.isEmpty ? 'Not provided' : dob}',
                  style: const TextStyle(
                    color: AppColor.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Gender: $gender'
                  '${weight == null ? '' : '  •  Birth weight: $weight kg'}',
                  style: const TextStyle(
                    color: AppColor.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColor.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 6),
            Icon(icon, size: 17, color: AppColor.primaryPink),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    Color? iconBackground,
    Color? iconForeground,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: _cardDecoration(),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                _buildIconBadge(
                  icon,
                  iconBackground ?? AppColor.softPink,
                  iconForeground ?? AppColor.primaryPink,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColor.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: AppColor.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                trailing ??
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColor.textSecondary,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColor.cardColor,
        title: const Text('Log Out?'),
        content: const Text('Are you sure you want to log out of your account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primaryPink,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (shouldSignOut != true) return;

    try {
      await supabase.auth.signOut();
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (mounted) {
        _showErrorPopup('Could Not Log Out', '$e');
      }
    }
  }

  void _openAccountPage(Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  Future<void> _showLanguageDialog() async {
    final selectedCode = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text(
          'Choose language',
          style: TextStyle(color: AppColor.textPrimary),
        ),
        backgroundColor: AppColor.cardColor,
        children: languageNames.entries.map((entry) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, entry.key),
            child: Row(
              children: [
                Expanded(child: Text(entry.value)),
                if (entry.key == appLocale.value.languageCode)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColor.primaryPink,
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );

    if (selectedCode == null || !mounted) return;

    appLocale.value = Locale(selectedCode);
    setState(() {});
    _showSnack('Language changed to ${languageNames[selectedCode] ?? selectedCode}.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.bgColor,
      appBar: AppBar(
        backgroundColor: AppColor.bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'My Account',
              style: TextStyle(
                color: AppColor.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(width: 7),
            Icon(
              Icons.spa_rounded,
              color: AppColor.primaryPink,
              size: 20,
            ),
          ],
        ),
      ),
      body: _isLoadingProfile
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColor.primaryPink,
              ),
            )
          : RefreshIndicator(
              color: AppColor.primaryPink,
              onRefresh: _loadUserAndBabies,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                children: [
                  // Profile hero card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: AppColor.profileCardGradient,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColor.borderColor),
                      boxShadow: [
                        BoxShadow(
                          color: AppColor.primaryPink.withValues(alpha: 0.08),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: const BoxDecoration(
                                gradient: AppColor.avatarGradient,
                                shape: BoxShape.circle,
                              ),
                              child: CircleAvatar(
                                radius: 33,
                                backgroundColor: AppColor.softPink,
                                backgroundImage: _avatarUrl == null
                                    ? null
                                    : NetworkImage(_avatarUrl!),
                                child: _avatarUrl == null
                                    ? const Icon(
                                        Icons.person_rounded,
                                        color: AppColor.primaryPink,
                                        size: 36,
                                      )
                                    : null,
                              ),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: InkWell(
                                onTap: _openAvatarSourceSheet,
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppColor.primaryPink,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: _isUploadingAvatar
                                      ? const SizedBox(
                                          width: 12,
                                          height: 12,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.camera_alt_rounded,
                                          color: Colors.white,
                                          size: 13,
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColor.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _userEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColor.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColor.softPink,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppColor.borderColor,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.favorite_rounded,
                                      size: 12,
                                      color: AppColor.primaryPink,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      _status.toLowerCase() == 'pregnant'
                                          ? '${_statusLabel(_status)} • $_dueDate'
                                          : _statusLabel(_status),
                                      style: const TextStyle(
                                        color: AppColor.primaryPink,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: AppColor.primaryPink,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _editProfileDialog,
                            child: const Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(
                                Icons.edit_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  _buildSectionTitle(
                    'My Baby / Babies',
                    icon: Icons.favorite_rounded,
                  ),
                  if (_babies.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: _cardDecoration(),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.child_friendly_rounded,
                            color: AppColor.primaryPink,
                            size: 35,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'No baby information yet',
                            style: TextStyle(
                              color: AppColor.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Add your baby information to keep it here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColor.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._babies.map(
                      (baby) => _buildBabyCard(
                        Map<String, dynamic>.from(baby as Map),
                      ),
                    ),

                  _buildMenuTile(
                    icon: Icons.add_rounded,
                    title: 'Add Baby',
                    subtitle: 'Add your baby information',
                    onTap: _showAddBabyDialog,
                  ),

                  _buildSectionTitle('Account Settings'),
                  _buildMenuTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Edit Profile',
                    subtitle: 'Update your name and pregnancy stage',
                    onTap: _editProfileDialog,
                  ),
                  _buildMenuTile(
                    icon: Icons.notifications_outlined,
                    title: 'Notifications',
                    subtitle: 'Manage notification preferences',
                    onTap: () {
                      setState(() {
                        _notificationsEnabled = !_notificationsEnabled;
                      });
                      _showSnack(
                        _notificationsEnabled
                            ? 'Notifications enabled.'
                            : 'Notifications disabled.',
                      );
                    },
                    trailing: Switch(
                      value: _notificationsEnabled,
                      activeThumbColor: AppColor.primaryPink,
                      onChanged: (value) {
                        setState(() => _notificationsEnabled = value);
                        _showSnack(
                          value
                              ? 'Notifications enabled.'
                              : 'Notifications disabled.',
                        );
                      },
                    ),
                  ),
                  _buildMenuTile(
                    icon: Icons.language_rounded,
                    title: 'Language',
                    subtitle: _selectedLanguage,
                    onTap: _showLanguageDialog,
                  ),
                  _buildMenuTile(
                    icon: Icons.lock_outline_rounded,
                    title: 'Password & Security',
                    subtitle: 'Change your password and manage sessions',
                    onTap: () => _openAccountPage(const SecurityPage()),
                  ),
                  _buildMenuTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy & Data',
                    subtitle: 'Copy or manage your account data',
                    onTap: () => _openAccountPage(const PrivacyPage()),
                  ),

                  _buildSectionTitle('Support'),
                  _buildMenuTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Support',
                    subtitle: 'Get help with using the app',
                    onTap: () => _openAccountPage(const HelpPage()),
                  ),
                  _buildMenuTile(
                    icon: Icons.info_outline_rounded,
                    title: 'About',
                    subtitle: 'App information',
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'My Account',
                        applicationVersion: '1.0.0',
                        applicationLegalese: '© 2026',
                      );
                    },
                  ),

                  const SizedBox(height: 12),
                  _buildMenuTile(
                    icon: Icons.logout_rounded,
                    title: 'Log Out',
                    subtitle: 'Sign out from your account',
                    iconBackground: AppColor.accentPeach,
                    iconForeground: AppColor.coralAccent,
                    onTap: _confirmSignOut,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'Made with care',
                      style: TextStyle(
                        color: AppColor.textSecondary.withValues(alpha: 0.8),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}