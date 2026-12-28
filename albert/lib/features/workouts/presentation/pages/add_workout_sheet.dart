import 'dart:async';

import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/widgets/tactile_press.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:albert/features/workouts/presentation/widgets/dashed_border_painter.dart';
import 'package:albert/features/workouts/presentation/widgets/exercise_draft_card.dart';
import 'package:albert/features/workouts/presentation/widgets/routine_icon_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class AddWorkoutSheet extends StatefulWidget {
  const AddWorkoutSheet({super.key});

  @override
  State<AddWorkoutSheet> createState() => _AddWorkoutSheetState();
}

class _AddWorkoutSheetState extends State<AddWorkoutSheet> {
  static const Cubic _snappyCurve = Cubic(0.32, 0.72, 0, 1);
  final ScrollController _scrollController = ScrollController();
  int? _highlightedExerciseIndex;
  Timer? _highlightTimer;

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _onAddExercise(BuildContext context, WorkoutsController controller) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    HapticFeedback.lightImpact();
    controller.addExerciseToDraft();
    final newIndex = controller.newRoutineExercises.length - 1;
    _highlightTimer?.cancel();
    setState(() => _highlightedExerciseIndex = newIndex);
    _highlightTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) {
        setState(() => _highlightedExerciseIndex = null);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        final target = _scrollController.position.maxScrollExtent;
        if (disableAnimations) {
          _scrollController.jumpTo(target);
        } else {
          _scrollController.animateTo(
            target,
            duration: const Duration(milliseconds: 220),
            curve: _snappyCurve,
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = WorkoutsController.to;
    final topPadding = MediaQuery.of(context).viewPadding.top;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    final fontScale = TextSizeManager.currentSize.scale;
    final isDark = AppColors.isDark(context);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: Builder(
              builder: (sheetContext) => Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: topPadding > 0 ? topPadding + 16 : 24,
                  bottom: bottomPadding > 0 ? bottomPadding + 16 : 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(controller.sheetTitle).headline(
                            color: AppColors.textPrimary(sheetContext),
                          ),
                        ),
                        TactilePress(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated(sheetContext),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.hairline(sheetContext),
                              ),
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              color: AppColors.textPrimary(sheetContext),
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Scrollable inputs
                    Flexible(
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // NAME
                            Text('workouts_name'.tr).overline(
                              color: AppColors.textMuted(sheetContext),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              alignment: Alignment.centerLeft,
                              decoration: BoxDecoration(
                                color: Theme.of(sheetContext).cardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.hairline(sheetContext),
                                  width: 1,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 2,
                              ),
                              child: TextField(
                                controller: controller.newRoutineNameController,
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  color: AppColors.textPrimary(sheetContext),
                                  fontSize: 16 * fontScale,
                                  fontWeight: FontWeight.w500,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'workouts_name_hint'.tr,
                                  hintStyle: TextStyle(
                                    fontFamily: 'Montserrat',
                                    color: AppColors.textMuted(sheetContext),
                                    fontSize: 16 * fontScale,
                                  ),
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            // ICON
                            Text('workouts_icon'.tr).overline(
                              color: AppColors.textMuted(sheetContext),
                            ),
                            const SizedBox(height: 8),
                            const RoutineIconSelector(),
                            const SizedBox(height: 24),
                            // EXERCISES header (+ Add secondary surface pill, >= 48dp, -3px optical trim)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text('workouts_exercises'.tr).overline(
                                    color: AppColors.textMuted(sheetContext),
                                  ),
                                ),
                                Material(
                                  color: AppColors.surfaceElevated(sheetContext),
                                  borderRadius: BorderRadius.circular(24),
                                  child: InkWell(
                                    onTap: () => _onAddExercise(
                                      sheetContext,
                                      controller,
                                    ),
                                    borderRadius: BorderRadius.circular(24),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(
                                          13,
                                          8,
                                          16,
                                          8,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          border: Border.all(
                                            color:
                                                AppColors.hairline(sheetContext),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.add_rounded,
                                              color: AppColors.accentText(
                                                sheetContext,
                                              ),
                                              size: 18,
                                            ),
                                            const SizedBox(width: 6),
                                            Text('workouts_add'.tr).captionBold(
                                              color: AppColors.accentText(
                                                sheetContext,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // ── Biset banner (dashed, reactive) ──────────────
                            Obx(() {
                              final isPicking =
                                  controller.pickingBisetIndex.value != null;
                              final borderColor = isPicking
                                  ? AppColors.primary100
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.16)
                                      : Colors.black.withValues(alpha: 0.16));
                              final bgColor = isPicking
                                  ? AppColors.primary100.withValues(alpha: 0.08)
                                  : Colors.transparent;

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  CustomPaint(
                                    painter: DashedBorderPainter(
                                      color: borderColor,
                                      radius: 12,
                                      strokeWidth: 1.2,
                                      dashLength: 5,
                                      gapLength: 4,
                                    ),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: isPicking ? 6 : 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: bgColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.link_rounded,
                                            color: isPicking
                                                ? AppColors.accentText(
                                                    sheetContext,
                                                  )
                                                : AppColors.textMuted(
                                                    sheetContext,
                                                  ),
                                            size: 16,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: isPicking
                                                ? Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'biset_pick_title'.tr,
                                                      ).captionBold(
                                                        color: AppColors
                                                            .accentText(
                                                          sheetContext,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        'biset_pick_body'.tr,
                                                      ).caption(
                                                        color:
                                                            AppColors.textMuted(
                                                          sheetContext,
                                                        ),
                                                      ),
                                                    ],
                                                  )
                                                : Text('biset_hint'.tr).caption(
                                                    color: AppColors.textMuted(
                                                      sheetContext,
                                                    ),
                                                  ),
                                          ),
                                          if (isPicking) ...[
                                            const SizedBox(width: 6),
                                            TextButton(
                                              onPressed:
                                                  controller.cancelBisetPicking,
                                              style: TextButton.styleFrom(
                                                minimumSize:
                                                    const Size(48, 48),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                ),
                                              ),
                                              child: Text(
                                                'biset_cancel'.tr,
                                              ).captionBold(
                                                color: AppColors.accentText(
                                                  sheetContext,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              );
                            }),
                            // Exercise cards — biset pairs grouped in a dashed wrapper
                            Obx(() {
                              final exercises = controller.newRoutineExercises;
                              final links = controller.bisetLinks;
                              final secondaryIndices = links.keys.toSet();
                              final primaryToSecondary = <int, int>{
                                for (final e in links.entries) e.value: e.key,
                              };

                              final widgets = <Widget>[];

                              for (var i = 0; i < exercises.length; i++) {
                                if (secondaryIndices.contains(i)) continue;

                                final secondaryIdx = primaryToSecondary[i];
                                final isPaired = secondaryIdx != null &&
                                    secondaryIdx < exercises.length;

                                if (isPaired) {
                                  widgets.add(
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 16),
                                      child: CustomPaint(
                                        painter: DashedBorderPainter(
                                          color: isDark
                                              ? Colors.grey.shade600
                                              : Colors.grey.shade400,
                                          radius: 20,
                                          strokeWidth: 1.2,
                                          dashLength: 6,
                                          gapLength: 4,
                                        ),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.grey
                                                .withValues(alpha: 0.04),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          padding: const EdgeInsets.all(10),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              // Localized Biset badge at top of group
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 4,
                                                  bottom: 8,
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons.link_rounded,
                                                      size: 14,
                                                      color:
                                                          AppColors.accentText(
                                                        sheetContext,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text('biset_badge'.tr)
                                                        .overline(
                                                      color:
                                                          AppColors.accentText(
                                                        sheetContext,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              ExerciseDraftCard(
                                                key: ObjectKey(exercises[i]),
                                                index: i,
                                                exercise: exercises[i],
                                                isGrouped: true,
                                              ),
                                              const SizedBox(height: 8),
                                              ExerciseDraftCard(
                                                key: ObjectKey(
                                                  exercises[secondaryIdx],
                                                ),
                                                index: secondaryIdx,
                                                exercise:
                                                    exercises[secondaryIdx],
                                                isGrouped: true,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                } else {
                                  widgets.add(
                                    ExerciseDraftCard(
                                      key: ObjectKey(exercises[i]),
                                      index: i,
                                      exercise: exercises[i],
                                      isHighlighted:
                                          _highlightedExerciseIndex == i,
                                    ),
                                  );
                                }
                              }

                              return Column(children: widgets);
                            }),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Primary Save CTA (single Von Restorff AppColors.primary100 fill)
                    ElevatedButton(
                      onPressed: () {
                        if (controller.saveRoutine(sheetContext)) {
                          Navigator.of(context).pop();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary100,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        controller.saveButtonLabel,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ).subtitle2(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
