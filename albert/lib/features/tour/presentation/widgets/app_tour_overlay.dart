import 'dart:math' as math;

import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/app_tour_controller.dart';

class AppTourOverlay extends StatelessWidget {
  const AppTourOverlay({super.key, required this.controller});

  final TourOverlayController controller;

  Rect? _measureTarget(AppTourStep step) {
    final ctx = step.key.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    final topLeft = box.localToGlobal(Offset.zero);
    return (topLeft & box.size).inflate(step.padding);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final safeTop = media.padding.top + 12.0;
    final safeBottom = media.padding.bottom + 12.0;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Material(
      type: MaterialType.transparency,
      child: Obx(() {
        final index = controller.currentStepIndex.value;
        final total = controller.steps.length;
        final step = controller.steps[index];
        final targetRect = _measureTarget(step);
        final isLast = index == total - 1;
        final isFirst = index == 0;

        // Place tooltip below target if target is in the upper half of the screen;
        // otherwise place it above the target.
        final showBelow = targetRect == null ||
            targetRect.center.dy < screen.height * 0.5;

        const horizontalMargin = 20.0;
        final tooltipWidth = math.min(screen.width - (horizontalMargin * 2), 400.0);

        final double? topPos = targetRect == null
            ? null
            : (showBelow
                ? math.min(
                    targetRect.bottom + 16.0,
                    math.max(safeTop, screen.height - safeBottom - 260.0),
                  )
                : null);
        final double? bottomPos = targetRect == null
            ? null
            : (!showBelow
                ? math.min(
                    screen.height - targetRect.top + 16.0,
                    math.max(safeBottom, screen.height - safeTop - 260.0),
                  )
                : null);

        final tooltipCard = _TourTooltipCard(
          stepNumber: index + 1,
          totalSteps: total,
          title: step.titleKey.tr,
          body: step.bodyKey.tr,
          isFirst: isFirst,
          isLast: isLast,
          onSkip: controller.skip,
          onPrevious: controller.previous,
          onNext: controller.next,
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            // Scrim with spotlight cutout
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {}, // Trap stray taps so underlying UI doesn't fire
              child: TweenAnimationBuilder<double>(
                key: ValueKey<int>(index),
                tween: Tween<double>(begin: disableAnimations ? 1.0 : 0.85, end: 1.0),
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                curve: const Cubic(0.32, 0.72, 0.0, 1.0),
                builder: (context, opacity, _) => CustomPaint(
                  painter: _SpotlightPainter(
                    targetRect: targetRect,
                    isCircle: step.isCircle,
                    borderRadius: step.borderRadius,
                    scrimOpacity: 0.72 * opacity,
                  ),
                ),
              ),
            ),

            // Positioned tooltip card
            if (targetRect == null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: horizontalMargin,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: tooltipWidth,
                      maxHeight: math.max(
                        120.0,
                        screen.height - safeTop - safeBottom - 16.0,
                      ),
                    ),
                    child: SingleChildScrollView(child: tooltipCard),
                  ),
                ),
              )
            else
              Positioned(
                left: horizontalMargin,
                right: horizontalMargin,
                top: topPos,
                bottom: bottomPos,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: tooltipWidth,
                      maxHeight: math.max(
                        120.0,
                        screen.height - safeTop - safeBottom - 16.0,
                      ),
                    ),
                    child: SingleChildScrollView(child: tooltipCard),
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _TourTooltipCard extends StatelessWidget {
  const _TourTooltipCard({
    required this.stepNumber,
    required this.totalSteps,
    required this.title,
    required this.body,
    required this.isFirst,
    required this.isLast,
    required this.onSkip,
    required this.onPrevious,
    required this.onNext,
  });

  final int stepNumber;
  final int totalSteps;
  final String title;
  final String body;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onSkip;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairline(context)),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary100.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('$stepNumber / $totalSteps').captionBold(
                  color: AppColors.accentText(context),
                  tabular: true,
                ),
              ),
              if (!isLast)
                TextButton(
                  onPressed: onSkip,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor: AppColors.textMuted(context),
                  ),
                  child: Text('tour_btn_skip'.tr)
                      .captionBold(color: AppColors.textMuted(context)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(title).subtitle1(color: AppColors.textPrimary(context)),
          const SizedBox(height: 6),
          Text(body).body2(color: AppColors.textMuted(context)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!isFirst) ...[
                Flexible(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: onPrevious,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        foregroundColor: AppColors.textMuted(context),
                      ),
                      child: Text(
                        'tour_btn_back'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ).body2Bold(color: AppColors.textMuted(context)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: ElevatedButton(
                  onPressed: onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary100,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(88, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    isLast ? 'tour_btn_done'.tr : 'tour_btn_next'.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ).body2Bold(color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({
    required this.targetRect,
    required this.isCircle,
    required this.borderRadius,
    required this.scrimOpacity,
  });

  final Rect? targetRect;
  final bool isCircle;
  final double borderRadius;
  final double scrimOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final scrimPaint = Paint()
      ..color = Colors.black.withValues(alpha: scrimOpacity);

    final rect = targetRect;
    if (rect == null) {
      canvas.drawPath(fullPath, scrimPaint);
      return;
    }

    final cutoutPath = Path();
    if (isCircle) {
      final radius = math.max(rect.width, rect.height) / 2;
      cutoutPath.addOval(
        Rect.fromCircle(center: rect.center, radius: radius),
      );
    } else {
      cutoutPath.addRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(borderRadius)),
      );
    }

    final combined = Path.combine(
      PathOperation.difference,
      fullPath,
      cutoutPath,
    );
    canvas.drawPath(combined, scrimPaint);

    final ringPaint = Paint()
      ..color = AppColors.primary100
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(cutoutPath, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.targetRect != targetRect ||
      oldDelegate.isCircle != isCircle ||
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.scrimOpacity != scrimOpacity;
}
