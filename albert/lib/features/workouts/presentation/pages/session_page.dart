import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/domain/services/exercise_catalog.dart';
import 'package:albert/features/workouts/presentation/getx/session_controller.dart';
import 'package:albert/features/workouts/presentation/widgets/dashed_border_painter.dart';
import 'package:albert/features/workouts/presentation/widgets/exercise_media_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

const Cubic _kSessionSnappyCurve = Cubic(0.32, 0.72, 0, 1);

class SessionPage extends StatefulWidget {
  const SessionPage({super.key});

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  final ctrl = SessionController.to;

  @override
  void initState() {
    super.initState();
    ctrl.onSessionPageShown();
  }

  @override
  void dispose() {
    ctrl.onSessionPageHidden();
    super.dispose();
  }

  void _handleToggle(int index) {
    HapticFeedback.selectionClick();
    ctrl.toggleExercise(index);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (ctrl.completedCount == 0) {
            ctrl.showDiscardConfirmation(context);
          } else {
            ctrl.showFinishConfirmation(context);
          }
        }
      },
      child: Scaffold(
        body: Obx(() {
          final session = ctrl.activeSession.value;
          if (session == null) return const SizedBox.shrink();

          final exercises = session.exercises;

          return Column(
            children: [
              // ── App bar (quiet Discard escape left · title center · tabular count right) ──
              Padding(
                padding: EdgeInsets.fromLTRB(
                  8,
                  MediaQuery.of(context).padding.top + 8,
                  16,
                  0,
                ),
                child: Row(
                  children: [
                    // Quiet top-bar Discard escape (>= 48x48dp hit target)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 76),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () =>
                              ctrl.showDiscardConfirmation(context),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          child: Text('session_discard'.tr).captionBold(
                            color: AppColors.textMuted(context),
                          ),
                        ),
                      ),
                    ),
                    // Centre: IN SESSION + routine name
                    Expanded(
                      child: Column(
                        children: [
                          Text('session_in_session'.tr)
                              .overline(color: AppColors.accentText(context)),
                          const SizedBox(height: 2),
                          Text(
                            session.routineName,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ).subtitle1(color: AppColors.textPrimary(context)),
                        ],
                      ),
                    ),
                    // Right: tabular completed/total counter
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 76),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          '${ctrl.completedCount}/${ctrl.totalExercises}',
                        ).body2Bold(
                          color: AppColors.textMuted(context),
                          tabular: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Progress bar ─────────────────────────────────────────────
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ctrl.progress,
                    minHeight: 4,
                    backgroundColor: AppColors.trackBg(context),
                    valueColor:
                        const AlwaysStoppedAnimation(AppColors.primary100),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Exercise list ─────────────────────────────────────────────
              Expanded(
                child: Builder(
                  builder: (context) {
                    final seen = <int>{};
                    final blocks = <List<int>>[];
                    for (var i = 0; i < exercises.length; i++) {
                      if (seen.contains(i)) continue;
                      final group = ctrl.groupOf(i);
                      seen.addAll(group);
                      blocks.add(group);
                    }

                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      itemCount: blocks.length,
                      itemBuilder: (context, b) {
                        final group = blocks[b];

                        return Obx(() {
                          final done =
                              ctrl.completedIndices.contains(group.first);

                          if (group.length == 1) {
                            final i = group.first;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _ExerciseCard(
                                index: i,
                                exercise: exercises[i],
                                done: done,
                                onTap: () => _handleToggle(i),
                              ),
                            );
                          }

                          // ── Biset group: outer r=22, pad=10 -> concentric inner r=11 ──
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: CustomPaint(
                              painter: DashedBorderPainter(
                                color: done
                                    ? AppColors.primary100
                                        .withValues(alpha: 0.6)
                                    : (isDark
                                        ? Colors.grey.shade600
                                        : Colors.grey.shade400),
                                radius: 22,
                                strokeWidth: 1.2,
                                dashLength: 6,
                                gapLength: 4,
                              ),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _handleToggle(group.first),
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      // Header: localized Biset badge + single group check
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          4,
                                          0,
                                          10,
                                          8,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.link_rounded,
                                              size: 14,
                                              color: AppColors.accentText(
                                                context,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text('biset_badge'.tr)
                                                  .overline(
                                                color: AppColors.accentText(
                                                  context,
                                                ),
                                              ),
                                            ),
                                            _CheckCircle(done: done),
                                          ],
                                        ),
                                      ),
                                      for (var k = 0;
                                          k < group.length;
                                          k++) ...[
                                        if (k > 0) const SizedBox(height: 8),
                                        _ExerciseCard(
                                          index: group[k],
                                          exercise: exercises[group[k]],
                                          done: done,
                                          showCheck: false,
                                          isGrouped: true,
                                          onTap: () => _handleToggle(group[k]),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        });
                      },
                    );
                  },
                ),
              ),

              // ── Live Tabular Timer & Finish Session CTA ──────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(
                  32,
                  12,
                  32,
                  MediaQuery.of(context).padding.bottom + 16,
                ),
                child: Column(
                  children: [
                    // Live ticking timer with FontFeature.tabularFigures() (zero jitter!)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated(context),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.hairline(context),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            color: AppColors.accentText(context),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            ctrl.elapsedFormatted,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ).subtitle2(
                            color: AppColors.accentText(context),
                            tabular: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Bottom CTA strictly for finishing session
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => ctrl.showFinishConfirmation(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary100,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size.fromHeight(52),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        child: Text('session_finish'.tr)
                            .body1Bold(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ─── Exercise card (info + checkbox) ─────────────────────────────────────────

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    required this.index,
    required this.exercise,
    required this.done,
    required this.onTap,
    this.showCheck = true,
    this.isGrouped = false,
  });

  final int index;
  final Exercise exercise;
  final bool done;
  final VoidCallback onTap;

  /// False inside a biset group, which shows one shared check instead.
  final bool showCheck;

  /// True inside a biset wrapper (outer r=22, pad=10 -> concentric inner r=11).
  final bool isGrouped;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final radius = isGrouped ? 11.0 : 18.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 140),
        curve: _kSessionSnappyCurve,
        padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
        decoration: BoxDecoration(
          color: done
              ? AppColors.surfaceElevated(context)
              : AppColors.cardSurface(context),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: done
                ? AppColors.primary100.withValues(alpha: 0.45)
                : AppColors.hairline(context),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: _ExerciseInfo(
                index: index,
                exercise: exercise,
                done: done,
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: () => showExerciseMediaSheet(context, exercise),
              tooltip: 'workout_media_btn_tooltip'.tr,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.play_circle_outline_rounded,
                size: 22,
                color: exercise.isCustom
                    ? AppColors.textMuted(context).withValues(alpha: 0.45)
                    : AppColors.accentText(context),
              ),
            ),
            if (showCheck) ...[
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: _CheckCircle(done: done),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Check circle ─────────────────────────────────────────────────────────────

class _CheckCircle extends StatelessWidget {
  const _CheckCircle({required this.done});
  final bool done;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return AnimatedContainer(
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 140),
      curve: _kSessionSnappyCurve,
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.primary100 : Colors.transparent,
        border: Border.all(
          color: done ? AppColors.primary100 : AppColors.textMuted(context),
          width: 2,
        ),
      ),
      child: done
          ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
          : null,
    );
  }
}

// ─── Exercise info (tabular index + name + baseline number/unit chips) ───────

class _ExerciseInfo extends StatelessWidget {
  const _ExerciseInfo({
    required this.index,
    required this.exercise,
    required this.done,
  });

  final int index;
  final Exercise exercise;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final unit = Get.isRegistered<ProfileController>()
        ? ProfileController.to.weightUnitDisplay.toLowerCase()
        : 'kg';
    final resolvedName =
        ExerciseCatalog.instance.resolveExerciseName(exercise).trim();
    final displayName = resolvedName.isEmpty
        ? 'session_exercise_fallback'.trParams({'index': '${index + 1}'})
        : resolvedName;
    final catalogEntry = ExerciseCatalog.instance.byId(exercise.catalogId);
    final equipmentKey = normalizeEquipmentKey(
      exercise.equipment ?? catalogEntry?.equipment,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text((index + 1).toString().padLeft(2, '0')).captionBold(
              color: done
                  ? AppColors.textMuted(context)
                  : AppColors.accentText(context),
              tabular: true,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                displayName,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  decoration: done
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                  decorationColor: AppColors.textMuted(context),
                ),
              ).subtitle1(
                color: done
                    ? AppColors.textMuted(context)
                    : AppColors.textPrimary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _MetricChip(
              value: '${exercise.sets}',
              unit: 'workouts_sets'.tr.toLowerCase(),
            ),
            _MetricChip(
              value: '${exercise.reps}',
              unit: 'workouts_reps'.tr.toLowerCase(),
            ),
            if (exercise.kg > 0)
              _MetricChip(
                value:
                    '${exercise.kg % 1 == 0 ? exercise.kg.toInt() : exercise.kg}',
                unit: unit,
              ),
            if (equipmentKey.isNotEmpty)
              _EquipmentChip(equipmentKey: equipmentKey),
          ],
        ),
      ],
    );
  }
}

// ─── Equipment badge chip ────────────────────────────────────────────────────

class _EquipmentChip extends StatelessWidget {
  const _EquipmentChip({required this.equipmentKey});

  final String equipmentKey;

  IconData _iconFor(String key) {
    switch (key) {
      case 'bodyweight':
        return Icons.accessibility_new_rounded;
      case 'cable':
        return Icons.linear_scale_rounded;
      case 'machine':
        return Icons.precision_manufacturing_outlined;
      case 'barbell':
      case 'dumbbell':
        return Icons.fitness_center_rounded;
      default:
        return Icons.sports_gymnastics_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.hairline(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _iconFor(equipmentKey),
            size: 13,
            color: AppColors.textMuted(context),
          ),
          const SizedBox(width: 5),
          Text('equipment_$equipmentKey'.tr).caption(
            color: AppColors.textMuted(context),
          ),
        ],
      ),
    );
  }
}

// ─── Baseline-aligned tabular metric chip ────────────────────────────────────

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.value,
    required this.unit,
  });

  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.hairline(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(value).captionBold(
            color: AppColors.textPrimary(context),
            tabular: true,
          ),
          const SizedBox(width: 4),
          Text(unit).caption(
            color: AppColors.textMuted(context),
          ),
        ],
      ),
    );
  }
}
