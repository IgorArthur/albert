import 'package:equatable/equatable.dart';

enum MessageSender { user, coach }

class CoachMessage extends Equatable {
  final String text;
  final MessageSender sender;
  final DateTime timestamp;
  final bool isError;
  final Map<String, dynamic>? suggestedRoutine;

  const CoachMessage({
    required this.text,
    required this.sender,
    required this.timestamp,
    this.isError = false,
    this.suggestedRoutine,
  });

  @override
  List<Object?> get props =>
      [text, sender, timestamp, isError, suggestedRoutine];
}
