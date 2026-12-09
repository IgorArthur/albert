import 'package:equatable/equatable.dart';

enum MessageSender { user, coach }

class CoachMessage extends Equatable {
  final String text;
  final MessageSender sender;
  final DateTime timestamp;
  final bool isError;

  const CoachMessage({
    required this.text,
    required this.sender,
    required this.timestamp,
    this.isError = false,
  });

  @override
  List<Object?> get props => [text, sender, timestamp, isError];
}
