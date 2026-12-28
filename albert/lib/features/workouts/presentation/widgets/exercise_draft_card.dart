import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:albert/features/workouts/presentation/widgets/dashed_border_painter.dart';
import 'package:albert/features/workouts/presentation/widgets/exercise_number_input.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ─── Exercise draft card ──────────────────────────────────────────────────────

class ExerciseDraftCard extends StatefulWidget {
  const ExerciseDraftCard({
    super.key,
    required this.index,
    required this.exercise,
    this.isGrouped = false,
    this.isHighlighted = false,
  });

  final int index;
  final Exercise exercise;

  /// When true the card is inside a biset group wrapper — skip its own bottom margin
  /// and use concentric inner radius (10dp inside outer 20dp, 10dp padding).
  final bool isGrouped;
  final bool isHighlighted;

  @override
  State<ExerciseDraftCard> createState() => _ExerciseDraftCardState();
}

class _ExerciseDraftCardState extends State<ExerciseDraftCard> {
  static const Cubic _snappyCurve = Cubic(0.32, 0.72, 0, 1);
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.exercise.name);
  }

  @override
  void didUpdateWidget(covariant ExerciseDraftCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.exercise, widget.exercise) &&
        _nameController.text != widget.exercise.name) {
      _nameController.text = widget.exercise.name;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _handleInstantRemove(BuildContext context, WorkoutsController ctrl) {
    final snapshot = ctrl.removeExerciseFromDraftWithSnapshot(widget.index);
    if (snapshot == null) return;

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final labelName = snapshot.exercise.name.trim().isNotEmpty
        ? snapshot.exercise.name.trim()
        : 'session_exercise_fallback'
            .trParams({'index': '${snapshot.index + 1}'});

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        backgroundColor: AppColors.surfaceElevated(context),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.hairline(context)),
        ),
        content: Text(labelName).body2(color: AppColors.textPrimary(context)),
        action: SnackBarAction(
          label: 'common_undo'.tr,
          textColor: AppColors.accentText(context),
          onPressed: () => ctrl.restoreExerciseToDraft(
            exercise: snapshot.exercise,
            index: snapshot.index,
            bisetLinksSnapshot: snapshot.bisetLinksSnapshot,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = WorkoutsController.to;
    final exercise = widget.exercise;
    final idx = widget.index;
    final cardRadius = widget.isGrouped ? 10.0 : 16.0;
    final fontScale = TextSizeManager.currentSize.scale;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Obx(() {
      final pickingIdx = ctrl.pickingBisetIndex.value;
      final links = ctrl.bisetLinks;

      // ── Derive card state ────────────────────────────────────────────────────
      final isPrimary = pickingIdx == idx;
      final isSecondary = links.containsKey(idx);
      final isPicking = pickingIdx != null;

      final secondaryKey = links.entries
          .where((e) => e.value == idx)
          .map((e) => e.key)
          .firstOrNull;
      final isPrimaryOfLink = secondaryKey != null;

      final isAvailableForPick =
          isPicking && !isPrimary && !isSecondary && !isPrimaryOfLink;

      // ── Link icon tap ────────────────────────────────────────────────────────
      void handleLinkTap() {
        if (isPrimary) {
          ctrl.cancelBisetPicking();
        } else if (isSecondary) {
          ctrl.unlinkBiset(idx);
        } else if (isAvailableForPick) {
          ctrl.linkBiset(idx);
        } else if (isPrimaryOfLink) {
          ctrl.unlinkBiset(secondaryKey);
        } else {
          ctrl.startPickingBiset(idx);
        }
      }

      // ── Visual states ────────────────────────────────────────────────────────
      final linkActive = isPrimary || isSecondary || isPrimaryOfLink;
      final linkIconColor = linkActive
          ? AppColors.accentText(context)
          : AppColors.textMuted(context);

      // ── Card inner content ───────────────────────────────────────────────────
      final content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row: index · name · [link icon] · [trash icon]
          Row(
            children: [
              Text(
                (idx + 1).toString().padLeft(2, '0'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ).subtitle2(
                color: AppColors.accentText(context),
                tabular: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _nameController,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: AppColors.textPrimary(context),
                    fontSize: 16 * fontScale,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'workouts_exercise_hint'.tr,
                    hintStyle: TextStyle(
                      fontFamily: 'Montserrat',
                      color: AppColors.textMuted(context),
                      fontSize: 16 * fontScale,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (val) => exercise.name = val,
                ),
              ),
              // ── Biset link icon (48x48dp hit target) ─────────────────────────
              IconButton(
                onPressed: handleLinkTap,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.link_rounded,
                  size: 20,
                  color: linkIconColor,
                ),
              ),
              // ── Delete icon (48x48dp hit target, instant + 5s Undo) ─────────
              if (ctrl.newRoutineExercises.length > 1)
                IconButton(
                  onPressed: () => _handleInstantRemove(context, ctrl),
                  tooltip: 'workouts_remove_btn'.tr,
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error100,
                    size: 20,
                  ),
                ),
            ],
          ),
          // ── Divider + set/rep/weight inputs ─────────────────────────────────
          Divider(
            color: AppColors.hairline(context),
            height: 16,
            thickness: 1,
          ),
          Row(
            children: [
              ExerciseNumberInput(
                label: 'workouts_sets'.tr,
                initialValue: exercise.sets.toString(),
                onChanged: (val) => exercise.sets = int.tryParse(val) ?? 0,
              ),
              const SizedBox(width: 12),
              ExerciseNumberInput(
                label: 'workouts_reps'.tr,
                initialValue: exercise.reps.toString(),
                onChanged: (val) => exercise.reps = int.tryParse(val) ?? 0,
              ),
              const SizedBox(width: 12),
              ExerciseNumberInput(
                label: Get.isRegistered<ProfileController>()
                    ? ProfileController.to.weightUnitDisplay
                    : 'kg',
                initialValue: exercise.kg % 1 == 0
                    ? exercise.kg.toInt().toString()
                    : exercise.kg.toString(),
                onChanged: (val) => exercise.kg = double.tryParse(val) ?? 0,
              ),
            ],
          ),
        ],
      );

      // ── Wrap content with the right border style ─────────────────────────────
      Widget card;
      if (isPrimary) {
        card = CustomPaint(
          painter: DashedBorderPainter(
            color: AppColors.primary100,
            radius: cardRadius,
            strokeWidth: 1.5,
            dashLength: 5,
            gapLength: 4,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(cardRadius),
            ),
            child: content,
          ),
        );
      } else if (isAvailableForPick) {
        card = CustomPaint(
          foregroundPainter: DashedBorderPainter(
            color: AppColors.primary100,
            radius: cardRadius,
            strokeWidth: 1.5,
            dashLength: 5,
            gapLength: 4,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(cardRadius),
            ),
            child: content,
          ),
        );
      } else {
        card = AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: _snappyCurve,
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(cardRadius),
            border: widget.isHighlighted
                ? Border.all(color: AppColors.primary100, width: 1.5)
                : Border.all(color: AppColors.hairline(context), width: 1),
          ),
          child: content,
        );
      }

      if (isAvailableForPick) {
        card = GestureDetector(
          onTap: () => ctrl.linkBiset(idx),
          behavior: HitTestBehavior.opaque,
          child: card,
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          card,
          if (!widget.isGrouped) const SizedBox(height: 16),
        ],
      );
    });
  }
}
