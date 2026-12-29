import '../models/run_session.dart';

enum TrainingGoal { endurance, pace, vo2max }
enum TrainingEffort { tooHard, hard, normal, light, tooLight }
enum TrainingStrategy { aiGenerated, progressive, balanced, lowImpact }

class TrainingPlanRequest {
  const TrainingPlanRequest({
    required this.goal,
    required this.durationDays,
    required this.startDate,
    required this.trainingWeekdays,
    required this.sessionMinutes,
    this.sessionHour = 7,
    this.sessionMinute = 0,
    this.reviseCurrentPlan = false,
    this.targetDistanceKm,
    this.targetPaceSecondsPerKm,
    this.targetFinishMinutes,
    this.targetVo2Max,
  });

  final TrainingGoal goal;
  final int durationDays;
  final DateTime startDate;
  final List<int> trainingWeekdays;
  final int sessionMinutes;
  final int sessionHour;
  final int sessionMinute;
  final bool reviseCurrentPlan;
  final double? targetDistanceKm;
  final int? targetPaceSecondsPerKm;
  final int? targetFinishMinutes;
  final double? targetVo2Max;
}

class TrainingPlanDay {
  const TrainingPlanDay({
    required this.id,
    required this.date,
    required this.title,
    required this.description,
    required this.activityType,
    required this.durationMinutes,
    required this.intensity,
    required this.isRestDay,
    this.intervalPlan,
    this.completed = false,
    this.notCompleted = false,
    this.effort,
    this.targetDistanceKm,
    this.targetPaceSecondsPerKm,
    this.targetElevationGainMeters,
  });

  final String id;
  final DateTime date;
  final String title;
  final String description;
  final RunActivityType activityType;
  final int durationMinutes;
  final String intensity;
  final bool isRestDay;
  final IntervalRunPlan? intervalPlan;
  final bool completed;
  final bool notCompleted;
  final TrainingEffort? effort;
  final double? targetDistanceKm;
  final int? targetPaceSecondsPerKm;
  final int? targetElevationGainMeters;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'date': _trainingPlanDateKey(date),
        'title': title,
        'description': description,
        'activityType': activityType.name,
        'durationMinutes': durationMinutes,
        'intensity': intensity,
        'isRestDay': isRestDay,
        'intervalPlan': intervalPlan?.toJson(),
        'completed': completed,
        'notCompleted': notCompleted,
        'effort': effort?.name,
        'targetDistanceKm': targetDistanceKm,
        'targetPaceSecondsPerKm': targetPaceSecondsPerKm,
        'targetElevationGainMeters': targetElevationGainMeters,
      };

  factory TrainingPlanDay.fromJson(Map<String, dynamic> json) {
    final Object? intervalValue = json['intervalPlan'];
    final String? effortName = json['effort'] as String?;
    TrainingEffort? effort;
    for (final TrainingEffort value in TrainingEffort.values) {
      if (value.name == effortName) {
        effort = value;
        break;
      }
    }
    if (effort == null && effortName == 'tooEasy') {
      effort = TrainingEffort.tooLight;
    }
    return TrainingPlanDay(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      activityType: RunActivityType.values.firstWhere(
        (RunActivityType value) => value.name == json['activityType'],
        orElse: () => RunActivityType.run,
      ),
      durationMinutes: (json['durationMinutes'] as num? ?? 0).toInt(),
      intensity: json['intensity'] as String? ?? 'Ringan',
      isRestDay: json['isRestDay'] == true,
      intervalPlan: intervalValue is Map
          ? IntervalRunPlan.fromJson(Map<String, dynamic>.from(intervalValue))
          : null,
      completed: json['completed'] == true,
      notCompleted: json['notCompleted'] == true,
      effort: effort,
      targetDistanceKm: (json['targetDistanceKm'] as num?)?.toDouble(),
      targetPaceSecondsPerKm: (json['targetPaceSecondsPerKm'] as num?)?.toInt(),
      targetElevationGainMeters:
          (json['targetElevationGainMeters'] as num?)?.toInt(),
    );
  }

  TrainingPlanDay copyWith({
    String? title,
    String? description,
    RunActivityType? activityType,
    int? durationMinutes,
    String? intensity,
    bool? completed,
    bool? notCompleted,
    TrainingEffort? effort,
    bool clearInterval = false,
    IntervalRunPlan? intervalPlan,
  }) =>
      TrainingPlanDay(
        id: id,
        date: date,
        title: title ?? this.title,
        description: description ?? this.description,
        activityType: activityType ?? this.activityType,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        intensity: intensity ?? this.intensity,
        isRestDay: isRestDay,
        intervalPlan: clearInterval ? null : intervalPlan ?? this.intervalPlan,
        completed: completed ?? this.completed,
        notCompleted: notCompleted ?? this.notCompleted,
        effort: effort ?? this.effort,
        targetDistanceKm: targetDistanceKm,
        targetPaceSecondsPerKm: targetPaceSecondsPerKm,
        targetElevationGainMeters: targetElevationGainMeters,
      );
}

class TrainingPlanOption {
  const TrainingPlanOption({
    required this.strategy,
    required this.title,
    required this.summary,
    required this.advantages,
    required this.disadvantages,
    required this.days,
    required this.loadDescription,
  });

  final TrainingStrategy strategy;
  final String title;
  final String summary;
  final List<String> advantages;
  final List<String> disadvantages;
  final List<TrainingPlanDay> days;
  final String loadDescription;
}

String _trainingPlanDateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
