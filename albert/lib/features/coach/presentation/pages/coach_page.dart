import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/colors/app_colors.dart';
import '../../../utils/fonts/app_fonts.dart';
import '../controllers/coach_controller.dart';
import '../widgets/coach_message_bubble.dart';

class CoachPage extends StatefulWidget {
  const CoachPage({super.key});

  @override
  State<CoachPage> createState() => _CoachPageState();
}

class _CoachPageState extends State<CoachPage> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CoachController>();
    final topPadding = MediaQuery.of(context).viewPadding.top;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with simulated safe area top padding
          Padding(
            padding: EdgeInsets.fromLTRB(20.0, topPadding + 24.0, 20.0, 16.0),
            child: Row(
              children: [
                IconButton(
                  onPressed: () async {
                    final quota = await controller.getUsageQuota();
                    if (!context.mounted) return;
                    const total = 3;
                    final used = total - quota.remaining;
                    final hours = quota.resetsIn != null
                        ? (quota.resetsIn!.inHours + 1)
                        : null;
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: Theme.of(ctx).cardColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        title: Row(
                          children: [
                            const Icon(Icons.speed_rounded,
                                color: AppColors.primary100),
                            const SizedBox(width: 8),
                            Text(
                              'Coach Usage',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${quota.remaining} of $total questions remaining',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: used / total,
                                minHeight: 8,
                                backgroundColor: AppColors.neutral30,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  quota.allowed
                                      ? AppColors.primary100
                                      : AppColors.error100,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              hours != null
                                  ? 'Resets in $hours hour(s).'
                                  : 'Timer starts on your first question.',
                              style: const TextStyle(
                                color: AppColors.neutral60,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('OK',
                                style: TextStyle(color: AppColors.primary100)),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.speed_rounded,
                      color: AppColors.primary100),
                  tooltip: 'Usage limit',
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceLight : Colors.grey.shade200,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: isDark ? Colors.white : Colors.black,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('AI COACH'.tr).overline(color: AppColors.primary100),
                      const SizedBox(height: 2),
                      Text('Coach Albert').headline(),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () async {
                    final quota = await controller.getUsageQuota();
                    if (!context.mounted) return;
                    const total = 3;
                    final used = total - quota.remaining;
                    final hours = quota.resetsIn != null
                        ? (quota.resetsIn!.inHours + 1)
                        : null;
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: Theme.of(ctx).cardColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        title: Row(
                          children: [
                            const Icon(Icons.speed_rounded,
                                color: AppColors.primary100),
                            const SizedBox(width: 8),
                            Text(
                              'Coach Usage',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${quota.remaining} of $total questions remaining',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: used / total,
                                minHeight: 8,
                                backgroundColor: AppColors.neutral30,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  quota.allowed
                                      ? AppColors.primary100
                                      : AppColors.error100,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              hours != null
                                  ? 'Resets in $hours hour(s).'
                                  : 'Timer starts on your first question.',
                              style: const TextStyle(
                                color: AppColors.neutral60,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('OK',
                                style: TextStyle(color: AppColors.primary100)),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.speed_rounded,
                      color: AppColors.primary100),
                  tooltip: 'Usage limit',
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => controller.suggestNextWorkout(
                    goal: "Get stronger and improve endurance",
                    recentWorkouts: [],
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.primary100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Suggest',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 0.5),
          // Message List
          Expanded(
            child: Obx(() {
              final list = controller.messages;
              _scrollToBottom();

              if (list.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.primary100,
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      Text('Ask Coach Albert any fitness question!').subtitle2(color: AppColors.neutral60),
                    ],
                  ),
                );
              }

              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                physics: const BouncingScrollPhysics(),
                itemCount: list.length,
                itemBuilder: (context, index) => CoachMessageBubble(message: list[index]),
              );
            }),
          ),
          // Loading Indicator
          Obx(() {
            if (controller.isLoading.value) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary100),
                  ),
                ),
              );
            }
            if (controller.errorMessage.value != null) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Text(
                  controller.errorMessage.value!,
                  style: const TextStyle(color: AppColors.error100, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              );
            }
            return const SizedBox.shrink();
          }),
          // Input Box with bottom safe area padding
          Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 12,
              bottom: bottomPadding > 0 ? bottomPadding + 12 : 16,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceCard : Colors.grey.shade100,
              border: Border(top: BorderSide(color: Theme.of(context).dividerColor, width: 0.5)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceLight : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Theme.of(context).dividerColor, width: 0.5),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _textController,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 15),
                      decoration: const InputDecoration(
                        hintText: 'Type your message...',
                        hintStyle: TextStyle(color: AppColors.neutral60),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (val) {
                        controller.sendQuestion(val);
                        _textController.clear();
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: () async {
                    final quota = await controller.getUsageQuota();
                    if (!context.mounted) return;
                    const total = 3;
                    final used = total - quota.remaining;
                    final hours = quota.resetsIn != null
                        ? (quota.resetsIn!.inHours + 1)
                        : null;
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: Theme.of(ctx).cardColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        title: Row(
                          children: [
                            const Icon(Icons.speed_rounded,
                                color: AppColors.primary100),
                            const SizedBox(width: 8),
                            Text(
                              'Coach Usage',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${quota.remaining} of $total questions remaining',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: used / total,
                                minHeight: 8,
                                backgroundColor: AppColors.neutral30,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  quota.allowed
                                      ? AppColors.primary100
                                      : AppColors.error100,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              hours != null
                                  ? 'Resets in $hours hour(s).'
                                  : 'Timer starts on your first question.',
                              style: const TextStyle(
                                color: AppColors.neutral60,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('OK',
                                style: TextStyle(color: AppColors.primary100)),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.speed_rounded,
                      color: AppColors.primary100),
                  tooltip: 'Usage limit',
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () {
                    controller.sendQuestion(_textController.text);
                    _textController.clear();
                  },
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: AppColors.primary100,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
