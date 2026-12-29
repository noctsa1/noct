import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:voltstride/features/running/services/ai_training_plan_import_service.dart';
import 'package:voltstride/features/running/services/training_plan_service.dart';

void main() {
  Map<String, Object?> makePlan({int durationDays = 7}) {
    final DateTime start = DateTime(2026, 11, 16);
    final List<Map<String, Object?>> days = List<Map<String, Object?>>.generate(
      durationDays,
      (int index) {
        final DateTime date = start.add(Duration(days: index));
        final bool rest = index == 2 || index == 5;
        return <String, Object?>{
          'date': '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
          'title': rest ? 'Pemulihan' : 'Lari ringan',
          'description': rest
              ? 'Istirahat atau mobilitas ringan.'
              : 'Pemanasan 5 menit, lari santai, pendinginan 5 menit.',
          'activityType': 'run',
          'durationMinutes': rest ? 0 : 25,
          'intensity': rest ? 'Pemulihan' : 'Ringan',
          'isRestDay': rest,
          'targetDistanceKm': rest ? null : 3.0,
          'targetPaceSecondsPerKm': rest ? null : 420,
          'targetElevationGainMeters': null,
          'intervalPlan': null,
        };
      },
    );
    return <String, Object?>{
      'format': 'voltstride-ai-training-plan',
      'version': 1,
      'requestId': 'vs_test_01',
      'plan': <String, Object?>{
        'title': 'Program dasar 7 hari',
        'summary': 'Rencana konservatif dengan pemulihan teratur.',
        'goal': 'endurance',
        'startDate': '2026-11-16',
        'durationDays': durationDays,
        'sessionMinutes': 30,
        'sessionHour': 7,
        'sessionMinute': 0,
        'trainingWeekdays': <int>[1, 2, 4, 5, 7],
        'target': <String, Object?>{
          'distanceKm': 5,
          'paceSecondsPerKm': null,
          'finishMinutes': null,
          'vo2Max': null,
        },
        'loadDescription': 'Beban ringan dengan hari pemulihan.',
        'advantages': <String>['Ada hari pemulihan'],
        'disadvantages': <String>['Butuh konsistensi'],
      },
      'days': days,
    };
  }

  group('AI training plan import', () {
    test('parses a complete date-based plan', () {
      final AiTrainingPlanImport result = AiTrainingPlanImportService.parse(
        jsonEncode(makePlan()),
      );

      expect(result.request.durationDays, 7);
      expect(result.request.goal, TrainingGoal.endurance);
      expect(result.option.strategy, TrainingStrategy.aiGenerated);
      expect(result.option.days, hasLength(7));
      expect(result.option.days.first.targetDistanceKm, 3.0);
      expect(result.option.days[2].isRestDay, isTrue);
    });

    test('rejects plans with a missing calendar day', () {
      final Map<String, Object?> source = makePlan();
      final List<Object?> days = source['days']! as List<Object?>;
      days.removeLast();
      expect(
        () => AiTrainingPlanImportService.parse(jsonEncode(source)),
        throwsFormatException,
      );
    });

    test('rejects unsupported activity types', () {
      final Map<String, Object?> source = makePlan();
      final List<Object?> days = source['days']! as List<Object?>;
      (days.first as Map<String, Object?>)['activityType'] = 'swimming';
      expect(
        () => AiTrainingPlanImportService.parse(jsonEncode(source)),
        throwsFormatException,
      );
    });

    test('accepts an interval that fits inside the session duration', () {
      final Map<String, Object?> source = makePlan();
      final List<Object?> days = source['days']! as List<Object?>;
      (days.first as Map<String, Object?>)['intervalPlan'] = <String, Object?>{
        'workSeconds': 300,
        'recoverySeconds': 60,
        'repetitions': 3,
        'measure': 'time',
        'workDistanceMeters': 400,
        'recoveryDistanceMeters': 200,
      };

      final AiTrainingPlanImport result = AiTrainingPlanImportService.parse(
        jsonEncode(source),
      );
      expect(result.option.days.first.intervalPlan?.repetitions, 3);
    });

    test('rejects an interval longer than the session duration', () {
      final Map<String, Object?> source = makePlan();
      final List<Object?> days = source['days']! as List<Object?>;
      (days.first as Map<String, Object?>)['intervalPlan'] = <String, Object?>{
        'workSeconds': 600,
        'recoverySeconds': 300,
        'repetitions': 3,
        'measure': 'time',
        'workDistanceMeters': 400,
        'recoveryDistanceMeters': 200,
      };

      expect(
        () => AiTrainingPlanImportService.parse(jsonEncode(source)),
        throwsFormatException,
      );
    });

    test('supports a JSON code fence in AI output', () {
      final String json = jsonEncode(makePlan());
      final AiTrainingPlanImport result = AiTrainingPlanImportService.parse(
        '```json\n$json\n```',
      );
      expect(result.option.title, 'Program dasar 7 hari');
    });
  });
}

