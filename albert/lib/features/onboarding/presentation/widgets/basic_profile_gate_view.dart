import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';

/// Automatic `DD/MM/YYYY` or `MM/DD/YYYY` date mask formatter.
/// Strips non-digits, caps at 8 digits, and inserts `/` separators automatically.
class BirthdateMaskFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final clipped = digits.length > 8 ? digits.substring(0, 8) : digits;

    final buffer = StringBuffer();
    for (var i = 0; i < clipped.length; i++) {
      if (i == 2 || i == 4) buffer.write('/');
      buffer.write(clipped[i]);
    }
    final formatted = buffer.toString();

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class BasicProfileGateView extends StatefulWidget {
  const BasicProfileGateView({super.key, required this.controller});

  final OnboardingController controller;

  @override
  State<BasicProfileGateView> createState() => _BasicProfileGateViewState();
}

class _BasicProfileGateViewState extends State<BasicProfileGateView> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _birthdateCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _weightCtrl;

  late final bool _hasPrefilledGoogleName;
  bool _editingPrefilledName = false;
  late final bool _showBirthdate;
  late final bool _showHeight;
  late final bool _showWeight;

  DateTime? _parsedBirthdate;
  double? _canonicalHeightCm;
  double? _canonicalWeightKg;

  String? _nameError;
  String? _birthdateError;
  String? _heightError;
  String? _weightError;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final p = Get.isRegistered<ProfileController>() ? ProfileController.to : null;
    final initialName = (p != null && p.hasValidName) ? p.displayName.value : '';
    _hasPrefilledGoogleName =
        initialName.isNotEmpty && (p?.email.value.trim().isNotEmpty ?? false);
    _nameCtrl = TextEditingController(text: initialName);

    _parsedBirthdate = p?.dateOfBirth.value;
    _showBirthdate = _parsedBirthdate == null;
    _birthdateCtrl = TextEditingController(
      text: _parsedBirthdate != null
          ? ProfileController.formatDateForLanguage(
              _parsedBirthdate!,
              _langCode,
            )
          : '',
    );

    final existingHeight = p?.heightCm.value ?? 0.0;
    _showHeight = existingHeight <= 0;
    _canonicalHeightCm = existingHeight > 0 ? existingHeight : null;
    _heightCtrl = TextEditingController();

    final existingWeight = p?.weightKg.value ?? 0.0;
    _showWeight = existingWeight <= 0;
    _canonicalWeightKg = existingWeight > 0 ? existingWeight : null;
    _weightCtrl = TextEditingController();
  }

  String get _langCode {
    if (Get.isRegistered<ProfileController>()) {
      return ProfileController.to.language.value;
    }
    return (Get.locale?.languageCode ?? 'pt') == 'en' ? 'en' : 'pt';
  }

  bool get _isMetric =>
      Get.isRegistered<ProfileController>()
          ? ProfileController.to.isMetric.value
          : true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _birthdateCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  DateTime? _parseLocalizedDate(String raw) {
    final clean = raw.trim();
    final parts = clean.split(RegExp(r'[/\-.]'));
    if (parts.length != 3) return null;
    final p0 = int.tryParse(parts[0]);
    final p1 = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (p0 == null || p1 == null || year == null || parts[2].length != 4) {
      return null;
    }
    final isPt = _langCode == 'pt';
    final day = isPt ? p0 : p1;
    final month = isPt ? p1 : p0;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final dt = DateTime(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) return null;
    return dt;
  }

  bool _isPlausibleBirthdate(DateTime dob) {
    final now = DateTime.now();
    if (!dob.isBefore(DateTime(now.year, now.month, now.day))) return false;
    int age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age >= 12 && age <= 110;
  }

  void _onToggleUnit(bool metric) {
    if (!Get.isRegistered<ProfileController>()) return;
    final p = ProfileController.to;
    if (p.isMetric.value == metric) return;

    p.isMetric.value = metric;
    if (_canonicalHeightCm != null && _canonicalHeightCm! > 0) {
      final display = metric
          ? _canonicalHeightCm!
          : (_canonicalHeightCm! / ProfileController.cmPerInch);
      _heightCtrl.text = ProfileController.formatMeasurement(display);
    }
    if (_canonicalWeightKg != null && _canonicalWeightKg! > 0) {
      final display = metric
          ? _canonicalWeightKg!
          : (_canonicalWeightKg! * ProfileController.lbPerKg);
      _weightCtrl.text = ProfileController.formatMeasurement(display);
    }
    setState(() {
      if (_submitted) _validateAll();
    });
  }

  void _onHeightChanged(String val) {
    final parsed = double.tryParse(val.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      _canonicalHeightCm = null;
    } else {
      _canonicalHeightCm =
          _isMetric ? parsed : (parsed * ProfileController.cmPerInch);
    }
    if (_submitted) setState(() => _validateAll());
  }

  void _onWeightChanged(String val) {
    final parsed = double.tryParse(val.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      _canonicalWeightKg = null;
    } else {
      _canonicalWeightKg =
          _isMetric ? parsed : (parsed / ProfileController.lbPerKg);
    }
    if (_submitted) setState(() => _validateAll());
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final maxDob = DateTime(now.year - 12, now.month, now.day);
    final initialCandidate = _parsedBirthdate ?? DateTime(now.year - 25, 1, 1);
    final initial = initialCandidate.isAfter(maxDob) ? maxDob : initialCandidate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 110, 1, 1),
      lastDate: maxDob,
    );
    if (picked != null && mounted) {
      setState(() {
        _parsedBirthdate = picked;
        _birthdateCtrl.text =
            ProfileController.formatDateForLanguage(picked, _langCode);
        if (_submitted) _validateAll();
      });
    }
  }

  bool _validateAll() {
    final name = _nameCtrl.text.trim();
    _nameError = name.isEmpty ? 'onboarding_error_name'.tr : null;

    if (_showBirthdate) {
      final dob = _parseLocalizedDate(_birthdateCtrl.text);
      _parsedBirthdate = dob;
      _birthdateError = (dob == null || !_isPlausibleBirthdate(dob))
          ? 'onboarding_error_birthdate'.tr
          : null;
    } else {
      _birthdateError = null;
    }

    if (_showHeight && _heightCtrl.text.trim().isNotEmpty) {
      final h = _canonicalHeightCm;
      _heightError = (h == null || h < 50 || h > 260)
          ? 'onboarding_error_height'.tr
          : null;
    } else {
      _heightError = null;
    }

    if (_showWeight && _weightCtrl.text.trim().isNotEmpty) {
      final w = _canonicalWeightKg;
      _weightError = (w == null || w < 20 || w > 350)
          ? 'onboarding_error_weight'.tr
          : null;
    } else {
      _weightError = null;
    }

    return _nameError == null &&
        _birthdateError == null &&
        _heightError == null &&
        _weightError == null;
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (!_validateAll()) {
      setState(() {});
      return;
    }

    final p = Get.isRegistered<ProfileController>() ? ProfileController.to : null;
    final dob = _parsedBirthdate ?? p?.dateOfBirth.value;
    final h = _canonicalHeightCm ?? p?.heightCm.value ?? 0.0;
    final w = _canonicalWeightKg ?? p?.weightKg.value ?? 0.0;

    if (p != null && dob != null) {
      await p.saveBasicProfile(
        name: _nameCtrl.text.trim(),
        birthdate: dob,
        heightCmVal: h,
        weightKgVal: w,
      );
    }

    widget.controller.proceedFromBasicProfile();
  }

  @override
  Widget build(BuildContext context) {
    final p = Get.isRegistered<ProfileController>() ? ProfileController.to : null;
    final emailCaption = p?.email.value.trim() ?? '';
    final fontScale = TextSizeManager.currentSize.scale;

    return Column(
      children: [
        // Top bar with Back + Progress bar
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 20, 8),
          child: Row(
            children: [
              IconButton(
                onPressed: widget.controller.backToWelcome,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.textPrimary(context),
                  size: 20,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: 0.33,
                    minHeight: 5,
                    backgroundColor: AppColors.trackBg(context),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary100,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('onboarding_profile_title'.tr)
                    .headline(color: AppColors.textPrimary(context)),
                const SizedBox(height: 6),
                Text(
                  _hasPrefilledGoogleName
                      ? 'onboarding_profile_subtitle_google'.tr
                      : 'onboarding_profile_subtitle'.tr,
                ).body2(color: AppColors.textMuted(context)),
                const SizedBox(height: 20),

                // Google prefilled identity summary card OR editable Name input
                if (_hasPrefilledGoogleName && !_editingPrefilledName) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.hairline(context)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.primary100.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.person_rounded,
                            size: 18,
                            color: AppColors.accentText(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_nameCtrl.text.trim()).body2Bold(
                                color: AppColors.textPrimary(context),
                              ),
                              if (emailCaption.isNotEmpty)
                                Text(emailCaption).caption(
                                  color: AppColors.textMuted(context),
                                ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              setState(() => _editingPrefilledName = true),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 44),
                            foregroundColor: AppColors.accentText(context),
                          ),
                          child: Text('onboarding_edit_name'.tr).captionBold(
                            color: AppColors.accentText(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  _FieldLabel(text: 'onboarding_field_name'.tr),
                  const SizedBox(height: 6),
                  _InputBox(
                    hasError: _nameError != null,
                    child: TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 16 * fontScale,
                        color: AppColors.textPrimary(context),
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'onboarding_field_name'.tr,
                        hintStyle: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 16 * fontScale,
                          color: AppColors.textMuted(context),
                        ),
                      ),
                      onChanged: (_) {
                        if (_submitted) setState(() => _validateAll());
                      },
                    ),
                  ),
                  if (_nameError != null) _FieldError(text: _nameError!),
                ],

                if (_showBirthdate) ...[
                  const SizedBox(height: 20),
                  _FieldLabel(text: 'onboarding_field_birthdate'.tr),
                  const SizedBox(height: 6),
                  _InputBox(
                    hasError: _birthdateError != null,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _birthdateCtrl,
                            keyboardType: TextInputType.number,
                            autofillHints: const [AutofillHints.birthday],
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              BirthdateMaskFormatter(),
                            ],
                            maxLength: 10,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 16 * fontScale,
                              fontFeatures: const [FontFeature.tabularFigures()],
                              color: AppColors.textPrimary(context),
                            ),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              counterText: '',
                              hintText: 'onboarding_birthdate_hint'.tr,
                              hintStyle: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 16 * fontScale,
                                color: AppColors.textMuted(context),
                              ),
                            ),
                            onChanged: (_) {
                              if (_submitted) setState(() => _validateAll());
                            },
                          ),
                        ),
                        IconButton(
                          onPressed: _pickDate,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: Icon(
                            Icons.calendar_today_rounded,
                            size: 18,
                            color: AppColors.textMuted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_birthdateError != null)
                    _FieldError(text: _birthdateError!),
                ],

                if (_showHeight || _showWeight) ...[
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          _showHeight && _showWeight
                              ? '${'onboarding_field_height'.tr} · ${'onboarding_field_weight'.tr}'
                              : (_showHeight
                                  ? 'onboarding_field_height'.tr
                                  : 'onboarding_field_weight'.tr),
                        ).captionBold(color: AppColors.textMuted(context)),
                      ),
                      const SizedBox(width: 12),
                      Obx(() {
                        final metric = Get.isRegistered<ProfileController>()
                            ? ProfileController.to.isMetric.value
                            : true;
                        return _UnitSegmentToggle(
                          isMetric: metric,
                          onChanged: _onToggleUnit,
                        );
                      }),
                    ],
                  ),
                ],

                if (_showHeight) ...[
                  const SizedBox(height: 12),
                  _FieldLabel(text: 'onboarding_field_height_optional'.tr),
                  const SizedBox(height: 6),
                  Obx(() {
                    final metric = Get.isRegistered<ProfileController>()
                        ? ProfileController.to.isMetric.value
                        : true;
                    return _InputBox(
                      hasError: _heightError != null,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _heightCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 16 * fontScale,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: AppColors.textPrimary(context),
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                              ),
                              onChanged: _onHeightChanged,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(metric ? 'cm' : 'in').body2Bold(
                            color: AppColors.textMuted(context),
                          ),
                        ],
                      ),
                    );
                  }),
                  if (_heightError != null) _FieldError(text: _heightError!),
                ],

                if (_showWeight) ...[
                  const SizedBox(height: 20),
                  _FieldLabel(text: 'onboarding_field_weight_optional'.tr),
                  const SizedBox(height: 6),
                  Obx(() {
                    final metric = Get.isRegistered<ProfileController>()
                        ? ProfileController.to.isMetric.value
                        : true;
                    return _InputBox(
                      hasError: _weightError != null,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _weightCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 16 * fontScale,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: AppColors.textPrimary(context),
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                              ),
                              onChanged: _onWeightChanged,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(metric ? 'kg' : 'lb').body2Bold(
                            color: AppColors.textMuted(context),
                          ),
                        ],
                      ),
                    );
                  }),
                  if (_weightError != null) _FieldError(text: _weightError!),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary100,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text('onboarding_continue_cta'.tr)
                  .body1Bold(color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text).captionBold(color: AppColors.textPrimary(context));
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(text).caption(color: AppColors.error100),
    );
  }
}

class _InputBox extends StatelessWidget {
  const _InputBox({required this.child, this.hasError = false});

  final Widget child;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasError ? AppColors.error100 : AppColors.hairline(context),
          width: hasError ? 1.5 : 1,
        ),
      ),
      child: child,
    );
  }
}

class _UnitSegmentToggle extends StatelessWidget {
  const _UnitSegmentToggle({
    required this.isMetric,
    required this.onChanged,
  });

  final bool isMetric;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegmentItem(
            label: 'onboarding_units_metric'.tr,
            selected: isMetric,
            onTap: () => onChanged(true),
          ),
          const SizedBox(width: 4),
          _SegmentItem(
            label: 'onboarding_units_imperial'.tr,
            selected: !isMetric,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary100.withValues(alpha: 0.16)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(label).captionBold(
          color: selected
              ? AppColors.accentText(context)
              : AppColors.textMuted(context),
        ),
      ),
    );
  }
}
