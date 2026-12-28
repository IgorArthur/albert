import 'package:albert/features/coach/domain/services/coach_suggest_service.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

Future<CoachSuggestOption?> showCoachSuggestSheet(
  BuildContext context, {
  required bool hasRoutines,
}) {
  return showModalBottomSheet<CoachSuggestOption>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CoachSuggestSheet(hasRoutines: hasRoutines),
  );
}

class CoachSuggestOptionMeta {
  const CoachSuggestOptionMeta({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;

  static CoachSuggestOptionMeta forOption(
    CoachSuggestOption option, {
    required bool hasRoutines,
  }) {
    switch (option) {
      case CoachSuggestOption.nextWorkout:
        return CoachSuggestOptionMeta(
          icon: Icons.bolt_rounded,
          title: hasRoutines
              ? 'coach_suggest_next_title'.tr
              : 'coach_suggest_starter_title'.tr,
          subtitle: hasRoutines
              ? 'coach_suggest_next_sub'.tr
              : 'coach_suggest_starter_sub'.tr,
        );
      case CoachSuggestOption.reviewLibrary:
        return CoachSuggestOptionMeta(
          icon: Icons.library_books_rounded,
          title: 'coach_suggest_library_title'.tr,
          subtitle: 'coach_suggest_library_sub'.tr,
        );
      case CoachSuggestOption.adaptPainOrEquipment:
        return CoachSuggestOptionMeta(
          icon: Icons.healing_rounded,
          title: 'coach_suggest_adapt_title'.tr,
          subtitle: 'coach_suggest_adapt_sub'.tr,
        );
      case CoachSuggestOption.warmUp:
        return CoachSuggestOptionMeta(
          icon: Icons.local_fire_department_rounded,
          title: 'coach_suggest_warmup_title'.tr,
          subtitle: 'coach_suggest_warmup_sub'.tr,
          badge: 'coach_suggest_free_badge'.tr,
        );
    }
  }
}

class _CoachSuggestSheet extends StatelessWidget {
  const _CoachSuggestSheet({required this.hasRoutines});

  final bool hasRoutines;

  @override
  Widget build(BuildContext context) {
    final options =
        CoachSuggestService.availableOptions(hasRoutines: hasRoutines);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.hairline(context)),
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textMuted(context).withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary100.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.fitness_center_rounded,
                  color: AppColors.accentText(context),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('coach_suggest_sheet_title'.tr).subtitle1(
                      color: AppColors.textPrimary(context),
                    ),
                    const SizedBox(height: 2),
                    Text('coach_suggest_sheet_sub'.tr).caption(
                      color: AppColors.textMuted(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < options.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    CoachSuggestOptionTile(
                      meta: CoachSuggestOptionMeta.forOption(
                        options[i],
                        hasRoutines: hasRoutines,
                      ),
                      onTap: () => Navigator.of(context).pop(options[i]),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CoachSuggestOptionTile extends StatelessWidget {
  const CoachSuggestOptionTile({
    super.key,
    required this.meta,
    required this.onTap,
  });

  final CoachSuggestOptionMeta meta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final tileBg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : AppColors.surfaceElevated(context);

    return Material(
      color: tileBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.hairline(context)),
            ),
            child: Row(
              children: [
                // Concentric inner tile: outer r=14, pad=12 -> inner r=8
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary100.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    meta.icon,
                    color: AppColors.accentText(context),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(meta.title).body2Bold(
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                          if (meta.badge != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary100
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(meta.badge!).captionBold(
                                color: AppColors.accentText(context),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(meta.subtitle).caption(
                        color: AppColors.textMuted(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted(context),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
