import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/progress/presentation/getx/progress_controller.dart';
import 'package:albert/features/progress/presentation/widgets/month_range_picker_dialog.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/utils.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:albert/features/workouts/domain/services/exercise_catalog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  static const Cubic _barCurve = Cubic(0.32, 0.72, 0.0, 1.0);

  @override
  void initState() {
    super.initState();
    Get.put(ProgressController());
  }

  @override
  Widget build(BuildContext context) {
    final controller = ProgressController.to;
    final topPadding = MediaQuery.of(context).padding.top;
    final isDark = AppColors.isDark(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final chartHeight =
        156.0 * TextSizeManager.currentSize.scale.clamp(1.0, 1.25);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: refreshAppData,
        color: AppColors.primary100,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding:
                  EdgeInsets.fromLTRB(20.0, topPadding + 24.0, 20.0, 20.0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Header
                  Text('progress_overline'.tr).overline(
                    color: AppColors.textMuted(context),
                  ),
                  const SizedBox(height: 6),
                  Text('progress_title'.tr).display(
                    color: AppColors.textPrimary(context),
                  ),
                  const SizedBox(height: 6),
                  Text('progress_subtitle'.tr).body1(
                    color: AppColors.textMuted(context),
                  ),
                  const SizedBox(height: 28),

                  // Lifter Level Card (outer r=24, pad=20 -> inner badge r=14)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.hairline(context)),
                    ),
                    child: Row(
                      children: [
                        // Concentric Level Medallion (r=14 inside r=24, pad=20)
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Obx(
                            () => Text('${controller.level.value}').display(
                              color: Colors.white,
                              tabular: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        // XP Info
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('progress_lifter_level'.tr.toUpperCase())
                                  .overline(
                                color: AppColors.textMuted(context),
                              ),
                              const SizedBox(height: 4),
                              Obx(
                                () => Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text('${controller.currentXp.value}')
                                        .headline(
                                      color: AppColors.textPrimary(context),
                                      tabular: true,
                                    ),
                                    const SizedBox(width: 4),
                                    Text('XP').captionBold(
                                      color: AppColors.textMuted(context),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Real XP Progress Bar
                              Obx(() {
                                final denom = controller.currentXp.value +
                                    controller.xpToNextLevel.value;
                                final xpProgress = denom > 0
                                    ? (controller.currentXp.value / denom)
                                        .clamp(
                                          controller.currentXp.value > 0
                                              ? 0.04
                                              : 0.0,
                                          1.0,
                                        )
                                    : 0.0;
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: xpProgress,
                                    minHeight: 6,
                                    backgroundColor:
                                        AppColors.trackBg(context),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                      AppColors.primary100,
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 8),
                              Obx(
                                () => Text(
                                  'progress_xp_to_next'.trParams({
                                    'xp': '${controller.xpToNextLevel.value}',
                                    'level': '${controller.level.value + 1}',
                                  }),
                                ).caption(
                                  color: AppColors.textMuted(context),
                                  tabular: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2x2 Grid of Stats
                  Row(
                    children: [
                      Expanded(
                        child: Obx(
                          () => _StatCard(
                            icon: Icons.local_fire_department_outlined,
                            value: '${controller.streakDays.value}',
                            unit: 'd',
                            label: 'progress_streak_label'.tr,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Obx(
                          () => _StatCard(
                            icon: Icons.calendar_today_outlined,
                            value: '${controller.totalSessions.value}',
                            label: 'progress_sessions_label'.tr,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Obx(
                          () => _StatCard(
                            icon: Icons.fitness_center_rounded,
                            value: '${controller.totalSets.value}',
                            label: 'progress_total_sets_label'.tr,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Obx(
                          () => _StatCard(
                            icon: Icons.timer_outlined,
                            value: controller.formattedTotalTime,
                            label: 'progress_total_time_label'.tr,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Last 14 days Prägnanz chart container
                  Obx(() {
                    final data = controller.last14DaysData;
                    final maxSets = controller.maxSetsIn14Days;
                    final effectiveMax = maxSets > 0 ? maxSets : 10;
                    final priorBarColor = isDark
                        ? const Color(0xFF4A4745)
                        : const Color(0xFFD5CFC7);

                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.hairline(context)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('progress_last_14_days'.tr).subtitle1(
                                      color: AppColors.textPrimary(context),
                                    ),
                                    const SizedBox(height: 4),
                                    Text('progress_sets_by_day'.tr).caption(
                                      color: AppColors.textMuted(context),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary100
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'progress_sets_count'.trParams({
                                    'count': '${controller.totalSetsIn14Days}',
                                  }),
                                ).captionBold(
                                  color: AppColors.accentText(context),
                                  tabular: true,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // 14 Bars — today isolated in brand accent, prior days calm neutral
                          SizedBox(
                            height: chartHeight,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: List.generate(data.length, (index) {
                                final d = data[index];
                                final ratio =
                                    (d.sets / effectiveMax).clamp(0.0, 1.0);
                                final barHeight = ratio * 88;
                                final isToday = index == data.length - 1;
                                // Show tick label every 3 days anchored on today (indices 1, 4, 7, 10, 13)
                                final showLabel =
                                    (data.length - 1 - index) % 3 == 0;

                                return Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      SizedBox(
                                        height: 20 *
                                            TextSizeManager.currentSize.scale
                                                .clamp(1.0, 1.25),
                                        child: d.sets > 0
                                            ? FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text('${d.sets}')
                                                    .captionBold(
                                                  color: isToday
                                                      ? AppColors.accentText(
                                                          context,
                                                        )
                                                      : AppColors.textMuted(
                                                          context,
                                                        ),
                                                  tabular: true,
                                                ),
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        width: 14,
                                        height: 88,
                                        alignment: Alignment.bottomCenter,
                                        decoration: BoxDecoration(
                                          color: isToday
                                              ? AppColors.primary100
                                                  .withValues(alpha: 0.14)
                                              : AppColors.trackBg(context),
                                          borderRadius:
                                              BorderRadius.circular(7),
                                        ),
                                        child: AnimatedContainer(
                                          duration: disableAnimations
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 240,
                                                ),
                                          curve: _barCurve,
                                          width: 14,
                                          height: d.sets > 0
                                              ? (barHeight < 8 ? 8 : barHeight)
                                              : 0,
                                          decoration: BoxDecoration(
                                            color: isToday
                                                ? AppColors.primary100
                                                : priorBarColor,
                                            borderRadius:
                                                BorderRadius.circular(7),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      SizedBox(
                                        height: 18 *
                                            TextSizeManager.currentSize.scale
                                                .clamp(1.0, 1.25),
                                        child: showLabel
                                            ? OverflowBox(
                                                maxWidth: 44,
                                                child: isToday
                                                    ? Text(
                                                        d.dayLabel,
                                                        softWrap: false,
                                                      ).captionBold(
                                                        color: AppColors
                                                            .accentText(
                                                          context,
                                                        ),
                                                        tabular: true,
                                                      )
                                                    : Text(
                                                        d.dayLabel,
                                                        softWrap: false,
                                                      ).caption(
                                                        color:
                                                            AppColors.textMuted(
                                                          context,
                                                        ),
                                                        tabular: true,
                                                      ),
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 32),

                  // All Sessions Header + Server Loading Indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text('progress_all_sessions'.tr).subtitle1(
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      Obx(() {
                        if (controller.isLoadingSessions.value) {
                          return const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary100,
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Filter Chips Row: 7d, 14d, 28d, Custom (48dp hit target, 44dp minHeight chip)
                  Obx(() {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: '7d',
                            isSelected: controller.selectedFilter.value ==
                                SessionFilterOption.last7Days,
                            onTap: () => controller
                                .setFilter(SessionFilterOption.last7Days),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: '14d',
                            isSelected: controller.selectedFilter.value ==
                                SessionFilterOption.last14Days,
                            onTap: () => controller
                                .setFilter(SessionFilterOption.last14Days),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: '28d',
                            isSelected: controller.selectedFilter.value ==
                                SessionFilterOption.last28Days,
                            onTap: () => controller
                                .setFilter(SessionFilterOption.last28Days),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: controller.customRangeLabel,
                            icon: Icons.calendar_month_outlined,
                            isSelected: controller.selectedFilter.value ==
                                SessionFilterOption.custom,
                            onTap: () async {
                              final picked = await showMonthRangePicker(
                                context: context,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now(),
                                initialDateRange:
                                    controller.customDateRange.value ??
                                        DateTimeRange(
                                          start: DateTime.now().subtract(
                                            const Duration(days: 7),
                                          ),
                                          end: DateTime.now(),
                                        ),
                              );
                              if (picked != null) {
                                controller.setCustomFilter(picked);
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  }),
                ]),
              ),
            ),

            // Sessions List / Actionable 0-Session Empty State
            Obx(() {
              final sessions = controller.sessionsList;
              final hasZeroTotalSessions = controller.totalSessions.value == 0;

              if (sessions.isEmpty) {
                if (hasZeroTotalSessions) {
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20.0, 0, 20.0, 36.0),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(24),
                          border:
                              Border.all(color: AppColors.hairline(context)),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated(context),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.hairline(context),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.fitness_center_rounded,
                                size: 22,
                                color: AppColors.accentText(context),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'progress_empty_title'.tr,
                              textAlign: TextAlign.center,
                            ).subtitle1(
                              color: AppColors.textPrimary(context),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'progress_empty_sub'.tr,
                              textAlign: TextAlign.center,
                            ).body2(
                              color: AppColors.textMuted(context),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () =>
                                    context.go(Routes.workoutsPage),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary100,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(double.infinity, 48),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: Text('progress_empty_cta'.tr).body2Bold(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 16, bottom: 40),
                        child: Column(
                          children: [
                            Icon(
                              Icons.history_toggle_off_rounded,
                              size: 36,
                              color: AppColors.textMuted(context),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'progress_no_sessions'.tr,
                              textAlign: TextAlign.center,
                            ).body2(color: AppColors.textMuted(context)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(20.0, 0, 20.0, 32.0),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _SessionCard(session: sessions[index]),
                    childCount: sessions.length,
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    this.unit,
  });

  final IconData icon;
  final String value;
  final String? unit;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairline(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.accentText(context), size: 20),
          const SizedBox(height: 12),
          if (unit != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ).headline(
                    color: AppColors.textPrimary(context),
                    tabular: true,
                  ),
                ),
                const SizedBox(width: 4),
                Text(unit!).body2Bold(
                  color: AppColors.textMuted(context),
                ),
              ],
            )
          else
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ).headline(
              color: AppColors.textPrimary(context),
              tabular: true,
            ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ).captionBold(
            color: AppColors.textMuted(context),
          ),
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    int sets = 0;
    for (final ex in session.exercises) {
      sets += ex.sets;
    }

    final Duration duration = session.finishedAt != null
        ? session.finishedAt!.difference(session.startedAt)
        : DateTime.now().difference(session.startedAt);

    final int seconds = duration.inSeconds;
    String durationStr = '0s';
    if (seconds > 0) {
      if (seconds < 60) {
        durationStr = '${seconds}s';
      } else if (seconds < 3600) {
        final m = seconds ~/ 60;
        final s = seconds % 60;
        durationStr = s > 0 ? '${m}m ${s}s' : '${m}m';
      } else {
        final h = seconds ~/ 3600;
        final m = (seconds % 3600) ~/ 60;
        durationStr = m > 0 ? '${h}h ${m}m' : '${h}h';
      }
    }

    final date = session.startedAt;
    final langCode = Get.isRegistered<ProfileController>()
        ? ProfileController.to.language.value
        : ((Get.locale?.languageCode ?? 'pt') == 'en' ? 'en' : 'pt');
    final dateStr = ProfileController.formatDateForLanguage(date, langCode);
    final timeStr =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    final statusColor = AppColors.statusSuccessText(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairline(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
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
                        Icons.fitness_center_rounded,
                        color: AppColors.accentText(context),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.routineName.isNotEmpty
                                ? session.routineName
                                : 'progress_session_fallback'.tr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ).body1Bold(
                            color: AppColors.textPrimary(context),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_month_outlined,
                                size: 13,
                                color: AppColors.textMuted(context),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'progress_date_at_time'.trParams({
                                    'date': dateStr,
                                    'time': timeStr,
                                  }),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ).caption(
                                  color: AppColors.textMuted(context),
                                  tabular: true,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (session.finishedAt == null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('progress_active_badge'.tr).captionBold(
                    color: statusColor,
                  ),
                ),
              ],
            ],
          ),
          if (session.exercises.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              session.exercises
                  .map((e) => ExerciseCatalog.instance.resolveExerciseName(e))
                  .where((n) => n.isNotEmpty)
                  .join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ).caption(color: AppColors.textMuted(context)),
          ],
          const SizedBox(height: 14),
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.hairline(context),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SessionStatItem(
                icon: Icons.format_list_bulleted_rounded,
                value: '$sets',
                label: 'progress_card_sets'.tr,
              ),
              _SessionStatItem(
                icon: Icons.timer_outlined,
                value: durationStr,
                label: 'progress_card_time'.tr,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SessionStatItem extends StatelessWidget {
  const _SessionStatItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.accentText(context)),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value).body2Bold(
              color: AppColors.textPrimary(context),
              tabular: true,
            ),
            Text(label).caption(
              color: AppColors.textMuted(context),
            ),
          ],
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final fgColor = isSelected ? Colors.white : AppColors.textPrimary(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary100
                  : AppColors.surfaceElevated(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected
                    ? AppColors.primary100
                    : AppColors.hairline(context),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: fgColor),
                  const SizedBox(width: 6),
                ],
                isSelected
                    ? Text(label).captionBold(
                        color: fgColor,
                        tabular: true,
                      )
                    : Text(label).caption(
                        color: fgColor,
                        tabular: true,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
