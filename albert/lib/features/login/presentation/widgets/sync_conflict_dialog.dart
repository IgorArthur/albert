import 'package:albert/features/login/data/services/account_sync_service.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Non-dismissible dialog asking the user which data source should win when
/// both local (guest) data and cloud (Firestore) data exist at login.
Future<SyncConflictChoice> showSyncConflictDialog(
  BuildContext context, {
  required int localRoutines,
  required int cloudRoutines,
}) async {
  final choice = await showDialog<SyncConflictChoice>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: _SyncConflictDialog(
        localRoutines: localRoutines,
        cloudRoutines: cloudRoutines,
      ),
    ),
  );
  return choice ?? SyncConflictChoice.overrideLocalWithCloud;
}

class _SyncConflictDialog extends StatelessWidget {
  const _SyncConflictDialog({
    required this.localRoutines,
    required this.cloudRoutines,
  });

  final int localRoutines;
  final int cloudRoutines;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primary100.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.sync_problem_rounded,
                color: AppColors.primary100,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'login_sync_title'.tr,
              textAlign: TextAlign.center,
            ).subtitle1(color: AppColors.textPrimary(context)),
            const SizedBox(height: 10),
            Text(
              'login_sync_body'.tr,
              textAlign: TextAlign.center,
            ).body2(color: AppColors.textMuted(context)),
            const SizedBox(height: 22),
            _ChoiceButton(
              primary: true,
              icon: Icons.cloud_download_rounded,
              title: 'login_sync_use_cloud'.tr,
              subtitle: 'login_sync_use_cloud_sub'
                  .trParams({'cloudCount': '$cloudRoutines'}),
              onTap: () => Navigator.of(context)
                  .pop(SyncConflictChoice.overrideLocalWithCloud),
            ),
            const SizedBox(height: 10),
            _ChoiceButton(
              primary: false,
              icon: Icons.phone_android_rounded,
              title: 'login_sync_use_local'.tr,
              subtitle: 'login_sync_use_local_sub'
                  .trParams({'localCount': '$localRoutines'}),
              onTap: () => Navigator.of(context)
                  .pop(SyncConflictChoice.overrideCloudWithLocal),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.primary,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  static const Color _primaryInk = Color(0xFF1F0A04);

  final bool primary;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? _primaryInk : AppColors.textPrimary(context);
    final subFg = primary
        ? _primaryInk.withValues(alpha: 0.86)
        : AppColors.textMuted(context);

    // Outer dialog r=22, pad=22 -> inner r=14 (concentric floor max(0, 11) -> 12)
    return Material(
      color: primary ? AppColors.primary100 : AppColors.surfaceElevated(context),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: primary
                  ? null
                  : Border.all(color: AppColors.hairline(context)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 18, color: fg),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                      ).body1Bold(color: fg),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                ).caption(
                  color: subFg,
                  tabular: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
