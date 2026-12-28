import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';

class LoadingScreen extends StatelessWidget {
  final String message;

  const LoadingScreen({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isDark = AppColors.isDark(context);
    final hasMessage = message.trim().isNotEmpty;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black.withValues(alpha: isDark ? 0.56 : 0.30),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 160,
              maxWidth: 280,
            ),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 24,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.hairline(context),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primary100,
                      backgroundColor: AppColors.trackBg(context),
                      value: disableAnimations ? 0.72 : null,
                    ),
                  ),
                  if (hasMessage) ...[
                    const SizedBox(height: 16),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                    ).subtitle2(
                      color: AppColors.textPrimary(context),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Helper method to display the loading screen overlay.
void showLoadingOverlay(BuildContext context, String message) {
  final disableAnimations = MediaQuery.disableAnimationsOf(context);

  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'LoadingOverlay',
    barrierColor: Colors.transparent,
    transitionDuration:
        disableAnimations ? Duration.zero : const Duration(milliseconds: 180),
    pageBuilder: (context, animation, secondaryAnimation) {
      return LoadingScreen(message: message);
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      if (disableAnimations) return child;
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Cubic(0.32, 0.72, 0.0, 1.0),
        ),
        child: child,
      );
    },
  );
}
