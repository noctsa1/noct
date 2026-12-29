import 'dart:convert';

import '../models/run_session.dart';
import 'training_plan_service.dart';

class AiTrainingPlanImport {
  const AiTrainingPlanImport({
    required this.request,
    required this.option,
    required this.requestId,
  });

  final TrainingPlanRequest request;
  final TrainingPlanOption option;
  final String requestId;
}

class AiTrainingPlanImportService {
  AiTrainingPlanImportService._();

  static AiTrainingPlanImport parse(String source) {
    final String normalized = _removeCodeFence(source.trim());
    final Object? decoded;
    try {
      decoded = jsonDecode(normalized);
    } on FormatException {
      throw const FormatException('File bukan JSON yang valid.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Struktur file rencana tidak valid.');
    }
    if (decoded['format'] != 'voltstride-ai-training-plan' ||
        decoded['version'] != 1) {
      throw const FormatException(
        'Format tidak dikenali. Gunakan file JSON rencana VoltStride dari AI.',
      );
    }

    final String requestId = decoded['requestId'] as String? ?? '';
    if (requestId.isEmpty || requestId.length > 100) {
      throw const FormatException('Kode permintaan pada file tidak valid.');
    }
    final Object? planValue = decoded['plan'];
    final Object? daysValue = decoded['days'];
    if (planValue is! Map || daysValue is! List) {
      throw const FormatException('Bagian plan atau days tidak ditemukan.');
    }
    final Map<String, dynamic> plan = Map<String, dynamic>.from(planValue);
    final TrainingGoal goal = _parseGoal(plan['goal']);
    final DateTime startDate = _parseDate(plan['startDate'], 'Tanggal mulai');
    final int durationDays = _integer(plan['durationDays'], 'Durasi rencana');
    if (![7, 14, 21, 28].contains(durationDays)) {
      throw const FormatException('Durasi rencana harus 7, 14, 21, atau 28 hari.');
    }
    if (daysValue.length != durationDays) {
      throw FormatException(
        'Rencana harus memuat $durationDays tanggal, termasuk hari pemulihan.',
      );
    }

    final List<TrainingPlanDay> days = <TrainingPlanDay>[];
    final Set<String> seenDates = <String>{};
    final Set<int> weekdays = <int>{};
    for (int index = 0; index < daysValue.length; index++) {
      final Object? rawDay = daysValue[index];
      if (rawDay is! Map) {
        throw FormatException('Rincian sesi ke-${index + 1} tidak valid.');
      }
      final Map<String, dynamic> day = Map<String, dynamic>.from(rawDay);
      final DateTime date = _parseDate(day['date'], 'Tanggal sesi');
      final DateTime expectedDate = DateTime(
        startDate.year,
        startDate.month,
        startDate.day + index,
      );
      if (date.year != expectedDate.year ||
          date.month != expectedDate.month ||
          date.day != expectedDate.day) {
        throw FormatException(
          'Tanggal sesi harus berurutan. Periksa entri hari ke-${index + 1}.',
        );
      }
      final String dateKey = _dateKey(date);
      if (!seenDates.add(dateKey)) {
        throw FormatException('Tanggal $dateKey tercantum lebih dari sekali.');
      }

      final bool restDay = day['isRestDay'] == true;
      final String title = _requiredText(day['title'], 'Nama sesi', 80);
      final String description =
          _requiredText(day['description'], 'Instruksi sesi', 2500);
      final RunActivityType activityType = _parseActivityType(day['activityType']);
      final int duration = _integer(day['durationMinutes'], 'Durasi sesi');
      if (restDay && duration != 0) {
        throw FormatException('Durasi hari pemulihan pada $dateKey harus 0.');
      }
      if (!restDay && (duration < 5 || duration > 180)) {
        throw FormatException('Durasi sesi pada $dateKey harus 5–180 menit.');
      }
      if (!restDay) weekdays.add(date.weekday);

      final Object? intervalValue = day['intervalPlan'];
      if (restDay && intervalValue != null) {
        throw FormatException('Hari pemulihan pada $dateKey tidak boleh berisi interval.');
      }
      if (intervalValue != null && activityType != RunActivityType.run) {
        throw FormatException('Interval terstruktur pada $dateKey hanya didukung untuk lari.');
      }
      final IntervalRunPlan? intervalPlan = intervalValue == null
          ? null
          : _parseInterval(intervalValue, dateKey, duration);
      final double? distance = _optionalDouble(
        day['targetDistanceKm'],
        'Jarak target',
        min: 0.1,
        max: 100,
      );
      final int? pace = _optionalInteger(
        day['targetPaceSecondsPerKm'],
        'Pace target',
        min: 180,
        max: 1800,
      );
      final int? elevation = _optionalInteger(
        day['targetElevationGainMeters'],
        'Target elevasi',
        min: 0,
        max: 3000,
      );

      days.add(TrainingPlanDay(
        id: 'ai_${dateKey.replaceAll('-', '')}',
        date: date,
        title: title,
        description: description,
        activityType: activityType,
        durationMinutes: duration,
        intensity: _optionalText(day['intensity'], 'Intensitas', 40) ?? 'Sedang',
        isRestDay: restDay,
        intervalPlan: intervalPlan,
        targetDistanceKm: distance,
        targetPaceSecondsPerKm: pace,
        targetElevationGainMeters: elevation,
      ));
    }

    final int sessionMinutes = _integer(
      plan['sessionMinutes'],
      'Batas durasi sesi',
    );
    if (sessionMinutes < 15 || sessionMinutes > 90) {
      throw const FormatException('Batas durasi sesi harus 15–90 menit.');
    }
    final int sessionHour = _integer(plan['sessionHour'], 'Jam latihan');
    final int sessionMinute = _integer(plan['sessionMinute'], 'Menit latihan');
    if (sessionHour < 0 || sessionHour > 23 ||
        sessionMinute < 0 || sessionMinute > 59) {
      throw const FormatException('Waktu latihan tidak valid.');
    }
    final List<int> trainingWeekdays = _parseWeekdays(
      plan['trainingWeekdays'],
      weekdays,
    );
    if (trainingWeekdays.length < 2 || trainingWeekdays.length > 5) {
      throw const FormatException('Pilih 2–5 hari latihan per minggu pada rencana AI.');
    }
    for (final TrainingPlanDay day in days) {
      if (!day.isRestDay && !trainingWeekdays.contains(day.date.weekday)) {
        throw FormatException('Sesi ${day.title} dijadwalkan di luar hari yang dipilih.');
      }
      if (!day.isRestDay && day.durationMinutes > sessionMinutes) {
        throw FormatException('Durasi ${day.title} melebihi batas sesi yang diminta.');
      }
    }
    if (plan['target'] is! Map) {
      throw const FormatException('Bagian target tidak ditemukan atau tidak valid.');
    }
    final Map<String, dynamic> target =
        Map<String, dynamic>.from(plan['target'] as Map);
    final double? targetDistance = _optionalDouble(
      target['distanceKm'], 'Jarak target', min: 0.1, max: 100,
    );
    final int? targetPace = _optionalInteger(
      target['paceSecondsPerKm'], 'Pace target', min: 180, max: 1800,
    );
    final int? targetFinish = _optionalInteger(
      target['finishMinutes'], 'Target waktu', min: 1, max: 1440,
    );
    final double? targetVo2Max = _optionalDouble(
      target['vo2Max'], 'Target VO₂max', min: 20, max: 80,
    );
    if (goal == TrainingGoal.endurance && targetDistance == null) {
      throw const FormatException('Target daya tahan harus memiliki jarak.');
    }
    if (goal == TrainingGoal.pace &&
        (targetDistance == null || targetPace == null)) {
      throw const FormatException('Target pace harus memiliki jarak dan pace.');
    }
    if (goal == TrainingGoal.vo2max && targetVo2Max == null) {
      throw const FormatException('Target VO₂max belum diisi.');
    }

    final TrainingPlanRequest request = TrainingPlanRequest(
      goal: goal,
      durationDays: durationDays,
      startDate: startDate,
      trainingWeekdays: trainingWeekdays,
      sessionMinutes: sessionMinutes,
      sessionHour: sessionHour,
      sessionMinute: sessionMinute,
      targetDistanceKm: targetDistance,
      targetPaceSecondsPerKm: targetPace,
      targetFinishMinutes: targetFinish,
      targetVo2Max: targetVo2Max,
    );

    return AiTrainingPlanImport(
      request: request,
      requestId: requestId,
      option: TrainingPlanOption(
        strategy: TrainingStrategy.aiGenerated,
        title: _requiredText(plan['title'], 'Nama rencana', 100),
        summary: _optionalText(plan['summary'], 'Ringkasan', 1000) ?? '',
        advantages: _textList(plan['advantages'], 'Kelebihan'),
        disadvantages: _textList(plan['disadvantages'], 'Hal yang perlu diperhatikan'),
        days: days,
        loadDescription:
            _optionalText(plan['loadDescription'], 'Ringkasan beban', 1000) ?? '',
      ),
    );
  }

  static String _removeCodeFence(String value) {
    if (!value.startsWith('```')) return value;
    final int firstLine = value.indexOf('\n');
    final int lastFence = value.lastIndexOf('```');
    if (firstLine < 0 || lastFence <= firstLine) return value;
    return value.substring(firstLine + 1, lastFence).trim();
  }

  static TrainingGoal _parseGoal(Object? value) {
    for (final TrainingGoal goal in TrainingGoal.values) {
      if (goal.name == value) return goal;
    }
    throw const FormatException('Tujuan latihan tidak dikenal.');
  }

  static RunActivityType _parseActivityType(Object? value) {
    for (final RunActivityType type in RunActivityType.values) {
      if (type.name == value) return type;
    }
    throw const FormatException('Jenis aktivitas pada rencana tidak didukung.');
  }

  static DateTime _parseDate(Object? value, String label) {
    if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      throw FormatException('$label harus menggunakan format YYYY-MM-DD.');
    }
    final DateTime? parsed = DateTime.tryParse(value);
    if (parsed == null || _dateKey(parsed) != value) {
      throw FormatException('$label tidak valid.');
    }
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static int _integer(Object? value, String label) {
    if (value is! num || !value.isFinite || value != value.round()) {
      throw FormatException('$label harus berupa bilangan bulat.');
    }
    return value.toInt();
  }

  static int? _optionalInteger(
    Object? value,
    String label, {
    required int min,
    required int max,
  }) {
    if (value == null) return null;
    final int parsed = _integer(value, label);
    if (parsed < min || parsed > max) {
      throw FormatException('$label harus berada pada rentang $min–$max.');
    }
    return parsed;
  }

  static double? _optionalDouble(
    Object? value,
    String label, {
    required double min,
    required double max,
  }) {
    if (value == null) return null;
    if (value is! num || !value.isFinite || value < min || value > max) {
      throw FormatException('$label harus berada pada rentang $min–$max.');
    }
    return value.toDouble();
  }

  static String _requiredText(Object? value, String label, int maxLength) {
    final String? text = _optionalText(value, label, maxLength);
    if (text == null || text.isEmpty) {
      throw FormatException('$label harus diisi.');
    }
    return text;
  }

  static String? _optionalText(Object? value, String label, int maxLength) {
    if (value == null) return null;
    if (value is! String || value.length > maxLength) {
      throw FormatException('$label tidak valid atau terlalu panjang.');
    }
    return value.trim();
  }

  static List<String> _textList(Object? value, String label) {
    if (value == null) return <String>[];
    if (value is! List || value.length > 8) {
      throw FormatException('$label tidak valid.');
    }
    return value.map((Object? item) {
      final String? text = _optionalText(item, label, 180);
      if (text == null || text.isEmpty) {
        throw FormatException('$label tidak boleh kosong.');
      }
      return text;
    }).toList(growable: false);
  }

  static List<int> _parseWeekdays(Object? value, Set<int> fallback) {
    if (value == null) {
      return fallback.isEmpty ? <int>[1, 3, 5] : fallback.toList()..sort();
    }
    if (value is! List || value.length > 7) {
      throw const FormatException('Daftar hari latihan tidak valid.');
    }
    final Set<int> result = <int>{};
    for (final Object? item in value) {
      final int day = _integer(item, 'Hari latihan');
      if (day < 1 || day > 7 || !result.add(day)) {
        throw const FormatException('Hari latihan harus unik dan bernilai 1–7.');
      }
    }
    return result.toList()..sort();
  }

  static IntervalRunPlan _parseInterval(
    Object? value,
    String dateKey,
    int durationMinutes,
  ) {
    if (value is! Map) {
      throw FormatException('Interval pada $dateKey tidak valid.');
    }
    final Map<String, dynamic> json = Map<String, dynamic>.from(value);
    final int work = _integer(json['workSeconds'], 'Durasi interval');
    final int recovery = _integer(json['recoverySeconds'], 'Durasi pemulihan');
    final int repetitions = _integer(json['repetitions'], 'Jumlah ulangan');
    if (work < 5 || work > 3600 || recovery < 5 || recovery > 3600 ||
        repetitions < 1 || repetitions > 30) {
      throw FormatException('Pengaturan interval pada $dateKey berada di luar batas.');
    }
    IntervalMeasure? measure;
    for (final IntervalMeasure candidate in IntervalMeasure.values) {
      if (candidate.name == json['measure']) {
        measure = candidate;
        break;
      }
    }
    if (json['measure'] != null && measure == null) {
      throw FormatException('Jenis pengukuran interval pada $dateKey tidak valid.');
    }
    final double workDistance =
        (json['workDistanceMeters'] as num?)?.toDouble() ?? 400;
    final double recoveryDistance =
        (json['recoveryDistanceMeters'] as num?)?.toDouble() ?? 200;
    if (!workDistance.isFinite || !recoveryDistance.isFinite ||
        workDistance <= 0 || recoveryDistance <= 0 ||
        workDistance > 10000 || recoveryDistance > 10000) {
      throw FormatException('Jarak interval pada $dateKey tidak valid.');
    }
    final int totalIntervalSeconds = (work + recovery) * repetitions;
    if (totalIntervalSeconds > durationMinutes * 60) {
      throw FormatException('Total interval pada $dateKey melebihi durasi sesi.');
    }
    return IntervalRunPlan(
      workSeconds: work,
      recoverySeconds: recovery,
      repetitions: repetitions,
      measure: measure ?? IntervalMeasure.time,
      workDistanceMeters: workDistance,
      recoveryDistanceMeters: recoveryDistance,
    );
  }

  static String _dateKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
