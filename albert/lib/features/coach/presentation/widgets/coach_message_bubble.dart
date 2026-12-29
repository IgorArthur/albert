import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/colors/app_colors.dart';
import '../../../utils/fonts/app_fonts.dart';
import '../../../workouts/domain/services/exercise_catalog.dart';
import '../../domain/entities/coach_message.dart';
import '../controllers/coach_controller.dart';

class CoachMessageBubble extends StatelessWidget {
  final CoachMessage message;
  const CoachMessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.sender == MessageSender.user;
    final isError = message.isError;
    final isDark = AppColors.isDark(context);

    final bubbleBg = isError
        ? AppColors.error100.withValues(alpha: 0.12)
        : isUser
            ? (isDark ? const Color(0xFF2C2C2E) : const Color(0xFF232120))
            : Theme.of(context).cardColor;

    final textColor = isError
        ? AppColors.error100
        : isUser
            ? Colors.white
            : AppColors.textPrimary(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: bubbleBg,
            border: isError
                ? Border.all(
                    color: AppColors.error100.withValues(alpha: 0.6),
                    width: 1,
                  )
                : (!isUser
                    ? Border.all(color: AppColors.hairline(context))
                    : null),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft:
                  isUser ? const Radius.circular(20) : const Radius.circular(4),
              bottomRight:
                  isUser ? const Radius.circular(4) : const Radius.circular(20),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isError)
                const Padding(
                  padding: EdgeInsets.only(top: 2, right: 8),
                  child: Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error100,
                    size: 18,
                  ),
                ),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    isError
                        ? Text(message.text).body2Bold(color: textColor)
                        : Text(message.text).body2(color: textColor),
                    if (!isUser &&
                        message.suggestedRoutine != null &&
                        (message.suggestedRoutine!['exercises'] as List?)
                                ?.isNotEmpty ==
                            true) ...[
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: () =>
                            _showRoutinePreviewDialog(context, message),
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: Text('coach_see_suggestion'.tr).captionBold(
                          color: Colors.white,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary100,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(48, 44),
                          elevation: 0,
                          padding: const EdgeInsets.fromLTRB(13, 8, 16, 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                    if (!isUser && !isError) ...[
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () =>
                                _showReportDialog(context, message.text),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 44,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.flag_outlined,
                                      size: 14,
                                      color: AppColors.textMuted(context),
                                    ),
                                    const SizedBox(width: 4),
                                    Text('coach_report_btn'.tr).caption(
                                      color: AppColors.textMuted(context),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRoutinePreviewDialog(BuildContext context, CoachMessage msg) {
    final routine = msg.suggestedRoutine!;
    final action = (routine['action'] as String? ?? 'create').toLowerCase();
    final targetName = (routine['targetName'] as String? ?? '').trim();
    final routineName =
        (routine['name'] as String? ?? 'coach_routine_default_name'.tr).trim();
    final isUpdate = action == 'update';
    final actionLabel = isUpdate
        ? 'coach_routine_update_info'.trParams({
            'name': targetName.isNotEmpty ? targetName : routineName,
          })
        : 'coach_routine_create_info'.tr;
    final exercises = (routine['exercises'] as List? ?? const [])
        .whereType<Map>()
        .toList();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.hairline(ctx)),
        ),
        title: Text(
          routineName.isEmpty ? 'coach_routine_default_name'.tr : routineName,
        ).subtitle1(color: AppColors.textPrimary(ctx)),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary100.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.accentText(ctx),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(actionLabel).caption(
                        color: AppColors.textMuted(ctx),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: exercises.length,
                  separatorBuilder: (_, _) => Divider(
                    color: AppColors.hairline(ctx),
                    height: 16,
                    thickness: 1,
                  ),
                  itemBuilder: (_, i) {
                    final ex = exercises[i];
                    final rawName =
                        (ex['name'] as String? ?? 'Exercise').trim();
                    final matched = ExerciseCatalog.instance.byId(
                          ex['catalogId'] as String?,
                        ) ??
                        ExerciseCatalog.instance.byExactName(rawName);
                    final exName = matched?.localizedName() ?? rawName;
                    final sets = (ex['sets'] as num?)?.toInt() ?? 3;
                    final reps = (ex['reps'] as num?)?.toInt() ?? 10;
                    final weight = (ex['weight'] as num?)?.toDouble() ?? 0;
                    final weightStr = weight > 0
                        ? ' · ${weight.toStringAsFixed(weight % 1 == 0 ? 0 : 1)} kg'
                        : '';
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(exName).body2Bold(
                            color: AppColors.textPrimary(ctx),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${sets}x$reps$weightStr').caption(
                          color: AppColors.textMuted(ctx),
                          tabular: true,
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Text('disclaimer_routine_modal'.tr).caption(
                color: AppColors.textMuted(ctx),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.textMuted(ctx),
            ),
            child: Text('workouts_cancel'.tr).body2Bold(
              color: AppColors.textMuted(ctx),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              if (Get.isRegistered<CoachController>()) {
                Get.find<CoachController>().applySuggestedRoutine(
                  context,
                  routine,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary100,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text('coach_routine_accept'.tr).body2Bold(
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showReportDialog(BuildContext context, String messageText) {
    final reasons = [
      'coach_report_reason_unsafe'.tr,
      'coach_report_reason_inappropriate'.tr,
      'coach_report_reason_other'.tr,
    ];
    var selectedReason = reasons.first;
    final noteCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: Theme.of(ctx).cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppColors.hairline(ctx)),
          ),
          title: Text('coach_report_title'.tr).subtitle1(
            color: AppColors.textPrimary(ctx),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('coach_report_sub'.tr).caption(
                  color: AppColors.textMuted(ctx),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: reasons.map((r) {
                    final selected = selectedReason == r;
                    return ChoiceChip(
                      label: selected
                          ? Text(r).captionBold(color: Colors.white)
                          : Text(r).caption(
                              color: AppColors.textPrimary(ctx),
                            ),
                      selected: selected,
                      selectedColor: AppColors.primary100,
                      backgroundColor: AppColors.surfaceElevated(ctx),
                      onSelected: (_) =>
                          setModalState(() => selectedReason = r),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  maxLength: 300,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: AppColors.textPrimary(ctx),
                    fontSize: 13 * TextSizeManager.currentSize.scale,
                  ),
                  decoration: InputDecoration(
                    hintText: 'coach_report_note_hint'.tr,
                    hintStyle: TextStyle(
                      fontFamily: 'Montserrat',
                      color: AppColors.textMuted(ctx),
                      fontSize: 12.5 * TextSizeManager.currentSize.scale,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceElevated(ctx),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.hairline(ctx)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.hairline(ctx)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
              child: Text('workouts_cancel'.tr).body2Bold(
                color: AppColors.textMuted(ctx),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final note = noteCtrl.text;
                Navigator.of(ctx).pop();
                var ok = false;
                if (Get.isRegistered<CoachController>()) {
                  ok = await Get.find<CoachController>().reportCoachMessage(
                    messageText: messageText,
                    reason: selectedReason,
                    note: note,
                  );
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'coach_report_success'.tr
                            : 'coach_report_error'.tr,
                      ).body2(color: AppColors.textPrimary(context)),
                      backgroundColor: Theme.of(context).cardColor,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary100,
                foregroundColor: Colors.white,
                minimumSize: const Size(48, 48),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text('coach_report_submit'.tr).body2Bold(
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
