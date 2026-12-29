import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../ai_coach/training_data_export_service.dart';
import 'training_plan_service.dart';
import 'training_plan_repository.dart';

class AiTrainingPlanExportService {
  AiTrainingPlanExportService._();

  static Future<Uri?> saveRequestFile({
    required TrainingPlanRequest request,
    required String additionalNeeds,
  }) async {
    final List<Map<String, Object?>> sessions =
        await TrainingDataExportService.getSafeSessionData();
    final List<TrainingEffort> feedback =
        await TrainingPlanRepository.instance.getRecentEfforts(limit: 10);
    final SavedTrainingPlan? activePlan =
        await TrainingPlanRepository.instance.getCurrentPlan();
    if (request.reviseCurrentPlan && activePlan == null) {
      throw StateError('Tidak ada rencana aktif yang dapat diperbarui.');
    }
    final List<TrainingPlanDay> activeDays =
        request.reviseCurrentPlan && activePlan != null
            ? await TrainingPlanRepository.instance.getDays(activePlan.id)
            : <TrainingPlanDay>[];
    final String requestId =
        'vs_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    final DateTime exportTime = DateTime.now();
    final String fileName =
        'voltstride-ai-request-${_dateKey(exportTime)}-'
        '${exportTime.hour.toString().padLeft(2, '0')}'
        '${exportTime.minute.toString().padLeft(2, '0')}'
        '${exportTime.second.toString().padLeft(2, '0')}.json';
    final Map<String, Object?> payload = <String, Object?>{
      'prompt': _buildPrompt(requestId),
      'format': 'voltstride-ai-training-request',
      'version': 1,
      'requestId': requestId,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'privacy': <String, Object?>{
        'profileIncluded': false,
        'nameIncluded': false,
        'emailIncluded': false,
        'birthDateIncluded': false,
        'heightIncluded': false,
        'weightIncluded': false,
        'gpsIncluded': false,
        'routeIncluded': false,
        'exactSessionTimesIncluded': false,
        'notesIncluded': false,
        'rawSamplesIncluded': false,
        'userEnteredNeedsIncluded': true,
        'existingPlanScheduleIncluded': request.reviseCurrentPlan,
        'includedData': <String>[
          'calendar date',
          'activity type',
          'distance',
          'elapsed and moving duration',
          'average pace and speed',
          'average heart rate',
          'steps and cadence when available',
          'elevation gain and descent when available',
        ],
      },
      'userRequest': <String, Object?>{
        'requestType': request.reviseCurrentPlan ? 'revise_existing_plan' : 'new_plan',
        'goal': request.goal.name,
        'startDate': _dateKey(request.startDate),
        'durationDays': request.durationDays,
        'trainingWeekdays': request.trainingWeekdays,
        'sessionTime': <String, int>{
          'hour': request.sessionHour,
          'minute': request.sessionMinute,
        },
        'maximumSessionMinutes': request.sessionMinutes,
        'target': <String, Object?>{
          'distanceKm': request.targetDistanceKm,
          'paceSecondsPerKm': request.targetPaceSecondsPerKm,
          'finishMinutes': request.targetFinishMinutes,
          'vo2Max': request.targetVo2Max,
        },
        'additionalNeeds': additionalNeeds.trim(),
      },
      'existingPlan': request.reviseCurrentPlan && activePlan != null
          ? <String, Object?>{
              'goal': activePlan.goal.name,
              'startDate': _dateKey(activePlan.startDate),
              'endDate': _dateKey(activePlan.endDate),
              'durationDays': activePlan.durationDays,
              'days': activeDays.map((TrainingPlanDay day) => <String, Object?>{
                'date': _dateKey(day.date),
                'activityType': day.activityType.name,
                'durationMinutes': day.durationMinutes,
                'intensity': day.intensity,
                'isRestDay': day.isRestDay,
                'completed': day.completed,
                'notCompleted': day.notCompleted,
                'effort': day.effort?.name,
                'targetDistanceKm': day.targetDistanceKm,
                'targetPaceSecondsPerKm': day.targetPaceSecondsPerKm,
                'targetElevationGainMeters': day.targetElevationGainMeters,
                'intervalPlan': day.intervalPlan?.toJson(),
              }).toList(growable: false),
            }
          : null,
      'trainingHistory': <String, Object?>{
        'sessionCount': sessions.length,
        'scope': 'all available training sessions',
        'sessions': sessions,
        'recentEffortFeedback': feedback.map((TrainingEffort value) => value.name).toList(growable: false),
      },
    };

    final List<int> encoded = utf8.encode(
      const JsonEncoder.withIndent('  ').convert(payload),
    );
    return FilePicker.saveFile(
      fileName: fileName,
      bytes: Uint8List.fromList(encoded),
      mimeType: 'application/json',
      dialogTitle: 'Simpan paket permintaan latihan AI',
    );
  }

  static String _buildPrompt(String requestId) => '''
Anda bertugas menyusun rencana latihan berdasarkan permintaan dan riwayat latihan di file ini. Baca seluruh objek JSON, terutama userRequest dan trainingHistory. Jangan mengarang data yang tidak tersedia.

Buat SATU rencana latihan yang realistis, bertahap, dan sesuai riwayat pengguna. Perhatikan tujuan, target, tanggal mulai, durasi program, pilihan hari latihan, batas durasi sesi, serta kebutuhan tambahan. Jika userRequest.requestType bernilai revise_existing_plan dan existingPlan tersedia, revisi beban dan sesi yang belum selesai berdasarkan jadwal serta evaluasi yang ada; jangan mengulang sesi yang telah completed. Jika requestType bernilai new_plan, susun program baru berdasarkan riwayat latihan. Gunakan riwayat untuk memperkirakan tingkat latihan yang masuk akal. Jika data terlalu sedikit, jelaskan keterbatasannya di summary dan mulai dari beban konservatif.

Gunakan persis startDate, durationDays, trainingWeekdays, sessionTime, maximumSessionMinutes, goal, dan target dari userRequest; jangan mengganti target atau tanggal pilihan pengguna. trainingWeekdays memakai angka 1=Senin sampai 7=Minggu. Patuhi hari latihan yang dipilih pengguna; jangan menjadwalkan sesi pada weekday yang tidak dipilih. Pertimbangkan recentEffortFeedback jika tersedia. Pilih jenis sesi yang relevan. Program boleh memuat lari, berjalan, bersepeda, pemulihan, dan latihan kekuatan atau mobilitas sederhana dengan gerakan yang sesuai usia dan beban terkendali. Representasikan latihan kekuatan atau mobilitas menggunakan activityType hiit, lalu jelaskan gerakan, set, repetisi atau durasi, waktu istirahat, pemanasan, dan pendinginan secara jelas di description. Untuk lari/bersepeda, jelaskan jarak atau durasi, pace atau intensitas yang dituju jika datanya cukup, pemanasan, bagian utama, dan pendinginan. Target elevasi hanya diisi jika relevan dan dapat diperkirakan dari permintaan; jangan mengarang data rute.

Utamakan peningkatan bertahap, hari pemulihan, teknik yang benar, dan intensitas yang dapat dikendalikan. Rencana harus sesuai usia remaja: utamakan latihan moderat, teknik, pemulihan, dan pendampingan orang dewasa yang kompeten. Jangan menyarankan tes maksimal, latihan sampai kelelahan ekstrem, lonjakan beban mendadak, beban kekuatan maksimal, target penurunan berat badan, suplemen, atau target yang tidak didukung riwayat. Jangan memberikan diagnosis atau menjanjikan hasil VO2max/pace tertentu.

Keluaran harus berupa SATU objek JSON valid saja, tanpa Markdown, tanpa code fence, dan tanpa teks pembuka/penutup. Gunakan format berikut. Pastikan days memuat tepat satu entri untuk SETIAP tanggal dari startDate sampai tanggal terakhir, termasuk hari pemulihan. Objek hari di contoh adalah pola satu entri; ulangi dengan tanggal dan rincian yang sesuai sampai semua durationDays tanggal terisi. Jangan mengubah requestId.

{
  "format": "voltstride-ai-training-plan",
  "version": 1,
  "requestId": "$requestId",
  "plan": {
    "title": "Nama rencana",
    "summary": "Ringkasan alasan dan pendekatan berdasarkan data",
    "goal": "endurance | pace | vo2max",
    "startDate": "YYYY-MM-DD",
    "durationDays": 7,
    "sessionMinutes": 30,
    "sessionHour": 7,
    "sessionMinute": 0,
    "trainingWeekdays": [1, 3, 5],
    "target": {
      "distanceKm": null,
      "paceSecondsPerKm": null,
      "finishMinutes": null,
      "vo2Max": null
    },
    "loadDescription": "Penjelasan beban dan pemulihan",
    "advantages": ["Kelebihan rencana"],
    "disadvantages": ["Batasan atau hal yang perlu diperhatikan"]
  },
  "days": [
    {
      "date": "YYYY-MM-DD",
      "title": "Nama sesi",
      "description": "Instruksi lengkap: pemanasan, bagian utama, target, jeda, pendinginan, dan modifikasi yang aman",
      "activityType": "run | walk | cycle | hiit",
      "durationMinutes": 30,
      "intensity": "Ringan | Sedang | Terarah",
      "isRestDay": false,
      "targetDistanceKm": null,
      "targetPaceSecondsPerKm": null,
      "targetElevationGainMeters": null,
      "intervalPlan": null
    }
  ]
}

Untuk sesi interval lari, intervalPlan boleh berisi workSeconds, recoverySeconds, repetitions, measure (time atau distance), workDistanceMeters, dan recoveryDistanceMeters. Jika tidak menggunakan interval, isi null. Untuk hari pemulihan, isRestDay true, durationMinutes 0, dan description berisi saran pemulihan ringan.

Batasan format: goal hanya endurance/pace/vo2max; activityType hanya run/walk/cycle/hiit; durationDays harus sama dengan permintaan dan salah satu 7, 14, 21, atau 28; tanggal harus berurutan tanpa duplikasi; setiap sesi harus memiliki instruksi yang dapat dipahami pengguna. Hari latihan di luar weekdays terpilih harus menjadi hari pemulihan. Durasi sesi aktif tidak boleh melebihi sessionMinutes. title maksimal 80 karakter, description maksimal 2500 karakter, summary dan loadDescription maksimal 1000 karakter, advantages dan disadvantages maksimal 8 butir dengan 180 karakter per butir. Field target yang tidak relevan harus null. Untuk interval, measure hanya time atau distance. Jangan masukkan nama, email, tanggal lahir, berat/tinggi badan, GPS, rute, atau informasi identitas apa pun pada keluaran. Jangan menambahkan detail pribadi dari teks kebutuhan tambahan.
'''.trim();

  static String _dateKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
