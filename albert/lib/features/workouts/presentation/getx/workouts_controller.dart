import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/presentation/pages/add_workout_sheet.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WorkoutsController extends GetxController {
  static WorkoutsController get to => Get.find();

  final RxList<Routine> routines = <Routine>[].obs;

  String? get _userId {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  CollectionReference<Map<String, dynamic>>? get _routinesCollection {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('routines');
  }

  void refreshRoutines() {
    _loadRoutines();
  }

  void reloadLocalOnly() {
    final allRoutines = boxRoutines.values.toList().cast<Routine>();
    allRoutines.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    routines.assignAll(allRoutines);
  }

  // New/edit routine builder draft state
  final TextEditingController newRoutineNameController = TextEditingController();
  final RxString newRoutineIcon = '🔥'.obs;
  final RxList<Exercise> newRoutineExercises = <Exercise>[].obs;
  final List<String> draftIcons = ['🔥', '⚡', '🦵', '💪', '🏋️', '🥊', '🏃', '🧘'];

  // Tracks the id of the routine being edited (null = creating new)
  String? editingRoutineId;
  
  // Stores a routine that should be opened in the edit sheet as soon as the Workouts tab mounts
  Routine? _pendingEditRoutine;

  // ── Biset state ───────────────────────────────────────────────────────────

  /// Index of the card that initiated the biset picking flow (null = not picking).
  final RxnInt pickingBisetIndex = RxnInt();

  /// Maps secondary-exercise index → primary-exercise index.
  final RxMap<int, int> bisetLinks = <int, int>{}.obs;

  // ─── Getters ──────────────────────────────────────────────────────────────

  bool get isEditingMode => editingRoutineId != null;

  String get sheetTitle =>
      isEditingMode ? 'workouts_edit_routine'.tr : 'workouts_new_routine'.tr;

  String get saveButtonLabel =>
      isEditingMode ? 'workouts_save_changes'.tr : 'workouts_save_routine'.tr;

  // ─── Lifecycle ────────────────────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();
    _loadRoutines();
  }

  @override
  void onClose() {
    newRoutineNameController.dispose();
    super.onClose();
  }

  // ─── Sheet actions ────────────────────────────────────────────────────────

  void showAddSheet(BuildContext context) {
    resetNewRoutineDraft();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddWorkoutSheet(),
    );
  }

  void setPendingEditRoutine(Routine routine) {
    _pendingEditRoutine = routine;
  }

  void handlePendingEditSheet(BuildContext context) {
    if (_pendingEditRoutine != null) {
      final routine = _pendingEditRoutine!;
      _pendingEditRoutine = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showEditSheet(context, routine);
      });
    }
  }

  void showEditSheet(BuildContext context, Routine routine) {
    loadRoutineForEdit(routine);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddWorkoutSheet(),
    );
  }

  // ─── Delete with 5s Undo ──────────────────────────────────────────────────

  void confirmDelete(BuildContext context, Routine routine) {
    final removedIndex = routines.indexWhere((r) => r.id == routine.id);
    deleteRoutine(routine.id);

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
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
        content: Text(
          'workouts_deleted_body'.trParams({'name': routine.name}),
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: AppColors.textPrimary(context),
            fontSize: 14,
          ),
        ),
        action: SnackBarAction(
          label: 'common_undo'.tr,
          textColor: AppColors.accentText(context),
          onPressed: () => restoreRoutine(routine, index: removedIndex),
        ),
      ),
    );
  }

  void restoreRoutine(Routine routine, {int? index}) async {
    boxRoutines.put(routine.id, routine);
    if (!routines.any((r) => r.id == routine.id)) {
      if (index != null && index >= 0 && index <= routines.length) {
        routines.insert(index, routine);
      } else {
        routines.add(routine);
        routines.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      }
    }

    final col = _routinesCollection;
    if (col == null) return;
    try {
      await col.doc(routine.id).set(routineToMap(routine));
    } catch (e) {
      debugPrint('Error restoring routine to Firestore: $e');
      _showLocalOnlyNotice();
    }
  }

  // ─── Draft management ─────────────────────────────────────────────────────

  void resetNewRoutineDraft() {
    editingRoutineId = null;
    newRoutineNameController.clear();
    newRoutineIcon.value = '🔥';
    newRoutineExercises.assignAll([
      Exercise(name: '', sets: 3, reps: 10, kg: 0),
    ]);
    _resetBisetState();
  }

  void loadRoutineForEdit(Routine routine) {
    editingRoutineId = routine.id;
    newRoutineNameController.text = routine.name;
    newRoutineIcon.value = routine.icon;
    newRoutineExercises.assignAll(
      routine.exercises
          .map((e) => Exercise(name: e.name, sets: e.sets, reps: e.reps, kg: e.kg))
          .toList(),
    );
    _resetBisetState();
    for (var i = 0; i < routine.exercises.length; i++) {
      final primary = routine.exercises[i].bisetWith;
      if (primary != null && primary >= 0 && primary < routine.exercises.length) {
        bisetLinks[i] = primary;
      }
    }
  }

  /// Copies the draft exercises, applying the current biset links.
  List<Exercise> _draftExercisesWithBisets() {
    return [
      for (var i = 0; i < newRoutineExercises.length; i++)
        Exercise(
          name: newRoutineExercises[i].name,
          sets: newRoutineExercises[i].sets,
          reps: newRoutineExercises[i].reps,
          kg: newRoutineExercises[i].kg,
          bisetWith: bisetLinks[i],
        ),
    ];
  }

  void addExerciseToDraft() {
    newRoutineExercises.add(Exercise(name: '', sets: 3, reps: 10, kg: 0));
  }

  void removeExerciseFromDraft(int index) {
    if (newRoutineExercises.length > 1 &&
        index >= 0 &&
        index < newRoutineExercises.length) {
      newRoutineExercises.removeAt(index);
      _resetBisetState(); // indices shift on removal — safest to reset
    }
  }

  ({Exercise exercise, int index, Map<int, int> bisetLinksSnapshot})?
      removeExerciseFromDraftWithSnapshot(int index) {
    if (newRoutineExercises.length <= 1 ||
        index < 0 ||
        index >= newRoutineExercises.length) {
      return null;
    }
    final bisetSnapshot = Map<int, int>.from(bisetLinks);
    final removed = newRoutineExercises.removeAt(index);
    _resetBisetState();
    return (
      exercise: removed,
      index: index,
      bisetLinksSnapshot: bisetSnapshot,
    );
  }

  void restoreExerciseToDraft({
    required Exercise exercise,
    required int index,
    required Map<int, int> bisetLinksSnapshot,
  }) {
    final safeIndex = index.clamp(0, newRoutineExercises.length);
    newRoutineExercises.insert(safeIndex, exercise);
    pickingBisetIndex.value = null;
    bisetLinks.clear();
    for (final entry in bisetLinksSnapshot.entries) {
      if (entry.key >= 0 &&
          entry.key < newRoutineExercises.length &&
          entry.value >= 0 &&
          entry.value < newRoutineExercises.length) {
        bisetLinks[entry.key] = entry.value;
      }
    }
  }

  // ── Biset actions ─────────────────────────────────────────────────────────

  void startPickingBiset(int fromIndex) {
    pickingBisetIndex.value = fromIndex;
  }

  void cancelBisetPicking() {
    pickingBisetIndex.value = null;
  }

  void linkBiset(int toIndex) {
    final from = pickingBisetIndex.value;
    if (from == null || from == toIndex) return;
    bisetLinks[toIndex] = from;
    pickingBisetIndex.value = null;
  }

  void unlinkBiset(int secondaryIndex) {
    bisetLinks.remove(secondaryIndex);
  }

  void _resetBisetState() {
    pickingBisetIndex.value = null;
    bisetLinks.clear();
  }

  void selectIconForDraft(String icon) {
    newRoutineIcon.value = icon;
  }

  // ─── Save / Update ────────────────────────────────────────────────────────

  bool saveRoutine([BuildContext? context]) {
    final name = newRoutineNameController.text.trim();
    final validationError = validateRoutine(name, newRoutineExercises);
    if (validationError != null) {
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(validationError),
            backgroundColor: AppColors.error100,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        Get.snackbar(
          'workouts_validation_error'.tr,
          validationError,
          backgroundColor: AppColors.error100,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      return false;
    }

    if (isEditingMode) {
      _updateRoutine(editingRoutineId!, name);
    } else {
      final newRoutine = Routine(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        icon: newRoutineIcon.value,
        createdAt: DateTime.now(),
        exercises: _draftExercisesWithBisets(),
      );
      addRoutine(newRoutine);
    }
    return true;
  }

  void _updateRoutine(String id, String name) async {
    final index = routines.indexWhere((r) => r.id == id);
    if (index == -1) return;

    final updated = Routine(
      id: id,
      name: name,
      icon: newRoutineIcon.value,
      createdAt: routines[index].createdAt,
      exercises: _draftExercisesWithBisets(),
    );

    boxRoutines.put(id, updated);
    routines[index] = updated;

    final col = _routinesCollection;
    if (col == null) return;

    try {
      await col.doc(id).set(routineToMap(updated));
      debugPrint('Routine updated in Firestore at path: ${col.path}/$id (User UID: $_userId)');
    } catch (e) {
      debugPrint('Error syncing updated routine: $e');
      _showLocalOnlyNotice();
    }
  }

  void _showLocalOnlyNotice() {
    try {
      Get.snackbar(
        'workouts_remote_save_error_title'.tr,
        'workouts_remote_save_error'.tr,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.surfaceCard,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
        margin: const EdgeInsets.all(16),
      );
    } catch (e) {
      debugPrint('Could not show snackbar: $e');
    }
  }

  // ─── Validation ───────────────────────────────────────────────────────────

  String? validateRoutine(String name, List<Exercise> exercises) {
    if (name.trim().isEmpty) return 'workouts_validation_name'.tr;
    if (exercises.isEmpty) return 'workouts_validation_one_exercise'.tr;
    for (var i = 0; i < exercises.length; i++) {
      final exercise = exercises[i];
      if (exercise.name.trim().isEmpty) {
        return 'workouts_validation_exercise_name'
            .trParams({'index': '${i + 1}'});
      }
      if (exercise.sets <= 0) {
        return 'workouts_validation_sets'.trParams({'name': exercise.name});
      }
      if (exercise.reps <= 0) {
        return 'workouts_validation_reps'.trParams({'name': exercise.name});
      }
      if (exercise.kg < 0) {
        return 'workouts_validation_weight'.trParams({'name': exercise.name});
      }
    }
    return null;
  }

  // ─── CRUD ─────────────────────────────────────────────────────────────────

  void addRoutine(Routine routine) async {
    boxRoutines.put(routine.id, routine);
    routines.add(routine);

    final col = _routinesCollection;
    if (col == null) return;

    try {
      await col.doc(routine.id).set(routineToMap(routine));
      debugPrint('Routine synced to Firestore at path: ${col.path}/${routine.id} (User UID: $_userId)');
    } catch (e) {
      debugPrint('Error syncing added routine: $e');
      _showLocalOnlyNotice();
    }
  }

  void deleteRoutine(String id) async {
    boxRoutines.delete(id);
    routines.removeWhere((r) => r.id == id);

    final col = _routinesCollection;
    if (col == null) return;

    try {
      await col.doc(id).delete();
      debugPrint('Routine deleted from Firestore: $id');
    } catch (e) {
      debugPrint('Error syncing deleted routine: $e');
      _showLocalOnlyNotice();
    }
  }

  // ─── Session ──────────────────────────────────────────────────────────────
  // Session lifecycle is now handled by SessionController.

  // ─── Load ─────────────────────────────────────────────────────────────────

  void _loadRoutines() async {
    reloadLocalOnly();

    final col = _routinesCollection;
    if (col == null) return;

    try {
      final snapshot = await col.get();
      if (snapshot.docs.isNotEmpty) {
        for (final doc in snapshot.docs) {
          final r = routineFromMap(doc.data());
          await boxRoutines.put(r.id, r);
        }
        reloadLocalOnly();
        debugPrint('Successfully loaded ${routines.length} routines from storage');
      }
    } catch (e) {
      debugPrint('Error loading routines from Firestore: $e');
    }
  }
}

// ─── JSON helpers ───────────────────────────────────────────────────────────

Map<String, dynamic> _exerciseToJson(Exercise e) => {
      'name': e.name,
      'sets': e.sets,
      'reps': e.reps,
      'kg': e.kg,
      if (e.bisetWith != null) 'bisetWith': e.bisetWith,
    };

Exercise _exerciseFromJson(Map<String, dynamic> json) => Exercise(
      name: json['name'] as String? ?? '',
      sets: json['sets'] as int? ?? 0,
      reps: json['reps'] as int? ?? 0,
      kg: (json['kg'] as num?)?.toDouble() ?? 0.0,
      bisetWith: (json['bisetWith'] as num?)?.toInt(),
    );

Map<String, dynamic> routineToMap(Routine r) => {
      'id': r.id,
      'name': r.name,
      'icon': r.icon,
      'createdAt': r.createdAt.toIso8601String(),
      'exercises': r.exercises.map(_exerciseToJson).toList(),
    };

Routine routineFromMap(Map<String, dynamic> json) => Routine(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      icon: json['icon'] as String? ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      exercises: (json['exercises'] as List? ?? [])
          .map((e) => _exerciseFromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
