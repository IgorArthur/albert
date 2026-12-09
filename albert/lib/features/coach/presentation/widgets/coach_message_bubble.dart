import 'package:flutter/material.dart';
import '../../../utils/colors/app_colors.dart';
import '../../domain/entities/coach_message.dart';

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
                    ? AppColors.primary100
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
                child: Text(
                  message.text,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: isError
                        ? AppColors.error100
                        : isUser
                            ? Colors.white
                            : (isDark ? Colors.white : Colors.black87),
                    fontSize: 14.5,
                    fontWeight: isError ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
