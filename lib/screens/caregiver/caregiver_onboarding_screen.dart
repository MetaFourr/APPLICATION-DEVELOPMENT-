import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../dashboard/caregiver_dashboard_screen.dart';

class GetReadyToCareScreen extends StatefulWidget {
  const GetReadyToCareScreen({super.key});

  @override
  State<GetReadyToCareScreen> createState() => _GetReadyToCareScreenState();
}

class _GetReadyToCareScreenState extends State<GetReadyToCareScreen> {
  // 4 = Account tab selected by default
  int _selectedIndex = 4;

  // Dynamic user name (fetched from Supabase)
  String _userName = 'there';
  bool _isCheckingStatus = false;

  // Track uploaded file names & status for each document
  String? _identityFileName;
  String? _trainingFileName;
  String? _referenceFileName;

  bool _isUploadingIdentity = false;
  bool _isUploadingTraining = false;
  bool _isUploadingReference = false;

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _checkApprovalStatus();
  }

  Future<void> _loadUserName() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    // Try auth metadata first (instant)
    final metaName = user.userMetadata?['full_name'] as String?;
    if (metaName != null && metaName.trim().isNotEmpty) {
      if (mounted) {
        setState(() {
          _userName = metaName.trim();
        });
      }
      return;
    }

    // Fallback: fetch from the profiles table
    final profile = await Supabase.instance.client
        .from('profiles')
        .select('full_name')
        .eq('id', user.id)
        .maybeSingle();

    if (!mounted) return;
    final dbName = profile?['full_name'] as String?;
    if (dbName != null && dbName.trim().isNotEmpty) {
      setState(() {
        _userName = dbName.trim();
      });
    }
  }

  // Option 2: Check if admin approved the caregiver in Supabase
  Future<void> _checkApprovalStatus({bool showMessage = false}) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    if (showMessage) {
      setState(() {
        _isCheckingStatus = true;
      });
    }

    try {
      final profile = await Supabase.instance.client
          .from('profiles')
          .select('verification_status')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;

      final status = profile?['verification_status'];
      if (status == 'approved') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const CaregiverDashboardScreen(),
          ),
        );
      } else if (showMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your application is still in review.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted || !showMessage) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not check status: $e')),
      );
    } finally {
      if (mounted && showMessage) {
        setState(() {
          _isCheckingStatus = false;
        });
      }
    }
  }

  // Pick a file and upload to Supabase Storage
  Future<void> _pickFile(String docType) async {
    setState(() {
      if (docType == 'identity') _isUploadingIdentity = true;
      if (docType == 'training') _isUploadingTraining = true;
      if (docType == 'reference') _isUploadingReference = true;
    });

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (file != null) {
        final fileName = file.name;
        final fileBytes = await file.readAsBytes();

        // Upload to your private Supabase Storage bucket
        final user = Supabase.instance.client.auth.currentUser;
        if (user != null) {
          final filePath = '${user.id}/${docType}_$fileName';
          await Supabase.instance.client.storage
              .from('caregiver_documents')
              .uploadBinary(
                filePath,
                fileBytes,
                fileOptions: const FileOptions(upsert: true),
              );
        }

        if (!mounted) return;
        setState(() {
          if (docType == 'identity') _identityFileName = fileName;
          if (docType == 'training') _trainingFileName = fileName;
          if (docType == 'reference') _referenceFileName = fileName;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$fileName uploaded · In review')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          if (docType == 'identity') _isUploadingIdentity = false;
          if (docType == 'training') _isUploadingTraining = false;
          if (docType == 'reference') _isUploadingReference = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FA), // Very soft pink background
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFA64D6D),
          onRefresh: () => _checkApprovalStatus(showMessage: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row with back arrow, title, and refresh button
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Color(0xFFB05675),
                      ),
                      onPressed: () {
                        Navigator.maybePop(context);
                      },
                    ),
                    const SizedBox(width: 4),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ACCOUNT SETUP · 8 JAN 2027',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                              color: Color(0xFF9E6B7C),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Get ready to care',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF3D2C33),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Check approval status',
                      icon: _isCheckingStatus
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFB05675),
                              ),
                            )
                          : const Icon(
                              Icons.refresh,
                              color: Color(0xFFB05675),
                            ),
                      onPressed: _isCheckingStatus
                          ? null
                          : () => _checkApprovalStatus(showMessage: true),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Top pink status banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDE4EC), // Main soft pink card
                    border: Border.all(color: const Color(0xFFF5CAD8)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Application in review',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFA64D6D),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "You're almost ready, $_userName",
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3D2C33),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Contact details confirmed. Upload your verification documents below.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: Color(0xFF5E444E),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Checklist section title
                const Text(
                  'Your verification checklist',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3D2C33),
                  ),
                ),

                const SizedBox(height: 10),

                // Checklist card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFF0D7E0)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      // Email & mobile (already complete)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Email & mobile',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF3D2C33),
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Both contact methods confirmed',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF7D616B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Complete',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFD6336C),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFF5E6EB)),

                      // Identity document upload
                      _buildUploadChecklistItem(
                        title: 'Identity document',
                        subtitle: 'Upload ID and selfie · private',
                        fileName: _identityFileName,
                        isUploading: _isUploadingIdentity,
                        onUpload: () => _pickFile('identity'),
                      ),
                      const Divider(height: 1, color: Color(0xFFF5E6EB)),

                      // Training credentials upload
                      _buildUploadChecklistItem(
                        title: 'Training credentials',
                        subtitle: 'Upload confinement care certificate',
                        fileName: _trainingFileName,
                        isUploading: _isUploadingTraining,
                        onUpload: () => _pickFile('training'),
                      ),
                      const Divider(height: 1, color: Color(0xFFF5E6EB)),

                      // Professional references upload
                      _buildUploadChecklistItem(
                        title: 'Professional references',
                        subtitle: 'Upload 2 reference letters or contact list',
                        fileName: _referenceFileName,
                        isUploading: _isUploadingReference,
                        onUpload: () => _pickFile('reference'),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Info Box 1
                _buildInfoBox(
                  title: 'Approval is required',
                  message:
                      "You can prepare your profile and availability now, but cannot accept service requests until your application is approved. We'll notify you after review.",
                ),

                const SizedBox(height: 12),

                // Info Box 2
                _buildInfoBox(
                  title: 'Non-medical care',
                  message:
                      'These sample identity, training and reference checks are not medical credentials or a clinical licence. They do not authorise medical treatment.',
                ),

                const SizedBox(height: 18),

                // Button 1: Review submitted details
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(
                        color: Color(0xFFE3B8C7),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Opening submitted details...'),
                        ),
                      );
                    },
                    child: const Text(
                      'Review submitted details',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3D2C33),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Button 2: Contact verification support
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(
                        color: Color(0xFFE3B8C7),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Contacting verification support...'),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.help_outline,
                      size: 18,
                      color: Color(0xFFB05675),
                    ),
                    label: const Text(
                      'Contact verification support',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3D2C33),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Small footnote text
                Text(
                  "Flow continues after sample approval on 9 Jan 2027. Later screens show $_userName's approved account.",
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: Color(0xFF826771),
                  ),
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),

      // Bottom navigation bar
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFFA64D6D),
        unselectedItemColor: const Color(0xFF7D616B),
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.inbox_outlined),
            label: 'Requests',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            label: 'Schedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant_outlined),
            label: 'Meals',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Account',
          ),
        ],
      ),
    );
  }

  // Helper method for uploadable checklist items
  Widget _buildUploadChecklistItem({
    required String title,
    required String subtitle,
    required String? fileName,
    required bool isUploading,
    required VoidCallback onUpload,
  }) {
    final hasFile = fileName != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3D2C33),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF7D616B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: hasFile
                      ? const Color(0xFFFFF8FA)
                      : const Color(0xFFFDE4EC),
                  side: const BorderSide(color: Color(0xFFE3B8C7)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
                onPressed: isUploading ? null : onUpload,
                icon: isUploading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFA64D6D),
                        ),
                      )
                    : const Icon(
                        Icons.upload_file_outlined,
                        size: 16,
                        color: Color(0xFFA64D6D),
                      ),
                label: Text(
                  hasFile ? 'Replace' : 'Upload file',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFA64D6D),
                  ),
                ),
              ),
            ],
          ),

          // Appears UNDER the item once a file is uploaded
          if (hasFile) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFDF2F5),
                border: Border.all(color: const Color(0xFFF0D7E0)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.insert_drive_file_outlined,
                        size: 15,
                        color: Color(0xFF7D616B),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          fileName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF3D2C33),
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'In review',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFB05675),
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

  // Helper method for the two grey/pink info boxes
  Widget _buildInfoBox({
    required String title,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9EDF1),
        border: Border.all(color: const Color(0xFFEDD6DE)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_outline,
              size: 18,
              color: Color(0xFFA64D6D),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3D2C33),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Color(0xFF634952),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}