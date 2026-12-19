import 'package:albert/features/coach/domain/services/coach_suggest_service.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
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

class _CoachSuggestSheet extends StatelessWidget {
  const _CoachSuggestSheet({required this.hasRoutines});

  final bool hasRoutines;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final options =
        CoachSuggestService.availableOptions(hasRoutines: hasRoutines);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                color: AppColors.neutral60.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary100.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.primary100,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'coach_suggest_sheet_title'.tr,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Montserrat',
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'coach_suggest_sheet_sub'.tr,
                      style: const TextStyle(
                        color: AppColors.neutral60,
                        fontSize: 12.5,
                      ),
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
                    _SuggestOptionTile(
                      meta: _metaFor(options[i], hasRoutines: hasRoutines),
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

  _OptionMeta _metaFor(
    CoachSuggestOption option, {
    required bool hasRoutines,
  }) {
    switch (option) {
      case CoachSuggestOption.nextWorkout:
        return _OptionMeta(
          icon: Icons.bolt_rounded,
          title: hasRoutines
              ? 'coach_suggest_next_title'.tr
              : 'coach_suggest_starter_title'.tr,
          subtitle: hasRoutines
              ? 'coach_suggest_next_sub'.tr
              : 'coach_suggest_starter_sub'.tr,
        );
      case CoachSuggestOption.reviewLibrary:
        return _OptionMeta(
          icon: Icons.library_books_rounded,
          title: 'coach_suggest_library_title'.tr,
          subtitle: 'coach_suggest_library_sub'.tr,
        );
      case CoachSuggestOption.adaptPainOrEquipment:
        return _OptionMeta(
          icon: Icons.healing_rounded,
          title: 'coach_suggest_adapt_title'.tr,
          subtitle: 'coach_suggest_adapt_sub'.tr,
        );
      case CoachSuggestOption.warmUp:
        return _OptionMeta(
          icon: Icons.local_fire_department_rounded,
          title: 'coach_suggest_warmup_title'.tr,
          subtitle: 'coach_suggest_warmup_sub'.tr,
          badge: 'coach_suggest_free_badge'.tr,
        );
    }
  }
}

class _OptionMeta {
  const _OptionMeta({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
}

class _SuggestOptionTile extends StatelessWidget {
  const _SuggestOptionTile({
    required this.meta,
    required this.onTap,
  });

  final _OptionMeta meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tileBg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : Colors.black.withValues(alpha: 0.03);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);

    return Material(
      color: tileBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primary100.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  meta.icon,
                  color: AppColors.primary100,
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
                          child: Text(
                            meta.title,
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                        ),
                        if (meta.badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.primary100.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              meta.badge!,
                              style: const TextStyle(
                                color: AppColors.primary100,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      meta.subtitle,
                      style: const TextStyle(
                        color: AppColors.neutral60,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.neutral60,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
