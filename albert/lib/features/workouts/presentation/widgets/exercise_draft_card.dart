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
  String? _selectedEquipment;
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    final resolved = ExerciseCatalog.instance.resolveExerciseName(widget.exercise);
    _nameController = TextEditingController(text: resolved);
    final entry = ExerciseCatalog.instance.byId(widget.exercise.catalogId);
    _selectedMuscleGroup = widget.exercise.muscleGroup ?? entry?.muscleGroup;
    final rawEq = widget.exercise.equipment ?? entry?.equipment;
    final normalizedEq = normalizeEquipmentKey(rawEq);
    _selectedEquipment = normalizedEq.isEmpty ? null : normalizedEq;
    _nameFocusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (!mounted) return;
    setState(() {
      if (_nameFocusNode.hasFocus) {
        _showSuggestions = true;
      }
    });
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
      final entry = ExerciseCatalog.instance.byId(widget.exercise.catalogId);
      _selectedMuscleGroup = widget.exercise.muscleGroup ?? entry?.muscleGroup;
      final rawEq = widget.exercise.equipment ?? entry?.equipment;
      final normalizedEq = normalizeEquipmentKey(rawEq);
      _selectedEquipment = normalizedEq.isEmpty ? null : normalizedEq;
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

  void _selectMuscleGroup(String? group) {
    if (group == null) return;
    setState(() {
      final currentEntry =
          ExerciseCatalog.instance.byId(widget.exercise.catalogId);
      if (currentEntry != null && currentEntry.muscleGroup != group) {
        widget.exercise.catalogId = null;
        widget.exercise.imageUrl = null;
        widget.exercise.videoUrl = null;
      }
      _selectedMuscleGroup = group;
      widget.exercise.muscleGroup = group;
      _showSuggestions = true;
    });
  }

  void _selectEquipment(String? equipment) {
    setState(() {
      final normalized =
          (equipment == null || equipment.isEmpty || equipment == '__none__')
              ? null
              : equipment;
      _selectedEquipment = normalized;
      widget.exercise.equipment = normalized;
      if (_selectedMuscleGroup != null) {
        _showSuggestions = true;
      }
    });
  }

  void _showMediaPreviewSheet(BuildContext context, Exercise exercise) {
    final isDark = AppColors.isDark(context);
    final isCustom = exercise.isCustom;
    final catalogId = exercise.catalogId;
    final entry = ExerciseCatalog.instance.byId(catalogId);
    final resolvedName =
        ExerciseCatalog.instance.resolveExerciseName(exercise).trim();
    final displayTitle = resolvedName.isNotEmpty
        ? resolvedName
        : 'workout_exercise_label'.tr;
    final muscleGroupKey = exercise.muscleGroup ?? entry?.muscleGroup;
    final equipmentKey = normalizeEquipmentKey(
      exercise.equipment ?? entry?.equipment,
    );

    Widget buildNoticeCard(BuildContext sheetCtx, String title, String body) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.surfaceElevated(sheetCtx)
              : AppColors.inputFill(sheetCtx),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isCustom
                  ? Icons.info_outline_rounded
                  : Icons.play_circle_outline_rounded,
              color: AppColors.primary100,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ).subtitle2(
                    color: AppColors.textPrimary(sheetCtx),
                  ),
                  const SizedBox(height: 4),
                  Text(body).body2(
                    color: AppColors.textMuted(sheetCtx),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.hairline(sheetCtx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (!isCustom && catalogId != null && catalogId.isNotEmpty) ...[
                Text(
                  displayTitle,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ).subtitle1(color: AppColors.textPrimary(sheetCtx)),
                if (muscleGroupKey != null || equipmentKey.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (muscleGroupKey != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary100.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('muscle_group_$muscleGroupKey'.tr)
                              .captionBold(
                            color: AppColors.accentText(sheetCtx),
                          ),
                        ),
                      if (equipmentKey.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated(sheetCtx),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('equipment_$equipmentKey'.tr).captionBold(
                            color: AppColors.textMuted(sheetCtx),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.asset(
                      'assets/images/exercises/$catalogId.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => buildNoticeCard(
                        sheetCtx,
                        'workout_media_coming_soon_title'.tr,
                        'workout_media_coming_soon_body'.trParams({
                          'name': displayTitle,
                        }),
                      ),
                    ),
                  ),
                ),
              ] else
                buildNoticeCard(
                  sheetCtx,
                  isCustom
                      ? 'workout_custom_exercise_title'.tr
                      : 'workout_media_coming_soon_title'.tr,
                  isCustom
                      ? 'workout_custom_exercise_notice'.tr
                      : 'workout_media_coming_soon_body'.trParams({
                          'name': displayTitle,
                        }),
                ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.of(sheetCtx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary100,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'tour_btn_done'.tr,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ).body2Bold(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    BuildContext context, {
    required double innerRadius,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? hintText,
    double fontScale = 1.0,
  }) {
    final borderSide = BorderSide(
      color: AppColors.hairline(context),
      width: 1,
    );
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(innerRadius),
      borderSide: borderSide,
    );
    return InputDecoration(
      filled: true,
      fillColor: AppColors.inputFill(context),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      hintText: hintText,
      hintStyle: TextStyle(
        fontFamily: 'Montserrat',
        color: AppColors.textMuted(context),
        fontSize: 14 * fontScale,
      ),
      border: outline,
      enabledBorder: outline,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(innerRadius),
        borderSide: const BorderSide(
          color: AppColors.primary100,
          width: 1.5,
        ),
      ),
    );
  }

  void _selectCatalogEntry(ExerciseCatalogEntry entry) {
    final localized = entry.localizedName();
    final eq = normalizeEquipmentKey(entry.equipment);
    setState(() {
      widget.exercise.catalogId = entry.id;
      widget.exercise.muscleGroup = entry.muscleGroup;
      widget.exercise.equipment = eq.isEmpty ? null : eq;
      widget.exercise.name = localized;
      widget.exercise.imageUrl = entry.imageUrl;
      widget.exercise.videoUrl = entry.videoUrl;
      widget.exercise.isCustom = false;
      _selectedMuscleGroup = entry.muscleGroup;
      _selectedEquipment = eq.isEmpty ? null : eq;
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
      widget.exercise.equipment = _selectedEquipment;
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
    final innerRadius = widget.isGrouped ? 8.0 : 12.0;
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
      final activeEquipment = _selectedEquipment;
      final query = _nameController.text;
      final trimmedQuery = query.trim();
      final catalog = ExerciseCatalog.instance;
      final suggestions = activeGroup == null
          ? const <ExerciseCatalogEntry>[]
          : catalog.search(
              muscleGroup: activeGroup,
              query: query,
              equipment: activeEquipment,
            );
      final hasExact = activeGroup != null &&
          catalog.hasExactMatch(muscleGroup: activeGroup, query: query);
      final showCustomAction = trimmedQuery.isNotEmpty && !hasExact;
      final showSuggestionsPanel =
          _showSuggestions && (suggestions.isNotEmpty || showCustomAction);
      final searchFocused = _nameFocusNode.hasFocus || showSuggestionsPanel;

      // ── Card inner content ───────────────────────────────────────────────────
      final content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: tabular index · Spacer · [media] · [link] · [trash]
          Row(
            children: [
              Text(
                (idx + 1).toString().padLeft(2, '0'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ).subtitle2(
                color: AppColors.accentText(context),
                tabular: true,
              ),
              const Spacer(),
              Transform.translate(
                offset: const Offset(8, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Media demo button (48x48dp hit target) ─────────────────
                    IconButton(
                      onPressed: () => _showMediaPreviewSheet(context, exercise),
                      tooltip: 'workout_media_btn_tooltip'.tr,
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.play_circle_outline_rounded,
                        size: 20,
                        color: exercise.isCustom
                            ? AppColors.textMuted(context).withValues(alpha: 0.45)
                            : AppColors.textMuted(context),
                      ),
                    ),
                    // ── Biset link icon (48x48dp hit target) ───────────────────
                    IconButton(
                      onPressed: handleLinkTap,
                      tooltip: 'biset_badge'.tr,
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.link_rounded,
                        size: 20,
                        color: linkIconColor,
                      ),
                    ),
                    // ── Delete icon (48x48dp hit target, instant + 5s Undo) ───
                    if (ctrl.newRoutineExercises.length > 1) ...[
                      const SizedBox(width: 4),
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
                  ],
                ),
              ),
            ],
          ),

          // ── Step 1: Muscle group dropdown (full width) ───────────────────────
          Text('workout_muscle_group_label'.tr)
              .captionBold(color: AppColors.textMuted(context)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            key: ValueKey('mg_$activeGroup'),
            initialValue: activeGroup,
            isExpanded: true,
            dropdownColor: AppColors.surfaceElevated(context),
            borderRadius: BorderRadius.circular(innerRadius),
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.textMuted(context),
            ),
            style: TextStyle(
              fontFamily: 'Montserrat',
              color: AppColors.textPrimary(context),
              fontSize: 15 * fontScale,
              fontWeight: FontWeight.w500,
            ),
            decoration: _inputDecoration(
              context,
              innerRadius: innerRadius,
              fontScale: fontScale,
            ),
            hint: Text(
              'workout_select_muscle_group'.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: AppColors.textMuted(context),
                fontSize: 14 * fontScale,
              ),
            ),
            items: kCanonicalMuscleGroups.map((group) {
              return DropdownMenuItem<String>(
                value: group,
                child: Text(
                  'muscle_group_$group'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: _selectMuscleGroup,
          ),

          const SizedBox(height: 12),

          // ── Step 2: Optional Equipment dropdown (full width) ─────────────────
          Text('workout_equipment_label'.tr)
              .captionBold(color: AppColors.textMuted(context)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            key: ValueKey('eq_$activeEquipment'),
            initialValue: activeEquipment,
            isExpanded: true,
            dropdownColor: AppColors.surfaceElevated(context),
            borderRadius: BorderRadius.circular(innerRadius),
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.textMuted(context),
            ),
            style: TextStyle(
              fontFamily: 'Montserrat',
              color: AppColors.textPrimary(context),
              fontSize: 15 * fontScale,
              fontWeight: FontWeight.w500,
            ),
            decoration: _inputDecoration(
              context,
              innerRadius: innerRadius,
              fontScale: fontScale,
            ),
            hint: Text(
              'workout_select_equipment'.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Montserrat',
                color: AppColors.textMuted(context),
                fontSize: 14 * fontScale,
              ),
            ),
            items: [
              DropdownMenuItem<String>(
                value: '__none__',
                child: Text(
                  'equipment_none'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: AppColors.textMuted(context),
                  ),
                ),
              ),
              ...kCanonicalEquipment.map((eq) {
                return DropdownMenuItem<String>(
                  value: eq,
                  child: Text(
                    'equipment_$eq'.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }),
            ],
            onChanged: _selectEquipment,
          ),

          const SizedBox(height: 12),

          // ── Step 3: Unified Searchbox + Results Container ────────────────────
          Text('workout_exercise_label'.tr)
              .captionBold(color: AppColors.textMuted(context)),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 160),
            curve: _snappyCurve,
            decoration: BoxDecoration(
              color: AppColors.inputFill(context),
              borderRadius: BorderRadius.circular(innerRadius),
              border: Border.all(
                color: searchFocused
                    ? AppColors.primary100
                    : AppColors.hairline(context),
                width: searchFocused ? 1.5 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameController,
                  focusNode: _nameFocusNode,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: AppColors.textPrimary(context),
                    fontSize: 15 * fontScale,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: AppColors.textMuted(context),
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
                    hintText: activeGroup == null
                        ? 'workout_search_pick_group_hint'.tr
                        : 'workout_search_in_group_hint'.trParams({
                            'group': 'muscle_group_$activeGroup'.tr,
                          }),
                    hintStyle: TextStyle(
                      fontFamily: 'Montserrat',
                      color: AppColors.textMuted(context),
                      fontSize: 14 * fontScale,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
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
                AnimatedSize(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  curve: _snappyCurve,
                  alignment: Alignment.topCenter,
                  child: showSuggestionsPanel
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.hairline(context),
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 240),
                              child: ListView(
                                shrinkWrap: true,
                                primary: false,
                                physics: const ClampingScrollPhysics(),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                children: [
                                  for (final entry in suggestions.take(6))
                                    InkWell(
                                      onTap: () => _selectCatalogEntry(entry),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 48,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 10,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  entry.localizedName(),
                                                ).body2Bold(
                                                  color: AppColors.textPrimary(
                                                    context,
                                                  ),
                                                ),
                                              ),
                                              if (entry
                                                  .equipment.isNotEmpty) ...[
                                                const SizedBox(width: 8),
                                                Text(
                                                  'equipment_${normalizeEquipmentKey(entry.equipment)}'
                                                      .tr,
                                                ).caption(
                                                  color: AppColors.textMuted(
                                                    context,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (suggestions.isNotEmpty &&
                                      showCustomAction)
                                    Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: AppColors.hairline(context),
                                    ),
                                  if (showCustomAction)
                                    InkWell(
                                      onTap: () =>
                                          _selectCustomExercise(trimmedQuery),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 48,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 10,
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons
                                                    .add_circle_outline_rounded,
                                                size: 18,
                                                color: AppColors.accentText(
                                                  context,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'workout_add_custom_exercise'
                                                      .trParams({
                                                    'name': trimmedQuery,
                                                  }),
                                                ).body2Bold(
                                                  color: AppColors.accentText(
                                                    context,
                                                  ),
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
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),

          // ── Custom exercise notice card (matching uploaded reference) ────────
          if (exercise.isCustom) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.surfaceElevated(context)
                    : AppColors.inputFill(context),
                borderRadius: BorderRadius.circular(widget.isGrouped ? 10 : 14),
                border: Border.all(
                  color: AppColors.hairline(context),
                  width: 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 20,
                      color: AppColors.primary100,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'workout_custom_exercise_title'.tr,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ).subtitle2(
                          color: AppColors.textPrimary(context),
                        ),
                        const SizedBox(height: 4),
                        Text('workout_custom_exercise_notice'.tr).caption(
                          color: AppColors.textMuted(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ── Clean whitespace separation + set/rep/weight inputs ──────────────
          const SizedBox(height: 16),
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
            padding: const EdgeInsets.all(16),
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
            padding: const EdgeInsets.all(16),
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
          padding: const EdgeInsets.all(16),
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
