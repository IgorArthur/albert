import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/domain/services/exercise_catalog.dart';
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
  final FocusNode _nameFocusNode = FocusNode();

  String? _selectedMuscleGroup;
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    final resolved = ExerciseCatalog.instance.resolveExerciseName(widget.exercise);
    _nameController = TextEditingController(text: resolved);
    _selectedMuscleGroup = widget.exercise.muscleGroup ??
        ExerciseCatalog.instance.byId(widget.exercise.catalogId)?.muscleGroup;
    _nameFocusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (!mounted) return;
    if (_nameFocusNode.hasFocus && !_showSuggestions) {
      setState(() => _showSuggestions = true);
    }
  }

  @override
  void didUpdateWidget(covariant ExerciseDraftCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.exercise, widget.exercise)) {
      final resolved =
          ExerciseCatalog.instance.resolveExerciseName(widget.exercise);
      if (_nameController.text != resolved) {
        _nameController.text = resolved;
      }
      _selectedMuscleGroup = widget.exercise.muscleGroup ??
          ExerciseCatalog.instance.byId(widget.exercise.catalogId)?.muscleGroup;
    }
  }

  @override
  void dispose() {
    _nameFocusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _selectMuscleGroup(String group) {
    setState(() {
      _selectedMuscleGroup = group;
      widget.exercise.muscleGroup = group;
      _showSuggestions = true;
    });
  }

  void _selectCatalogEntry(ExerciseCatalogEntry entry) {
    final localized = entry.localizedName();
    setState(() {
      widget.exercise.catalogId = entry.id;
      widget.exercise.muscleGroup = entry.muscleGroup;
      widget.exercise.name = localized;
      widget.exercise.imageUrl = entry.imageUrl;
      widget.exercise.videoUrl = entry.videoUrl;
      widget.exercise.isCustom = false;
      _selectedMuscleGroup = entry.muscleGroup;
      _nameController.text = localized;
      _showSuggestions = false;
    });
    _nameFocusNode.unfocus();
  }

  void _selectCustomExercise(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      widget.exercise.catalogId = null;
      widget.exercise.muscleGroup = _selectedMuscleGroup;
      widget.exercise.name = trimmed;
      widget.exercise.imageUrl = null;
      widget.exercise.videoUrl = null;
      widget.exercise.isCustom = true;
      _nameController.text = trimmed;
      _showSuggestions = false;
    });
    _nameFocusNode.unfocus();
  }

  void _handleInstantRemove(BuildContext context, WorkoutsController ctrl) {
    final snapshot = ctrl.removeExerciseFromDraftWithSnapshot(widget.index);
    if (snapshot == null) return;

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final resolvedName =
        ExerciseCatalog.instance.resolveExerciseName(snapshot.exercise).trim();
    final labelName = resolvedName.isNotEmpty
        ? resolvedName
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
    final isDark = AppColors.isDark(context);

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

      final activeGroup = _selectedMuscleGroup;
      final query = _nameController.text;
      final trimmedQuery = query.trim();
      final catalog = ExerciseCatalog.instance;
      final suggestions = activeGroup == null
          ? const <ExerciseCatalogEntry>[]
          : catalog.search(muscleGroup: activeGroup, query: query);
      final hasExact = activeGroup != null &&
          catalog.hasExactMatch(muscleGroup: activeGroup, query: query);
      final showCustomAction = trimmedQuery.isNotEmpty && !hasExact;

      // ── Card inner content ───────────────────────────────────────────────────
      final content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row: index · search/name · [clear] · [link icon] · [trash icon]
          Row(
            children: [
              Text(
                (idx + 1).toString().padLeft(2, '0'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ).subtitle2(
                color: AppColors.accentText(context),
                tabular: true,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _nameController,
                  focusNode: _nameFocusNode,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: AppColors.textPrimary(context),
                    fontSize: 16 * fontScale,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    prefixIcon: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 12, 8, 12),
                      child: Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: AppColors.textMuted(context),
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                    suffixIcon: trimmedQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              setState(() {
                                _nameController.clear();
                                exercise.name = '';
                                exercise.catalogId = null;
                                exercise.isCustom = false;
                                _showSuggestions = true;
                              });
                            },
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textMuted(context),
                            ),
                          )
                        : null,
                    hintText: 'workout_search_exercise_hint'.tr,
                    hintStyle: TextStyle(
                      fontFamily: 'Montserrat',
                      color: AppColors.textMuted(context),
                      fontSize: 14 * fontScale,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (val) {
                    setState(() {
                      exercise.name = val;
                      if (exercise.catalogId != null) {
                        exercise.catalogId = null;
                      }
                      exercise.isCustom = false;
                      _showSuggestions = true;
                    });
                  },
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

          // ── Muscle group selector chips (8 canonical groups) ─────────────────
          const SizedBox(height: 6),
          Text('workout_select_muscle_group'.tr)
              .caption(color: AppColors.textMuted(context)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kCanonicalMuscleGroups.map((group) {
              final selected = activeGroup == group;
              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  widthFactor: 1,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _selectMuscleGroup(group),
                      child: AnimatedContainer(
                        duration: disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary100.withValues(alpha: 0.16)
                              : AppColors.surfaceElevated(context),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary100
                                : AppColors.hairline(context),
                          ),
                        ),
                        child: Text('muscle_group_$group'.tr).captionBold(
                          color: selected
                              ? AppColors.accentText(context)
                              : AppColors.textMuted(context),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          // ── Autocomplete results + explicit custom exercise option ────────────
          if (_showSuggestions &&
              (suggestions.isNotEmpty || showCustomAction)) ...[
            const SizedBox(height: 8),
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.hairline(context)),
              ),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 4),
                children: [
                  for (final entry in suggestions.take(6))
                    InkWell(
                      onTap: () => _selectCatalogEntry(entry),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(entry.localizedName()).body2Bold(
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                              if (entry.equipment.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Text(entry.equipment).caption(
                                  color: AppColors.textMuted(context),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (showCustomAction)
                    InkWell(
                      onTap: () => _selectCustomExercise(trimmedQuery),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.add_circle_outline_rounded,
                                size: 18,
                                color: AppColors.accentText(context),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '+ ${'workout_add_custom_exercise'.trParams({'name': trimmedQuery})}',
                                ).body2Bold(
                                  color: AppColors.accentText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],

          // ── Custom exercise inline notice (AC-12) ────────────────────────────
          if (exercise.isCustom) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(13, 10, 16, 10),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF332614)
                    : const Color(0xFFFFF4E5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF8C6226)
                      : const Color(0xFFE0A858),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: isDark
                        ? const Color(0xFFF3B765)
                        : const Color(0xFF8A5200),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('workout_custom_exercise_notice'.tr).caption(
                      color: isDark
                          ? const Color(0xFFF7DFC2)
                          : const Color(0xFF5C3700),
                    ),
                  ),
                ],
              ),
            ),
          ],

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
