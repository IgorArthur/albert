import 'package:albert/features/login/presentation/getx/login_controller.dart';
import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/tour/presentation/controllers/app_tour_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:albert/features/profile/presentation/widgets/profile_avatar_picker.dart';
import 'package:albert/features/profile/presentation/widgets/profile_font_size_picker.dart';
import 'package:albert/features/profile/presentation/widgets/profile_language_selector.dart';
import 'package:albert/features/profile/presentation/widgets/profile_section_card.dart';
import 'package:albert/features/profile/presentation/widgets/profile_summary_card.dart';
import 'package:albert/features/profile/presentation/widgets/profile_text_field.dart';
import 'package:albert/features/profile/presentation/widgets/profile_unit_toggle.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const Cubic _snappyCurve = Cubic(0.32, 0.72, 0.0, 1.0);

  int _activeTab = 0; // 0: Body, 1: Account, 2: Settings

  @override
  Widget build(BuildContext context) {
    final c = ProfileController.to;
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: refreshAppData,
        color: AppColors.primary100,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            20.0,
            topPadding + 24.0,
            20.0,
            bottomPadding + 24.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Page Header ──────────────────────────────────────────────
              Text('profile_overline'.tr)
                  .overline(color: AppColors.textMuted(context)),
              const SizedBox(height: 6),
              Text('profile_title'.tr)
                  .display(color: AppColors.textPrimary(context)),
              const SizedBox(height: 6),
              Text('profile_subtitle'.tr)
                  .body1(color: AppColors.textMuted(context)),
              const SizedBox(height: 28),

              // ── Summary Card ─────────────────────────────────────────────
              const ProfileSummaryCard(),
              const SizedBox(height: 20),

              // ── Segmented Tab Bar (neutral elevated pill, concentric r=10 inside r=16, pad=6)
              _buildTabBar(context, disableAnimations: disableAnimations),

              // ── Tab Contents (no banned Curves.easeIn) ───────────────────
              AnimatedSwitcher(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 140),
                switchInCurve: _snappyCurve,
                switchOutCurve: _snappyCurve,
                child: _activeTab == 0
                    ? _buildBodyTab(c, context)
                    : _activeTab == 1
                        ? _buildAccountTab(c, context)
                        : _buildSettingsTab(c, context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar(
    BuildContext context, {
    required bool disableAnimations,
  }) {
    final labels = [
      'profile_tab_body'.tr,
      'profile_tab_account'.tr,
      'profile_tab_settings'.tr,
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline(context)),
      ),
      padding: const EdgeInsets.all(6),
      child: Row(
        children: List.generate(labels.length, (index) {
          final isSelected = _activeTab == index;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _activeTab = index),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: AnimatedContainer(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 140),
                  curve: _snappyCurve,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.surfaceElevated(context)
                        : AppColors.transparent,
                    // Concentric inner radius: outer r=16, pad=6 -> inner r=10
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected
                        ? Border.all(color: AppColors.hairline(context))
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[index],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.w600,
                      fontSize: 14 * TextSizeManager.currentSize.scale,
                      height: 1.35,
                      color: isSelected
                          ? AppColors.textPrimary(context)
                          : AppColors.textMuted(context),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBodyTab(ProfileController c, BuildContext context) {
    return Column(
      key: const ValueKey<int>(0),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Measurements Card ────────────────────────────────────────
        ProfileSectionCard(
          icon: Icons.straighten_rounded,
          title: 'profile_body_stats'.tr,
          child: Obx(
            () => Row(
              children: [
                Expanded(
                  child: ProfileTextField(
                    label: c.heightLabel,
                    controller: c.heightController,
                    hint: c.heightHint,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    tabular: true,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ProfileTextField(
                    label: c.weightLabel,
                    controller: c.weightController,
                    hint: c.weightHint,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // ── Birthday Card (Age flattened inline — zero card-in-card) ──
        ProfileSectionCard(
          icon: Icons.cake_outlined,
          title: 'profile_birthday_overline'.tr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('profile_dob_label'.tr).body2Bold(
                color: AppColors.textPrimary(context),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => c.selectBirthday(context),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.inputFill(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.hairline(context)),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Obx(() {
                            final hasBirthday = c.dateOfBirth.value != null;
                            c.language.value;
                            return Text(
                              hasBirthday
                                  ? c.formattedBirthday
                                  : 'profile_dob_placeholder'.tr,
                            ).body1(
                              color: hasBirthday
                                  ? AppColors.textPrimary(context)
                                  : AppColors.textMuted(context),
                              tabular: true,
                            );
                          }),
                        ),
                        Icon(
                          Icons.calendar_today_outlined,
                          color: AppColors.textMuted(context),
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Divider(height: 1, color: AppColors.hairline(context)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('profile_age_label'.tr).body2(
                    color: AppColors.textMuted(context),
                  ),
                  Obx(
                    () => Text(
                      c.age != null ? '${c.age}' : '—',
                    ).subtitle1(
                      color: AppColors.textPrimary(context),
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Save body info button — unified primary CTA with check icon
        _PrimaryButtonWithIcon(
          icon: Icons.check_rounded,
          label: 'profile_save_body_info'.tr,
          onTap: c.saveBodyInfo,
        ),
      ],
    );
  }

  Widget _buildAccountTab(ProfileController c, BuildContext context) {
    return Obx(() {
      final isLoggedIn = c.email.value.isNotEmpty;
      final isEditing = c.isEditingProfile.value;

      return Column(
        key: const ValueKey<int>(1),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Auth card ───────────────────────────────────────────────
          isLoggedIn
              ? _buildConnectedGoogleCard(c, context)
              : _buildSignInCard(context),
          const SizedBox(height: 16),

          // ── Profile info card ────────────────────────────────────────
          ProfileSectionCard(
            icon: Icons.person_outline_rounded,
            title: 'profile_edit_profile'.tr,
            action: isLoggedIn
                ? TextButton.icon(
                    onPressed: () {
                      if (isEditing) {
                        c.saveProfile();
                      } else {
                        c.isEditingProfile.value = true;
                      }
                    },
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.fromLTRB(11, 8, 14, 8),
                      foregroundColor: AppColors.accentText(context),
                    ),
                    icon: Icon(
                      isEditing ? Icons.check_rounded : Icons.edit_outlined,
                      color: AppColors.accentText(context),
                      size: 16,
                    ),
                    label: Text(
                      isEditing ? 'profile_save'.tr : 'profile_edit'.tr,
                    ).body2Bold(color: AppColors.accentText(context)),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isLoggedIn) ...[
                  Text('profile_google_autofill'.tr).caption(
                    color: AppColors.textMuted(context),
                  ),
                  const SizedBox(height: 16),
                ],
                ProfileTextField(
                  label: 'profile_name'.tr,
                  controller: c.nameController,
                  hint: 'profile_name_hint'.tr,
                  enabled: !isLoggedIn || isEditing,
                ),
                const SizedBox(height: 20),
                Text('profile_avatar'.tr).body2Bold(
                  color: (!isLoggedIn || isEditing)
                      ? AppColors.textPrimary(context)
                      : AppColors.textMuted(context),
                ),
                const SizedBox(height: 12),
                Opacity(
                  opacity: (!isLoggedIn || isEditing) ? 1.0 : 0.5,
                  child: AbsorbPointer(
                    absorbing: isLoggedIn && !isEditing,
                    child: const ProfileAvatarPicker(),
                  ),
                ),
                if (!isLoggedIn) ...[
                  const SizedBox(height: 20),
                  _PrimaryButton(
                    label: 'profile_save_profile'.tr,
                    onTap: c.saveProfile,
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    });
  }

  Widget _buildConnectedGoogleCard(ProfileController c, BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.hairline(context)),
      ),
      child: Row(
        children: [
          const _GoogleLogo(size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'profile_connected_google'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ).body2Bold(color: AppColors.textPrimary(context)),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.statusSuccessText(context)
                            .withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check_rounded,
                        color: AppColors.statusSuccessText(context),
                        size: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text('profile_syncs_auto'.tr).caption(
                  color: AppColors.textMuted(context),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => c.confirmSignOut(context),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.fromLTRB(11, 8, 14, 8),
              foregroundColor: AppColors.textMuted(context),
            ),
            icon: Icon(
              Icons.logout_rounded,
              color: AppColors.textMuted(context),
              size: 16,
            ),
            label: Text('profile_sign_out'.tr).captionBold(
              color: AppColors.textMuted(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignInCard(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.hairline(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('profile_signin_autosync'.tr)
              .body1Bold(color: AppColors.textPrimary(context)),
          const SizedBox(height: 4),
          Text('profile_signin_autosync_sub'.tr)
              .caption(color: AppColors.textMuted(context)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => LoginController.to.continueWithGoogle(context),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isDark ? AppColors.surfaceLight : const Color(0xFF171514),
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.fromLTRB(17, 13, 20, 13),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _GoogleLogo(size: 18),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'login_continue_google'.tr,
                    textAlign: TextAlign.center,
                  ).body2Bold(color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab(ProfileController c, BuildContext context) {
    return Column(
      key: const ValueKey<int>(2),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Preferences Card ─────────────────────────────────────────
        ProfileSectionCard(
          icon: Icons.tune_rounded,
          title: 'profile_preferences_overline'.tr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('profile_units_label'.tr)
                  .body2Bold(color: AppColors.textPrimary(context)),
              const SizedBox(height: 8),
              const ProfileUnitToggle(),
              const SizedBox(height: 20),
              Text('profile_text_size'.tr)
                  .body2Bold(color: AppColors.textPrimary(context)),
              const SizedBox(height: 8),
              const ProfileFontSizePicker(),
              const SizedBox(height: 20),
              Text('profile_language'.tr)
                  .body2Bold(color: AppColors.textPrimary(context)),
              const SizedBox(height: 8),
              const ProfileLanguageSelector(),
              const SizedBox(height: 20),
              Text('profile_app_theme'.tr)
                  .body2Bold(color: AppColors.textPrimary(context)),
              const SizedBox(height: 8),
              _ThemeSegmentedControl(controller: c),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () {
                  context.go(Routes.homePage);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    final rootCtx = rootNavigatorKey.currentContext;
                    if (rootCtx != null &&
                        Get.isRegistered<AppTourController>()) {
                      AppTourController.to.start(rootCtx);
                    }
                  });
                },
                icon: Icon(
                  Icons.explore_outlined,
                  color: AppColors.textPrimary(context),
                  size: 18,
                ),
                label: Text('tour_replay_btn'.tr)
                    .body2Bold(color: AppColors.textPrimary(context)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  padding: const EdgeInsets.fromLTRB(17, 13, 20, 13),
                  side: BorderSide(color: AppColors.hairline(context)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Health & AI Notice Card ───────────────────────────────────
        ProfileSectionCard(
          icon: Icons.health_and_safety_outlined,
          title: 'disclaimer_section_overline'.tr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('disclaimer_settings_summary'.tr)
                  .body2(color: AppColors.textMuted(context)),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => showHealthDisclaimerDialog(context),
                icon: Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.textPrimary(context),
                  size: 18,
                ),
                label: Text('disclaimer_read_btn'.tr)
                    .body2Bold(color: AppColors.textPrimary(context)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  padding: const EdgeInsets.fromLTRB(17, 13, 20, 13),
                  side: BorderSide(color: AppColors.hairline(context)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Danger Zone Card ─────────────────────────────────────────
        ProfileSectionCard(
          icon: Icons.restart_alt_rounded,
          title: 'profile_danger_zone'.tr,
          borderColor: AppColors.error100.withValues(alpha: 0.30),
          titleColor: AppColors.error100,
          iconColor: AppColors.error100,
          iconBgColor: AppColors.error100.withValues(alpha: 0.14),
          child: Obx(() {
            final isSignedIn = c.email.value.isNotEmpty || c.isGoogleSignedIn;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: () => c.confirmReset(context),
                  icon: Icon(
                    Icons.refresh_rounded,
                    color: AppColors.textPrimary(context),
                    size: 18,
                  ),
                  label: Text('profile_reset_settings'.tr)
                      .body2Bold(color: AppColors.textPrimary(context)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    padding: const EdgeInsets.fromLTRB(17, 13, 20, 13),
                    side: BorderSide(color: AppColors.hairline(context)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                if (isSignedIn) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => c.confirmDeleteAccount(context),
                    icon: const Icon(
                      Icons.delete_forever_rounded,
                      color: AppColors.error100,
                      size: 18,
                    ),
                    label: Text('profile_delete_account_btn'.tr)
                        .body2Bold(color: AppColors.error100),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      padding: const EdgeInsets.fromLTRB(17, 13, 20, 13),
                      side: BorderSide(
                        color: AppColors.error100.withValues(alpha: 0.55),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ],
            );
          }),
        ),
      ],
    );
  }
}

// ── Segmented Theme Control ───────────────────────────────────────────────────

class _ThemeSegmentedControl extends StatelessWidget {
  const _ThemeSegmentedControl({required this.controller});

  final ProfileController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final current = controller.appTheme.value;
      final options = [
        ('Light', 'profile_theme_light'.tr, Icons.wb_sunny_outlined),
        ('Dark', 'profile_theme_dark'.tr, Icons.dark_mode_outlined),
        ('System', 'profile_theme_system'.tr, Icons.brightness_auto_outlined),
      ];

      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.trackBg(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline(context)),
        ),
        child: Row(
          children: [
            for (int i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => controller.setAppTheme(options[i].$1),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: current == options[i].$1
                            ? AppColors.surfaceElevated(context)
                            : AppColors.transparent,
                        // Concentric inner radius: outer r=14, pad=4 -> inner r=10
                        borderRadius: BorderRadius.circular(10),
                        border: current == options[i].$1
                            ? Border.all(color: AppColors.hairline(context))
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            options[i].$3,
                            size: 15,
                            color: current == options[i].$1
                                ? AppColors.textPrimary(context)
                                : AppColors.textMuted(context),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              options[i].$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ).captionBold(
                              color: current == options[i].$1
                                  ? AppColors.textPrimary(context)
                                  : AppColors.textMuted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}

// ── Unified Primary Buttons (r=16, optical leading-icon padding) ──────────────

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary100,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: Text(label).body1Bold(color: Colors.white),
      );
}

class _PrimaryButtonWithIcon extends StatelessWidget {
  const _PrimaryButtonWithIcon({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: Colors.white, size: 20),
      label: Text(label).body1Bold(color: Colors.white),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary100,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 52),
        // Optical leading-icon padding (-3px leading vs trailing)
        padding: const EdgeInsets.fromLTRB(17, 14, 20, 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 0,
      ),
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  final double size;
  const _GoogleLogo({this.size = 24.0});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double length = size.width;
    final double arcThickness = length / 4.5;
    final double halfThickness = arcThickness / 2;
    final Rect bounds = Rect.fromLTWH(
      halfThickness,
      halfThickness,
      length - arcThickness,
      length - arcThickness,
    );
    final Offset center = bounds.center;

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = arcThickness
      ..strokeCap = StrokeCap.butt;

    void drawArc(double startAngle, double sweepAngle, Color color) {
      canvas.drawArc(
        bounds,
        startAngle,
        sweepAngle,
        false,
        paint..color = color,
      );
    }

    drawArc(3.5, 1.9, const Color(0xFFEA4335));
    drawArc(2.5, 1.0, const Color(0xFFFBBC05));
    drawArc(0.9, 1.6, const Color(0xFF34A853));
    drawArc(-0.18, 1.1, const Color(0xFF4285F4));

    canvas.drawRect(
      Rect.fromLTRB(
        center.dx,
        center.dy - halfThickness,
        bounds.right + halfThickness - 0.5,
        center.dy + halfThickness,
      ),
      paint
        ..color = const Color(0xFF4285F4)
        ..style = PaintingStyle.fill
        ..strokeWidth = 0,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
