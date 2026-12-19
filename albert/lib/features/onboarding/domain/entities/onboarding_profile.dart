import 'package:equatable/equatable.dart';

class OnboardingProfile extends Equatable {
  const OnboardingProfile({
    required this.goal,
    this.sport,
    required this.experienceLevel,
    required this.daysPerWeek,
    required this.sessionMinutes,
    required this.place,
    this.limitations = const [],
    this.limitationNote = '',
    this.completed = false,
    this.disclaimerAcceptedAt,
  });

  final String goal;
  final String? sport;
  final String experienceLevel;
  final int daysPerWeek;
  final int sessionMinutes;
  final String place;
  final List<String> limitations;
  final String limitationNote;
  final bool completed;
  final DateTime? disclaimerAcceptedAt;

  Map<String, dynamic> toJson() => {
        'goal': goal,
        if (sport != null) 'sport': sport,
        'experienceLevel': experienceLevel,
        'daysPerWeek': daysPerWeek,
        'sessionMinutes': sessionMinutes,
        'place': place,
        'limitations': limitations,
        'limitationNote': limitationNote,
        'completed': completed,
        if (disclaimerAcceptedAt != null)
          'disclaimerAcceptedAt': disclaimerAcceptedAt!.toIso8601String(),
      };

  factory OnboardingProfile.fromJson(Map<String, dynamic> json) {
    final rawDisclaimer = json['disclaimerAcceptedAt'];
    return OnboardingProfile(
      goal: json['goal'] as String? ?? 'General fitness',
      sport: json['sport'] as String?,
      experienceLevel: json['experienceLevel'] as String? ?? 'Beginner',
      daysPerWeek: (json['daysPerWeek'] as num?)?.toInt() ?? 3,
      sessionMinutes: (json['sessionMinutes'] as num?)?.toInt() ?? 45,
      place: json['place'] as String? ?? 'Full Gym',
      limitations: (json['limitations'] as List? ?? const []).cast<String>(),
      limitationNote: json['limitationNote'] as String? ?? '',
      completed: json['completed'] as bool? ?? false,
      disclaimerAcceptedAt: rawDisclaimer is String
          ? DateTime.tryParse(rawDisclaimer)
          : null,
    );
  }

  @override
  List<Object?> get props => [
        goal,
        sport,
        experienceLevel,
        daysPerWeek,
        sessionMinutes,
        place,
        limitations,
        limitationNote,
        completed,
        disclaimerAcceptedAt,
      ];
}
