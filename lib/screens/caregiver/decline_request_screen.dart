import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';
import '../theme/app_color.dart';
import 'request_declined_screen.dart';

class DeclineRequestScreen extends StatefulWidget {
  /// Optional Supabase row UUID from `public.caregiver_requests`.
  /// When provided, submitting updates the row in Supabase.
  final String? requestId;
  final String requestCode;
  final String customerName;
  final String customerLocation;
  final String serviceDates;
  final String serviceSummary;
  final String proposedFee;
  final String activeBookingNote;

  const DeclineRequestScreen({
    super.key,
    this.requestId,
    this.requestCode = 'R-204',
    this.customerName = 'Li Na Lim',
    this.customerLocation = 'SS2, Petaling Jaya',
    this.serviceDates = '1–28 March 2027',
    this.serviceSummary = '28-day live-in care · RM 6,800',
    this.proposedFee = 'RM 6,800 proposed service fee',
    this.activeBookingNote = "Maya Tan's booking B-201 remains accepted.",
  });

  @override
  State<DeclineRequestScreen> createState() => _DeclineRequestScreenState();
}

class _DeclineRequestScreenState extends State<DeclineRequestScreen> {
  final TextEditingController _explanationController = TextEditingController();

  static const List<String> _reasonCategories = [
    'Date conflict / already booked',
    'Location outside service area',
    'Service type not offered',
    'Health or personal reasons',
    'Other',
  ];

  String? _selectedCategory = 'Date conflict / already booked';
  bool _isSubmitting = false;

  String get _firstName {
    final parts = widget.customerName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) return '${parts[0]} ${parts[1]}';
    return parts.first;
  }

  int get _charCount => _explanationController.text.trim().length;

  bool get _isFormValid =>
      _selectedCategory != null &&
      _selectedCategory!.isNotEmpty &&
      _charCount >= 20;

  @override
  void initState() {
    super.initState();
    _explanationController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _explanationController.dispose();
    super.dispose();
  }

  Future<void> _submitDecline() async {
    if (!_isFormValid || _isSubmitting) return;

    final explanation = _explanationController.text.trim();
    final category = _selectedCategory!;
    final now = DateTime.now();

    setState(() => _isSubmitting = true);

    try {
      // Update Supabase if a real database row ID was passed in
      if (widget.requestId != null && widget.requestId!.isNotEmpty) {
        await supabase
            .from('caregiver_requests')
            .update({
              'status': 'declined',
              'decline_reason_category': category,
              'decline_explanation': explanation,
              'declined_at': now.toUtc().toIso8601String(),
            })
            .eq('id', widget.requestId!);
      }

      if (!mounted) return;

      final formattedTime =
          '${now.day} ${_monthName(now.month)} ${now.year} · '
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RequestDeclinedScreen(
            requestId: widget.requestCode,
            customerName: widget.customerName,
            customerLocation: widget.customerLocation,
            serviceDates: widget.serviceSummary,
            proposedFee: widget.proposedFee,
            declinedAtText: formattedTime,
            reasonCategory: category,
            explanation: explanation,
            activeBookingNote: widget.activeBookingNote,
          ),
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColor.primaryPink,
          content: Text('Could not decline request: ${e.message}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColor.primaryPink,
          content: Text('Unexpected error: $e'),
        ),
      );
    }
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.bgColor,
      appBar: AppBar(
        backgroundColor: AppColor.bgColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColor.textPrimary,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        titleSpacing: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CAREGIVER WORKSPACE',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppColor.textSecondary,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Decline request',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColor.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Request summary card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColor.cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColor.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.softPink,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${widget.requestCode} · ${widget.customerName}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColor.primaryPink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.serviceDates,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.serviceSummary,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Section heading
              Text(
                'Let $_firstName know why',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColor.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'A clear, respectful explanation helps the customer find suitable care. Both fields below are required.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColor.textSecondary,
                ),
              ),
              const SizedBox(height: 18),

              // Reason category dropdown
              const Text(
                'Reason category *',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColor.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColor.textSecondary,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColor.cardColor,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColor.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColor.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColor.primaryPink,
                      width: 1.5,
                    ),
                  ),
                ),
                items: _reasonCategories
                    .map(
                      (reason) => DropdownMenuItem(
                        value: reason,
                        child: Text(
                          reason,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColor.textPrimary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedCategory = val),
              ),
              const SizedBox(height: 16),

              // Explanation text field
              const Text(
                'Exact explanation to customer *',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColor.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _explanationController,
                maxLines: 5,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: AppColor.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText:
                      'e.g. I am already booked for live-in care during these dates. Please choose another caregiver.',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: AppColor.textSecondary,
                  ),
                  filled: true,
                  fillColor: AppColor.cardColor,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColor.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColor.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColor.primaryPink,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'This exact explanation will be visible to $_firstName.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColor.textSecondary,
                    ),
                  ),
                  Text(
                    '$_charCount/20 min',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _charCount >= 20
                          ? AppColor.primaryPink
                          : AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Required before you can send info box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColor.cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColor.borderColor),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColor.primaryPink,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Required before you can send',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColor.textPrimary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Select a reason category AND write a specific explanation of at least 20 characters. Blank text, spaces or a category alone cannot be submitted.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: AppColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Live status box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _isFormValid
                      ? AppColor.softPink
                      : AppColor.borderColor.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _isFormValid
                        ? AppColor.primaryPink.withValues(alpha: 0.35)
                        : AppColor.borderColor,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isFormValid
                          ? 'Both required fields are complete'
                          : 'Complete both required fields to continue',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _isFormValid
                            ? AppColor.primaryPink
                            : AppColor.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sending will mark ${widget.requestCode} as declined and notify $_firstName. This request will not reserve any dates.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Send decline button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed:
                      (_isFormValid && !_isSubmitting) ? _submitDecline : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primaryPink,
                    disabledBackgroundColor: AppColor.borderColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Send decline to $_firstName',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),

              // Cancel button
              SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColor.cardColor,
                    foregroundColor: AppColor.textPrimary,
                    side: const BorderSide(color: AppColor.borderColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Cancel - keep request pending',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Footer note
              Text(
                'Declining this request does not cancel other accepted bookings. ${widget.activeBookingNote}',
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: AppColor.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}