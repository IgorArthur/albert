import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/colors/app_colors.dart';
import '../../domain/entities/coach_message.dart';
import '../controllers/coach_controller.dart';

class CoachMessageBubble extends StatelessWidget {
  final CoachMessage message;
  const CoachMessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.sender == MessageSender.user;
    final isError = message.isError;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isError
                ? AppColors.error100.withValues(alpha: 0.12)
                : isUser
                    ? (isDark ? const Color(0xFF2C2C2E) : const Color(0xFF3A3A3C))
                    : (isDark ? AppColors.surfaceCard : Colors.grey.shade200),
            border: isError
                ? Border.all(
                    color: AppColors.error100.withValues(alpha: 0.6),
                    width: 1,
                  )
                : null,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: isUser ? const Radius.circular(20) : Radius.zero,
              bottomRight: isUser ? Radius.zero : const Radius.circular(20),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isError) ...[
                const Padding(
                  padding: EdgeInsets.only(top: 2, right: 8),
                  child: Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error100,
                    size: 18,
                  ),
                ),
              ],
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.text,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: isError
                            ? AppColors.error100
                            : isUser
                                ? Colors.white
                                : (isDark ? Colors.white : Colors.black87),
                        fontSize: 14.5,
                        fontWeight:
                            isError ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                    if (!isUser &&
                        message.suggestedRoutine != null &&
                        (message.suggestedRoutine!['exercises'] as List?)
                                ?.isNotEmpty ==
                            true) ...[
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: () {
                          final routine = message.suggestedRoutine!;
                          final action =
                              (routine['action'] as String? ?? 'create')
                                  .toLowerCase();
                          final targetName =
                              (routine['targetName'] as String? ?? '').trim();
                          final routineName = (routine['name'] as String? ??
                                  'coach_routine_default_name'.tr)
                              .trim();
                          final isUpdate = action == 'update';
                          final actionLabel = isUpdate
                              ? 'coach_routine_update_info'.trParams({
                                  'name': targetName.isNotEmpty
                                      ? targetName
                                      : routineName,
                                })
                              : 'coach_routine_create_info'.tr;
                          final exercises =
                              (routine['exercises'] as List? ?? const [])
                                  .whereType<Map>()
                                  .toList();

                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: Theme.of(ctx).cardColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              title: Text(
                                routineName.isEmpty
                                    ? 'coach_routine_default_name'.tr
                                    : routineName,
                                style: TextStyle(
                                  color: isDark ? Colors.white : Colors.black,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              content: SizedBox(
                                width: double.maxFinite,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary100
                                            .withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.info_outline_rounded,
                                            color: AppColors.primary100,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              actionLabel,
                                              style: const TextStyle(
                                                color: AppColors.neutral60,
                                                fontSize: 12.5,
                                              ),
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
                                        separatorBuilder: (_, _) =>
                                            const Divider(
                                          color: AppColors.neutral30,
                                          height: 16,
                                          thickness: 0.5,
                                        ),
                                        itemBuilder: (_, i) {
                                          final ex = exercises[i];
                                          final exName =
                                              (ex['name'] as String? ??
                                                      'Exercise')
                                                  .trim();
                                          final sets =
                                              (ex['sets'] as num?)?.toInt() ??
                                                  3;
                                          final reps =
                                              (ex['reps'] as num?)?.toInt() ??
                                                  10;
                                          final weight = (ex['weight'] as num?)
                                                  ?.toDouble() ??
                                              0;
                                          final weightStr = weight > 0
                                              ? ' · ${weight.toStringAsFixed(weight % 1 == 0 ? 0 : 1)} kg'
                                              : '';
                                          return Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  exName,
                                                  style: TextStyle(
                                                    color: isDark
                                                        ? Colors.white
                                                        : Colors.black87,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                '${sets}x$reps$weightStr',
                                                style: const TextStyle(
                                                  color: AppColors.neutral60,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'disclaimer_routine_modal'.tr,
                                      style: const TextStyle(
                                        color: AppColors.neutral60,
                                        fontSize: 11.5,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              actionsPadding:
                                  const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.neutral60,
                                  ),
                                  child: Text('workouts_cancel'.tr),
                                ),
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(ctx).pop();
                                    if (Get.isRegistered<CoachController>()) {
                                      Get.find<CoachController>()
                                          .applySuggestedRoutine(
                                        context,
                                        routine,
                                      );
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary100,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text('coach_routine_accept'.tr),
                                ),
                              ],
                            ),
                          );
                        },
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: Text('coach_see_suggestion'.tr),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary100,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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
}
