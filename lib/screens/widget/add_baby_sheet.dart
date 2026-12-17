import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';
import '../theme/app_color.dart';

Future<void> showAddBabySheet(
  BuildContext context, {
  required Future<void> Function() onSaved,
  required void Function(String title, String message) onSuccess,
  required void Function(String title, String message) onError,
}) async {
  final user = supabase.auth.currentUser;
  if (user == null) {
    onError(
      'Sign In Required',
      'Please log in first before adding a baby profile.',
    );
    return;
  }

  final nameController = TextEditingController();
  final dobController = TextEditingController(text: '2026-10-01');
  final weightController = TextEditingController();
  String? selectedGender; // 'male', 'female', or null
  bool isSaving = false;

  const genderOptions = [
    {'value': 'male', 'label': 'Boy', 'icon': Icons.boy_rounded},
    {'value': 'female', 'label': 'Girl', 'icon': Icons.girl_rounded},
  ];

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColor.cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (modalContext) {
      return StatefulBuilder(
        builder: (sheetContext, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 20,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColor.borderColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Add Baby Profile',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Linked to your maternal account for optional tracking.',
                    style: TextStyle(fontSize: 12, color: AppColor.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  _babyField(nameController, "Baby's Name"),
                  const SizedBox(height: 12),
                  _babyField(dobController, 'Date of Birth (YYYY-MM-DD)'),
                  const SizedBox(height: 14),
                  const Text(
                    'Gender (optional)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: genderOptions.map((option) {
                      final value = option['value'] as String;
                      final label = option['label'] as String;
                      final icon = option['icon'] as IconData;
                      final isSelected = selectedGender == value;

                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: value == 'male' ? 8 : 0,
                            left: value == 'female' ? 8 : 0,
                          ),
                          child: ChoiceChip(
                            showCheckmark: false,
                            avatar: Icon(
                              icon,
                              size: 18,
                              color: isSelected
                                  ? Colors.white
                                  : AppColor.primaryPink,
                            ),
                            label: Center(child: Text(label)),
                            selected: isSelected,
                            selectedColor: AppColor.primaryPink,
                            backgroundColor: AppColor.softPink,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : AppColor.primaryPink,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: isSelected
                                    ? AppColor.primaryPink
                                    : AppColor.borderColor,
                              ),
                            ),
                            onSelected: (checked) {
                              setModalState(() {
                                selectedGender = checked ? value : null;
                              });
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  _babyField(
                    weightController,
                    'Birth Weight in kg (optional, e.g. 3.2)',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              final babyName = nameController.text.trim();
                              final dob = dobController.text.trim();
                              final weightText = weightController.text.trim();

                              if (babyName.isEmpty || dob.isEmpty) {
                                onError(
                                  'Missing Details',
                                  "Please enter both baby's name and date of birth.",
                                );
                                return;
                              }

                              double? parsedWeight;
                              if (weightText.isNotEmpty) {
                                parsedWeight = double.tryParse(weightText);
                                if (parsedWeight == null) {
                                  onError(
                                    'Invalid Weight',
                                    'Please enter a valid number for birth weight (e.g. 3.15).',
                                  );
                                  return;
                                }
                              }

                              setModalState(() => isSaving = true);
                              try {
                                final payload = <String, dynamic>{
                                  'user_id': user.id,
                                  'name': babyName,
                                  'date_of_birth': dob,
                                  if (selectedGender != null)
                                    'gender': selectedGender,
                                  if (parsedWeight != null)
                                    'birth_weight_kg': parsedWeight,
                                };

                                await supabase.from('babies').insert(payload);
                                await onSaved();
                                if (!modalContext.mounted) return;
                                Navigator.pop(modalContext);
                                onSuccess(
                                  'Baby Profile Saved!',
                                  '$babyName has been added to your account.',
                                );
                              } on PostgrestException catch (e) {
                                setModalState(() => isSaving = false);
                                onError('Could Not Save Baby', e.message);
                              } catch (e) {
                                setModalState(() => isSaving = false);
                                onError('Unexpected Error', '$e');
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primaryPink,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Save Baby Profile',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _babyField(
  TextEditingController controller,
  String label, {
  TextInputType? keyboardType,
}) {
  return TextField(
    controller: controller,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColor.bgColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColor.borderColor),
      ),
    ),
  );
}