import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import '../../../utils/colors/app_colors.dart';
import '../../../utils/disclaimer/health_disclaimer_dialog.dart';
import '../../../utils/fonts/app_fonts.dart';
import '../../../utils/go_router/files/routes.dart';
import '../controllers/coach_controller.dart';
import '../widgets/coach_message_bubble.dart';
import '../widgets/coach_suggest_sheet.dart';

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
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        initialData: FirebaseAuth.instance.currentUser,
        builder: (context, authSnapshot) {
          final isSignedIn = authSnapshot.data != null;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
          // Header with simulated safe area top padding
          Padding(
            padding: EdgeInsets.fromLTRB(20.0, topPadding + 24.0, 20.0, 16.0),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    } else {
                      context.go(Routes.homePage);
                    }
                  },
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
                      Text('coach_header_overline'.tr)
                          .overline(color: AppColors.primary100),
                      const SizedBox(height: 2),
                      Text('home_coach_albert'.tr).headline(),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () async {
                    final quota = await controller.getUsageQuota();
                    final aiMetrics = quota.isUnlimited
                        ? await controller.getAiMetrics()
                        : null;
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
                              'coach_usage_title'.tr,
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
                              quota.isUnlimited
                                  ? 'coach_usage_unlimited'.tr
                                  : 'coach_usage_remaining'.trParams({
                                      'remaining': '${quota.remaining}',
                                      'total': '$total',
                                    }),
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
                                value: quota.isUnlimited ? 1.0 : used / total,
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
                              quota.isUnlimited
                                  ? 'coach_usage_no_limit'.tr
                                  : hours != null
                                      ? 'coach_usage_resets_in'
                                          .trParams({'hours': '$hours'})
                                      : 'coach_usage_timer_hint'.tr,
                              style: const TextStyle(
                                color: AppColors.neutral60,
                                fontSize: 13,
                              ),
                            ),
                            if (aiMetrics != null) ...[
                              const SizedBox(height: 14),
                              const Divider(
                                color: AppColors.neutral30,
                                height: 1,
                                thickness: 0.5,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'AI TELEMETRY (DEV)',
                                style: TextStyle(
                                  color: AppColors.primary100,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Zero-token rate: ${(aiMetrics.zeroTokenRate * 100).toStringAsFixed(0)}% '
                                '(${aiMetrics.hits} cache · ${aiMetrics.staticAnswers} static · ${aiMetrics.misses + aiMetrics.unmatched} LLM)',
                                style: const TextStyle(
                                  color: AppColors.neutral60,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Gemini calls: ${aiMetrics.geminiCalls} · '
                                'Tokens: ${aiMetrics.totalTokens} (${aiMetrics.promptTokens} in / ${aiMetrics.outputTokens} out)',
                                style: const TextStyle(
                                  color: AppColors.neutral60,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Est. tokens saved: ~${aiMetrics.estimatedTokensSaved}',
                                style: const TextStyle(
                                  color: AppColors.neutral60,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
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
                      color: AppColors.neutral60),
                  tooltip: 'coach_usage_tooltip'.tr,
                ),
                const SizedBox(width: 4),
                Obx(() {
                  // Ler o observável antes do && para o Obx sempre registrá-lo.
                  final isLoading = controller.isLoading.value;
                  final canSuggest = isSignedIn && !isLoading;
                  return GestureDetector(
                    onTap: canSuggest
                        ? () async {
                            final selected = await showCoachSuggestSheet(
                              context,
                              hasRoutines: controller.hasSavedRoutines,
                            );
                            if (selected != null) {
                              await controller.runSuggestOption(selected);
                            }
                          }
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: canSuggest
                            ? AppColors.primary100
                            : AppColors.neutral30,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: canSuggest
                                ? Colors.white
                                : AppColors.neutral60,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'coach_suggest_btn'.tr,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              color: canSuggest
                                  ? Colors.white
                                  : AppColors.neutral60,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 0.5),
          // Message List
          Expanded(
            child: !isSignedIn
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            color: AppColors.primary100,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'coach_signin_title'.tr,
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'coach_signin_body'.tr,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.neutral60,
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: () => context.go(Routes.loginPage),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary100,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                                vertical: 12,
                              ),
                            ),
                            child: Text(
                              'coach_signin_btn'.tr,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Obx(() {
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
                      Text('coach_empty_prompt'.tr)
                          .subtitle2(color: AppColors.neutral60),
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
          // AI Educational Guidance banner at bottom of chat area, just above input
          GestureDetector(
            onTap: () => showHealthDisclaimerDialog(context),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 14,
                    color: AppColors.neutral60,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'disclaimer_coach_footer'.tr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.neutral60,
                        fontSize: 11,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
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
              border: Border(
                  top: BorderSide(
                      color: Theme.of(context).dividerColor, width: 0.5)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceLight : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: Theme.of(context).dividerColor, width: 0.5),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _textController,
                      enabled: isSignedIn,
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                          fontSize: 15),
                      decoration: InputDecoration(
                        hintText: isSignedIn
                            ? 'coach_input_hint'.tr
                            : 'coach_input_signin_hint'.tr,
                        hintStyle: const TextStyle(color: AppColors.neutral60),
                        border: InputBorder.none,
                      ),
                      onSubmitted: isSignedIn
                          ? (val) {
                              controller.sendQuestion(val);
                              _textController.clear();
                            }
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: isSignedIn
                      ? () {
                          controller.sendQuestion(_textController.text);
                          _textController.clear();
                        }
                      : null,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isSignedIn
                          ? AppColors.primary100
                          : AppColors.neutral30,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.send_rounded,
                      color: isSignedIn ? Colors.white : AppColors.neutral60,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
        },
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
