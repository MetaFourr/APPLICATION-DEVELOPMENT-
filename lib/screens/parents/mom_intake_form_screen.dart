import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MomIntakeFormScreen extends StatefulWidget {
  final bool isMandatory;
  final VoidCallback? onCompleted;

  const MomIntakeFormScreen({
    super.key,
    this.isMandatory = true,
    this.onCompleted,
  });

  @override
  State<MomIntakeFormScreen> createState() => _MomIntakeFormScreenState();
}

class _MomIntakeFormScreenState extends State<MomIntakeFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Palette
  static const Color _bgBlush = Color(0xFFFFF5F8);
  static const Color _rosePrimary = Color(0xFFD85C8A);
  static const Color _roseDark = Color(0xFF9E3A60);
  static const Color _roseSoft = Color(0xFFFDE4EC);
  static const Color _borderPink = Color(0xFFF2C6D6);
  static const Color _textDark = Color(0xFF3E2630);

  // Controllers
  final _fullNameController = TextEditingController();
  final _ageController = TextEditingController();
  final _dueDateController = TextEditingController();
  final _emergencyNameController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  final _notesController = TextEditingController();

  // "Other" custom text controllers
  final _allergyOtherController = TextEditingController();
  final _medicationOtherController = TextEditingController();
  final _conditionOtherController = TextEditingController();
  final _deliveryOtherController = TextEditingController();

  // Dropdown / toggle state
  bool _isFirstTimeMom = true;
  String? _bloodType;
  String? _deliveryPreference;
  String? _selectedAllergy;
  String? _selectedMedication;
  String? _selectedCondition;
  bool _isGenerating = false;

  // Options for lazy-friendly dropdowns
  final List<String> _bloodTypes = [
    'Unknown',
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  final List<String> _deliveryOptions = [
    'Undecided',
    'Normal / Vaginal',
    'C-Section',
    'VBAC (Vaginal Birth After C-Section)',
    'Water Birth',
    'Other (specify)',
  ];

  final List<String> _allergyOptions = [
    'None',
    'Penicillin / Antibiotics',
    'Seafood / Shellfish',
    'Peanuts / Tree Nuts',
    'Dairy / Lactose',
    'Eggs',
    'Painkillers (NSAIDs / Ibuprofen)',
    'Latex',
    'Other (specify)',
  ];

  final List<String> _medicationOptions = [
    'None',
    'Folic Acid only',
    'Prenatal Vitamins / Iron / Calcium',
    'Insulin / Diabetes Medication',
    'Blood Pressure Medication',
    'Asthma Inhaler',
    'Thyroid Medication',
    'Other (specify)',
  ];

  final List<String> _conditionOptions = [
    'None',
    'Gestational Diabetes (GDM)',
    'Hypertension / High Blood Pressure',
    'Anemia (Low Iron)',
    'Asthma',
    'Thyroid Disorder',
    'Previous C-Section / Miscarriage',
    'Other (specify)',
  ];

  @override
  void dispose() {
    _fullNameController.dispose();
    _ageController.dispose();
    _dueDateController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    _notesController.dispose();
    _allergyOtherController.dispose();
    _medicationOtherController.dispose();
    _conditionOtherController.dispose();
    _deliveryOtherController.dispose();
    super.dispose();
  }

  // Validates Malaysian mobile format: e.g., 0192345789 (10 digits) or 01123456789 (11 digits)
  String? _validateMalaysiaPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Emergency phone number is required';
    }
    final cleaned = value.replaceAll(RegExp(r'[\s\-]'), '');
    final myRegex = RegExp(r'^01(?:1\d{8}|[02-46-9]\d{7})$');
    if (!myRegex.hasMatch(cleaned)) {
      return 'Enter a valid MY number (e.g. 0192345789 or 01123456789)';
    }
    return null;
  }

  String _resolveChoice(String? selected, TextEditingController otherCtrl) {
    if (selected == 'Other (specify)') {
      return otherCtrl.text.trim();
    }
    return selected ?? 'Not specified';
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 2),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _rosePrimary,
              onPrimary: Colors.white,
              onSurface: _textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      _dueDateController.text =
          '${picked.day} ${months[picked.month - 1]} ${picked.year}';
    }
  }

  void _fillOutLater() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context, false);
    }
  }

  Future<void> _saveToSupabase() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Please log in first to save your health profile.');
    }

    final data = {
      'user_id': user.id,
      'full_name': _fullNameController.text.trim(),
      'age': int.parse(_ageController.text.trim()),
      'blood_type': _bloodType ?? 'Unknown',
      'is_first_time_mom': _isFirstTimeMom,
      'due_date': _dueDateController.text.trim(),
      'delivery_preference':
          _resolveChoice(_deliveryPreference, _deliveryOtherController),
      'allergies': _resolveChoice(_selectedAllergy, _allergyOtherController),
      'medications':
          _resolveChoice(_selectedMedication, _medicationOtherController),
      'conditions': _resolveChoice(_selectedCondition, _conditionOtherController),
      'emergency_name': _emergencyNameController.text.trim(),
      'emergency_phone': _emergencyPhoneController.text.trim(),
      'notes': _notesController.text.trim(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    await supabase.from('mom_intake_forms').upsert(data, onConflict: 'user_id');

    // ADDED: Mark intake as completed so it won't show again on next login
    await supabase
        .from('profiles')
        .update({'has_completed_intake': true})
        .eq('id', user.id);
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: _roseDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: const Text('Please complete all required fields highlighted in red.'),
        ),
      );
      return;
    }

    setState(() => _isGenerating = true);
    try {
      await _saveToSupabase();
      if (mounted) {
        setState(() => _isGenerating = false);
        await _showSavePdfDialog();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isGenerating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: _roseDark,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Text('Could not save form: $e'),
          ),
        );
      }
    }
  }

  Future<void> _showSavePdfDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: _bgBlush,
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: _rosePrimary, size: 28),
              SizedBox(width: 10),
              Text(
                'Form Saved!',
                style: TextStyle(
                  color: _textDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: const Text(
            'Your Mom Health Profile has been saved to the database.\n\nWould you like to save it as a PDF or print it for your doctor?',
            style: TextStyle(color: _textDark, fontSize: 14, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(); // Close dialog
                widget.onCompleted?.call();
                if (Navigator.canPop(context)) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text(
                'Done',
                style: TextStyle(color: _roseDark, fontWeight: FontWeight.w600),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _rosePrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('Save / Print PDF'),
              onPressed: () async {
                Navigator.of(dialogContext).pop(); // Close dialog
                await _exportPdf();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _exportPdf() async {
    setState(() => _isGenerating = true);

    final deliveryVal =
        _resolveChoice(_deliveryPreference, _deliveryOtherController);
    final allergyVal = _resolveChoice(_selectedAllergy, _allergyOtherController);
    final medicationVal =
        _resolveChoice(_selectedMedication, _medicationOtherController);
    final conditionVal =
        _resolveChoice(_selectedCondition, _conditionOtherController);

    try {
      final pdf = pw.Document();
      final primaryPdf = PdfColor.fromHex('#D85C8A');
      final softBgPdf = PdfColor.fromHex('#FFF5F8');

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (context) => [
            pw.Container(
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: primaryPdf,
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'HiMommy! — Maternal Health Summary',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 19,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Patient Intake Form for Doctor / Caregiver Reference',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            _pdfSection('Personal Information', primaryPdf, softBgPdf, [
              _pdfRow('Full Name', _fullNameController.text.trim()),
              _pdfRow('Age', '${_ageController.text.trim()} years old'),
              _pdfRow('First-Time Mom?', _isFirstTimeMom ? 'Yes' : 'No'),
              _pdfRow('Due Date / Baby DOB', _dueDateController.text.trim()),
              _pdfRow('Blood Type', _bloodType ?? 'Unknown'),
              _pdfRow('Delivery Preference', deliveryVal),
            ]),
            pw.SizedBox(height: 14),
            _pdfSection('Medical & Allergy Details', primaryPdf, softBgPdf, [
              _pdfRow('Allergies', allergyVal),
              _pdfRow('Current Medications', medicationVal),
              _pdfRow('Medical Conditions', conditionVal),
            ]),
            pw.SizedBox(height: 14),
            _pdfSection('Emergency Contact (Malaysia)', primaryPdf, softBgPdf, [
              _pdfRow('Contact Name', _emergencyNameController.text.trim()),
              _pdfRow('Phone Number', _emergencyPhoneController.text.trim()),
            ]),
            pw.SizedBox(height: 14),
            _pdfSection('Additional Notes for Doctor', primaryPdf, softBgPdf, [
              pw.Text(
                _notesController.text.trim().isEmpty
                    ? 'No additional notes.'
                    : _notesController.text.trim(),
                style: const pw.TextStyle(fontSize: 11),
              ),
            ]),
          ],
        ),
      );

      await Printing.layoutPdf(
        name:
            'HiMommy_Health_Form_${_fullNameController.text.trim().replaceAll(' ', '_')}.pdf',
        onLayout: (format) async => pdf.save(),
      );

      if (mounted) {
        widget.onCompleted?.call();
        if (Navigator.canPop(context)) {
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not generate PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  pw.Widget _pdfSection(
      String title, PdfColor titleColor, PdfColor bgColor, List<pw.Widget> items) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: bgColor,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: PdfColor.fromHex('#F2C6D6')),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: titleColor,
            ),
          ),
          pw.SizedBox(height: 8),
          ...items,
        ],
      ),
    );
  }

  pw.Widget _pdfRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 165,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
            ),
          ),
          pw.Expanded(child: pw.Text(value, style: const pw.TextStyle(fontSize: 11))),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: _roseDark, fontSize: 14),
      hintStyle: TextStyle(color: _textDark.withValues(alpha: 0.4), fontSize: 13),
      prefixIcon: Icon(icon, color: _rosePrimary, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _borderPink, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _rosePrimary, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.8),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderPink.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: _rosePrimary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _roseSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _rosePrimary, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _dropdownWithOther({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required TextEditingController otherController,
    required String otherHint,
  }) {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          dropdownColor: Colors.white,
          decoration: _inputDecoration(label: label, icon: icon),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _textDark, fontSize: 14),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
          validator: (v) => v == null ? 'Please select an option' : null,
        ),
        if (value == 'Other (specify)') ...[
          const SizedBox(height: 10),
          TextFormField(
            controller: otherController,
            decoration: _inputDecoration(
              label: 'Please specify *',
              hint: otherHint,
              icon: Icons.edit_note_rounded,
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Please type your details'
                : null,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgBlush,
      body: Stack(
        children: [
          // Decorative floral background accents
          Positioned(
            top: -20,
            right: -25,
            child: Icon(
              Icons.local_florist_rounded,
              size: 160,
              color: _rosePrimary.withValues(alpha: 0.08),
            ),
          ),
          Positioned(
            bottom: 60,
            left: -30,
            child: Icon(
              Icons.spa_rounded,
              size: 140,
              color: _rosePrimary.withValues(alpha: 0.07),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Premium Floral Header
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE778A2), Color(0xFFC84B7A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: _rosePrimary.withValues(alpha: 0.30),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -6,
                        top: -6,
                        child: Icon(
                          Icons.local_florist_rounded,
                          size: 64,
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!widget.isMandatory)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: InkWell(
                                onTap: () => Navigator.pop(context),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text('🌸  ', style: TextStyle(fontSize: 16)),
                                    const Expanded(
                                      child: Text(
                                        'Mom Health Profile',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _fillOutLater,
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        backgroundColor:
                                            Colors.white.withValues(alpha: 0.18),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                      ),
                                      child: const Text(
                                        'Fill out later',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Complete your health profile anytime and save or print a PDF summary for your doctor.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    fontSize: 12.5,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Scrollable Form
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                      children: [
                        // Section 1: About Mommy
                        _sectionCard(
                          title: 'About Mommy',
                          icon: Icons.favorite_rounded,
                          children: [
                            TextFormField(
                              controller: _fullNameController,
                              textCapitalization: TextCapitalization.words,
                              decoration: _inputDecoration(
                                label: 'Full Name *',
                                hint: 'e.g., Amina Binti Ahmad',
                                icon: Icons.person_outline_rounded,
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Full Name is required'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _ageController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(2),
                                    ],
                                    decoration: _inputDecoration(
                                      label: 'Age *',
                                      hint: 'e.g., 28',
                                      icon: Icons.cake_outlined,
                                    ),
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) {
                                        return 'Required';
                                      }
                                      final age = int.tryParse(v);
                                      if (age == null || age < 15 || age > 60) {
                                        return 'Enter 15–60';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _bloodType,
                                    dropdownColor: Colors.white,
                                    decoration: _inputDecoration(
                                      label: 'Blood Type *',
                                      icon: Icons.bloodtype_outlined,
                                    ),
                                    items: _bloodTypes
                                        .map((b) => DropdownMenuItem(
                                              value: b,
                                              child: Text(b),
                                            ))
                                        .toList(),
                                    onChanged: (val) =>
                                        setState(() => _bloodType = val),
                                    validator: (v) =>
                                        v == null ? 'Select type' : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              decoration: BoxDecoration(
                                color: _roseSoft.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: _borderPink),
                              ),
                              child: SwitchListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 2),
                                title: const Text(
                                  'First-time mom? *',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: _textDark,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  _isFirstTimeMom
                                      ? 'Yes, this is my first pregnancy / baby'
                                      : 'No, I have been a mom before',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                activeThumbColor: _rosePrimary,
                                value: _isFirstTimeMom,
                                onChanged: (val) =>
                                    setState(() => _isFirstTimeMom = val),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _dueDateController,
                              readOnly: true,
                              onTap: _pickDueDate,
                              decoration: _inputDecoration(
                                label: 'Expected Due Date / Baby DOB *',
                                hint: 'Tap to pick a date',
                                icon: Icons.calendar_today_rounded,
                                suffixIcon: const Icon(
                                  Icons.arrow_drop_down_rounded,
                                  color: _rosePrimary,
                                ),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Please pick a date'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            _dropdownWithOther(
                              label: 'Delivery Preference *',
                              icon: Icons.pregnant_woman_rounded,
                              value: _deliveryPreference,
                              items: _deliveryOptions,
                              onChanged: (val) =>
                                  setState(() => _deliveryPreference = val),
                              otherController: _deliveryOtherController,
                              otherHint: 'Type your delivery preference',
                            ),
                          ],
                        ),

                        // Section 2: Health & Allergies
                        _sectionCard(
                          title: 'Health & Allergies',
                          icon: Icons.health_and_safety_rounded,
                          children: [
                            _dropdownWithOther(
                              label: 'Allergies *',
                              icon: Icons.warning_amber_rounded,
                              value: _selectedAllergy,
                              items: _allergyOptions,
                              onChanged: (val) =>
                                  setState(() => _selectedAllergy = val),
                              otherController: _allergyOtherController,
                              otherHint: 'e.g., Penicillin, dust, prawns',
                            ),
                            const SizedBox(height: 12),
                            _dropdownWithOther(
                              label: 'Current Medications / Supplements *',
                              icon: Icons.medication_outlined,
                              value: _selectedMedication,
                              items: _medicationOptions,
                              onChanged: (val) =>
                                  setState(() => _selectedMedication = val),
                              otherController: _medicationOtherController,
                              otherHint: 'Type medication or supplement name',
                            ),
                            const SizedBox(height: 12),
                            _dropdownWithOther(
                              label: 'Medical Conditions / History *',
                              icon: Icons.medical_information_outlined,
                              value: _selectedCondition,
                              items: _conditionOptions,
                              onChanged: (val) =>
                                  setState(() => _selectedCondition = val),
                              otherController: _conditionOtherController,
                              otherHint: 'Type your medical condition',
                            ),
                          ],
                        ),

                        // Section 3: Emergency Contact (Malaysia)
                        _sectionCard(
                          title: 'Emergency Contact (Malaysia)',
                          icon: Icons.phone_in_talk_rounded,
                          children: [
                            TextFormField(
                              controller: _emergencyNameController,
                              textCapitalization: TextCapitalization.words,
                              decoration: _inputDecoration(
                                label: 'Contact Name (Husband / Family) *',
                                hint: 'e.g., Ahmad Bin Ali',
                                icon: Icons.person_pin_rounded,
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Emergency contact name is required'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _emergencyPhoneController,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(11),
                              ],
                              decoration: _inputDecoration(
                                label: 'Malaysia Phone Number *',
                                hint: 'e.g., 0192345789',
                                icon: Icons.phone_iphone_rounded,
                              ),
                              validator: _validateMalaysiaPhone,
                            ),
                          ],
                        ),

                        // Section 4: Additional Notes
                        _sectionCard(
                          title: 'Additional Notes for Doctor',
                          icon: Icons.edit_note_rounded,
                          children: [
                            TextFormField(
                              controller: _notesController,
                              maxLines: 3,
                              decoration: _inputDecoration(
                                label: 'Notes (Optional)',
                                hint: 'Anything else your doctor or caregiver should know...',
                                icon: Icons.notes_rounded,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 6),

                        // Submit Button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _isGenerating ? null : _handleSubmit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _rosePrimary,
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: _rosePrimary.withValues(alpha: 0.4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: _isGenerating
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_circle_outline_rounded),
                            label: Text(
                              _isGenerating
                                  ? 'Saving...'
                                  : 'Save Health Form',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Fill out later button
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: _fillOutLater,
                            child: const Text(
                              'Fill out later',
                              style: TextStyle(
                                color: _roseDark,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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