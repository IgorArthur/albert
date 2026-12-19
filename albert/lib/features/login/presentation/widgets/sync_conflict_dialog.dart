import 'package:albert/features/login/data/services/account_sync_service.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primary100.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.sync_problem_rounded,
                  color: AppColors.primary100, size: 30),
            ),
            const SizedBox(height: 16),
            Text(
              'login_sync_title'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'login_sync_body'.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.neutral60,
                fontSize: 14,
                height: 1.4,
              ),
            ),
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

  final bool primary;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = primary ? Colors.white : (isDark ? Colors.white : Colors.black);
    return Material(
      color: primary ? AppColors.primary100 : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: primary
                ? null
                : Border.all(color: AppColors.neutral60.withValues(alpha: 0.5)),
          ),
          child: Column(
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
                      style: TextStyle(
                        color: fg,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: primary
                      ? Colors.white.withValues(alpha: 0.85)
                      : AppColors.neutral60,
                  fontSize: 12,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
