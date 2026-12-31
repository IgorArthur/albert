import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import '../../../utils/colors/app_colors.dart';
import '../../../utils/disclaimer/health_disclaimer_dialog.dart';
import '../../../utils/fonts/app_fonts.dart';
import '../../../utils/go_router/files/routes.dart';
import '../../../utils/widgets/tactile_press.dart';
import '../../domain/services/coach_suggest_service.dart';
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

  Worker? _loadingWorker;
  Timer? _showDelayTimer;
  Timer? _minHoldTimer;
  DateTime? _typingShownAt;
  bool _showTypingBubble = false;

  @override
  void initState() {
    super.initState();
    final controller = Get.find<CoachController>();
    _loadingWorker = ever<bool>(controller.isLoading, _handleLoadingChanged);
    if (controller.isLoading.value) {
      _handleLoadingChanged(true);
    }
  }

  void _handleLoadingChanged(bool loading) {
    if (loading) {
      _minHoldTimer?.cancel();
      if (_showTypingBubble) return;
      _showDelayTimer?.cancel();
      _showDelayTimer = Timer(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        final controller = Get.find<CoachController>();
        if (!controller.isLoading.value) return;
        setState(() {
          _showTypingBubble = true;
          _typingShownAt = DateTime.now();
        });
        _scrollToBottom();
      });
    } else {
      _showDelayTimer?.cancel();
      if (!_showTypingBubble) return;
      final elapsed = DateTime.now().difference(
        _typingShownAt ?? DateTime.now(),
      );
      final remaining = const Duration(milliseconds: 500) - elapsed;
      if (remaining > Duration.zero) {
        _minHoldTimer?.cancel();
        _minHoldTimer = Timer(remaining, () {
          if (!mounted) return;
          setState(() => _showTypingBubble = false);
        });
      } else {
        if (mounted) {
          setState(() => _showTypingBubble = false);
        }
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final disableAnimations = MediaQuery.disableAnimationsOf(context);
      if (disableAnimations) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      } else {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: const Cubic(0.32, 0.72, 0.0, 1.0),
        );
      }
    });
  }

  Future<void> _showUsageDialog(
    BuildContext context,
    CoachController controller,
  ) async {
    final quota = await controller.getUsageQuota();
    final aiMetrics = (kDebugMode && quota.isUnlimited)
        ? await controller.getAiMetrics()
        : null;
    if (!context.mounted) return;
    const total = 3;
    final used = total - quota.remaining;
    final hours =
        quota.resetsIn != null ? (quota.resetsIn!.inHours + 1) : null;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.hairline(ctx)),
        ),
        title: Row(
          children: [
            Icon(Icons.speed_rounded, color: AppColors.accentText(ctx)),
            const SizedBox(width: 8),
            Expanded(
              child: Text('coach_usage_title'.tr).subtitle1(
                color: AppColors.textPrimary(ctx),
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
            ).body1Bold(
              color: AppColors.textPrimary(ctx),
              tabular: true,
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: quota.isUnlimited ? 1.0 : (used / total).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: AppColors.trackBg(ctx),
                valueColor: AlwaysStoppedAnimation<Color>(
                  quota.allowed ? AppColors.primary100 : AppColors.error100,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              quota.isUnlimited
                  ? 'coach_usage_no_limit'.tr
                  : hours != null
                      ? 'coach_usage_resets_in'.trParams({'hours': '$hours'})
                      : 'coach_usage_timer_hint'.tr,
            ).caption(
              color: AppColors.textMuted(ctx),
              tabular: true,
            ),
            if (kDebugMode && aiMetrics != null) ...[
              const SizedBox(height: 14),
              Divider(
                color: AppColors.hairline(ctx),
                height: 1,
                thickness: 1,
              ),
              const SizedBox(height: 12),
              Text('AI TELEMETRY (DEV)').overline(
                color: AppColors.accentText(ctx),
              ),
              const SizedBox(height: 8),
              Text(
                'Zero-token rate: ${(aiMetrics.zeroTokenRate * 100).toStringAsFixed(0)}% '
                '(${aiMetrics.hits} cache · ${aiMetrics.staticAnswers} static · ${aiMetrics.misses + aiMetrics.unmatched} LLM)',
              ).caption(
                color: AppColors.textMuted(ctx),
                tabular: true,
              ),
              const SizedBox(height: 4),
              Text(
                'Gemini calls: ${aiMetrics.geminiCalls} · '
                'Tokens: ${aiMetrics.totalTokens} (${aiMetrics.promptTokens} in / ${aiMetrics.outputTokens} out)',
              ).caption(
                color: AppColors.textMuted(ctx),
                tabular: true,
              ),
              const SizedBox(height: 4),
              Text(
                'Est. tokens saved: ~${aiMetrics.estimatedTokensSaved}',
              ).caption(
                color: AppColors.textMuted(ctx),
                tabular: true,
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.accentText(ctx),
            ),
            child: Text('disclaimer_modal_close'.tr).body2Bold(
              color: AppColors.accentText(ctx),
            ),
          ),
        ],
      ),
    );
  }

  void _submitCurrentText(CoachController controller) {
    final text = _textController.text.trim();
    if (text.isEmpty || controller.isLoading.value) return;
    controller.sendQuestion(text);
    _textController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CoachController>();
    final media = MediaQuery.of(context);
    final topPadding = media.viewPadding.top;
    final bottomPadding = media.viewPadding.bottom;
    final isCompact = media.orientation == Orientation.landscape ||
        media.size.height < 520;
    final isDark = AppColors.isDark(context);

    return Scaffold(
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        initialData: FirebaseAuth.instance.currentUser,
        builder: (context, authSnapshot) {
          final isSignedIn = authSnapshot.data != null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20.0,
                  topPadding + (isCompact ? 6.0 : 20.0),
                  20.0,
                  isCompact ? 6.0 : 14.0,
                ),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'coach_back_a11y'.tr,
                      excludeSemantics: true,
                      child: TactilePress(
                        minHitSize: 48,
                        onTap: () {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          } else {
                            context.go(Routes.homePage);
                          }
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated(context),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.hairline(context),
                            ),
                          ),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.textPrimary(context),
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isCompact) ...[
                            Text('coach_header_overline'.tr).overline(
                              color: AppColors.textMuted(context),
                            ),
                            const SizedBox(height: 2),
                          ],
                          Text('home_coach_albert'.tr).headline(
                            color: AppColors.textPrimary(context),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _showUsageDialog(context, controller),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: Icon(
                        Icons.speed_rounded,
                        color: AppColors.textMuted(context),
                      ),
                      tooltip: 'coach_usage_tooltip'.tr,
                    ),
                    const SizedBox(width: 4),
                    Obx(() {
                      final isLoading = controller.isLoading.value;
                      final canSuggest = isSignedIn && !isLoading;
                      final fgColor = canSuggest
                          ? AppColors.accentText(context)
                          : AppColors.textMuted(context)
                              .withValues(alpha: 0.45);

                      return TactilePress(
                        minHitSize: 48,
                        enabled: canSuggest,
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
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 44,
                          ),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(13, 10, 16, 10),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated(context),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: AppColors.hairline(context),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.bolt_rounded,
                                  size: 16,
                                  color: fgColor,
                                ),
                                const SizedBox(width: 5),
                                Text('coach_suggest_btn'.tr).captionBold(
                                  color: fgColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: AppColors.hairline(context),
              ),

              // Message List / Guest Sign-In Gate / 1-Tap Starter Empty State
              Expanded(
                child: !isSignedIn
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(28),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: AppColors.hairline(context),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceElevated(context),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppColors.hairline(context),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.lock_outline_rounded,
                                    color: AppColors.accentText(context),
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'coach_signin_title'.tr,
                                  textAlign: TextAlign.center,
                                ).subtitle1(
                                  color: AppColors.textPrimary(context),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'coach_signin_body'.tr,
                                  textAlign: TextAlign.center,
                                ).body2(
                                  color: AppColors.textMuted(context),
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        context.go(Routes.loginPage),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary100,
                                      foregroundColor: Colors.white,
                                      minimumSize:
                                          const Size(double.infinity, 48),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: Text('coach_signin_btn'.tr)
                                        .body2Bold(color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : Obx(() {
                        final list = controller.messages;
                        final isBusy = controller.isLoading.value;
                        _scrollToBottom();

                        if (list.isEmpty) {
                          if (_showTypingBubble) {
                            return ListView(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 16,
                              ),
                              children: const [_CoachTypingBubble()],
                            );
                          }

                          final hasRoutines = controller.hasSavedRoutines;
                          final starterOptions =
                              CoachSuggestService.availableOptions(
                            hasRoutines: hasRoutines,
                          );

                          return Center(
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 24,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color:
                                          AppColors.surfaceElevated(context),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: AppColors.hairline(context),
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.fitness_center_rounded,
                                      color: AppColors.accentText(context),
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'coach_empty_prompt'.tr,
                                    textAlign: TextAlign.center,
                                  ).body1(
                                    color: AppColors.textMuted(context),
                                  ),
                                  const SizedBox(height: 22),
                                  for (var i = 0;
                                      i < starterOptions.length;
                                      i++) ...[
                                    if (i > 0) const SizedBox(height: 10),
                                    CoachSuggestOptionTile(
                                      meta: CoachSuggestOptionMeta.forOption(
                                        starterOptions[i],
                                        hasRoutines: hasRoutines,
                                      ),
                                      onTap: isBusy
                                          ? null
                                          : () => controller.runSuggestOption(
                                                starterOptions[i],
                                              ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        }

                        final itemCount =
                            list.length + (_showTypingBubble ? 1 : 0);
                        return ListView.builder(
                          controller: _scrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: isCompact ? 8 : 16,
                          ),
                          physics: const BouncingScrollPhysics(),
                          itemCount: itemCount,
                          itemBuilder: (context, index) {
                            if (index == list.length) {
                              return const _CoachTypingBubble();
                            }
                            return CoachMessageBubble(message: list[index]);
                          },
                        );
                      }),
              ),

              // Friendly Inline Error Banner + 1-Tap Retry
              Obx(() {
                final friendlyError = controller.displayErrorMessage;
                final isBusy = controller.isLoading.value;
                if (isBusy || friendlyError == null) {
                  return const SizedBox.shrink();
                }

                return Container(
                  margin: const EdgeInsets.fromLTRB(20, 4, 20, 6),
                  padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                  decoration: BoxDecoration(
                    color: AppColors.error100
                        .withValues(alpha: isDark ? 0.14 : 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.error100.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error100,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(friendlyError).caption(
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      if (controller.canRetryLastAction)
                        TextButton.icon(
                          onPressed: controller.retryLastAction,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            foregroundColor: AppColors.accentText(context),
                          ),
                          icon: Icon(
                            Icons.refresh_rounded,
                            size: 16,
                            color: AppColors.accentText(context),
                          ),
                          label: Text('coach_retry_btn'.tr).captionBold(
                            color: AppColors.accentText(context),
                          ),
                        ),
                    ],
                  ),
                );
              }),

              // Mandatory Educational & Health Disclaimer Row (>= 48dp hit target)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => showHealthDisclaimerDialog(context),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: isCompact ? 32 : 48,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        isCompact ? 4 : 6,
                        20,
                        !isSignedIn && bottomPadding > 0
                            ? bottomPadding + (isCompact ? 4 : 6)
                            : (isCompact ? 4 : 6),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: isCompact ? 13 : 15,
                            color: AppColors.textMuted(context),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'disclaimer_coach_footer'.tr,
                              textAlign: TextAlign.center,
                              maxLines: isCompact ? 1 : null,
                              overflow:
                                  isCompact ? TextOverflow.ellipsis : null,
                            ).caption(
                              color: AppColors.textMuted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Chat Input Bar — hidden when signed out so guest sign-in card is clean
              if (isSignedIn)
                Container(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: isCompact ? 6 : 10,
                    bottom: bottomPadding > 0
                        ? bottomPadding + (isCompact ? 6 : 10)
                        : (isCompact ? 8 : 14),
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border(
                      top: BorderSide(
                        color: AppColors.hairline(context),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated(context),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: AppColors.hairline(context),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Semantics(
                            textField: true,
                            label: 'coach_input_hint'.tr,
                            child: TextField(
                              controller: _textController,
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                color: AppColors.textPrimary(context),
                                fontSize:
                                    15 * TextSizeManager.currentSize.scale,
                              ),
                              decoration: InputDecoration(
                                hintText: 'coach_input_hint'.tr,
                                hintStyle: TextStyle(
                                  fontFamily: 'Montserrat',
                                  color: AppColors.textMuted(context),
                                  fontSize:
                                      15 * TextSizeManager.currentSize.scale,
                                ),
                                border: InputBorder.none,
                                isDense: isCompact,
                                contentPadding: isCompact
                                    ? const EdgeInsets.symmetric(vertical: 10)
                                    : null,
                              ),
                              onSubmitted: (_) =>
                                  _submitCurrentText(controller),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _textController,
                        builder: (context, value, _) {
                          final hasText = value.text.trim().isNotEmpty;
                          return Obx(() {
                            final isBusy = controller.isLoading.value;
                            final canSend = hasText && !isBusy;
                            return Semantics(
                              button: true,
                              enabled: canSend,
                              label: 'coach_send_a11y'.tr,
                              excludeSemantics: true,
                              child: TactilePress(
                              minHitSize: 48,
                              enabled: canSend,
                              onTap: canSend
                                  ? () => _submitCurrentText(controller)
                                  : null,
                              child: AnimatedContainer(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                        ? Duration.zero
                                        : const Duration(milliseconds: 150),
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: canSend
                                      ? AppColors.primary100
                                      : AppColors.surfaceElevated(context),
                                  shape: BoxShape.circle,
                                  border: canSend
                                      ? null
                                      : Border.all(
                                          color: AppColors.hairline(context),
                                        ),
                                ),
                                child: Icon(
                                  Icons.send_rounded,
                                  color: canSend
                                      ? Colors.white
                                      : AppColors.textMuted(context),
                                  size: 20,
                                ),
                              ),
                            ),
                            );
                          });
                        },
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
    _loadingWorker?.dispose();
    _showDelayTimer?.cancel();
    _minHoldTimer?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

class _CoachTypingBubble extends StatefulWidget {
  const _CoachTypingBubble();

  @override
  State<_CoachTypingBubble> createState() => _CoachTypingBubbleState();
}

class _CoachTypingBubbleState extends State<_CoachTypingBubble>
    with SingleTickerProviderStateMixin {
  AnimationController? _animController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _animController?.dispose();
      _animController = null;
    } else {
      _animController ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 900),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _animController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = AppColors.textMuted(context);
    final controller = _animController;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border.all(color: AppColors.hairline(context)),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(4),
              bottomRight: Radius.circular(20),
            ),
          ),
          child: controller == null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _dot(baseColor.withValues(alpha: 0.85)),
                    const SizedBox(width: 5),
                    _dot(baseColor.withValues(alpha: 0.55)),
                    const SizedBox(width: 5),
                    _dot(baseColor.withValues(alpha: 0.35)),
                  ],
                )
              : AnimatedBuilder(
                  animation: controller,
                  builder: (context, _) {
                    final t = controller.value;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(3, (i) {
                        final phase = ((t - i * 0.2) % 1.0 + 1.0) % 1.0;
                        final active =
                            phase < 0.5 ? (phase * 2) : (2 - phase * 2);
                        final alpha = 0.30 + (0.65 * active);
                        return Padding(
                          padding: EdgeInsets.only(left: i == 0 ? 0 : 5),
                          child: _dot(baseColor.withValues(alpha: alpha)),
                        );
                      }),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}
