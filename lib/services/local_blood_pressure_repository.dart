import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/vitals.dart';
import 'vitals_delete_outcome.dart';
import 'account_scope.dart';
import 'app_feedback.dart';
import 'blood_pressure_repository.dart';
import 'serial_queue.dart';
import 'storage/safe_json_store.dart';

/// Blood-pressure readings on this device, scoped to the signed-in account.
///
/// Every write reads the whole list, changes it and writes it back, so the
/// writes run one at a time through [SerialQueue] and a fast double tap cannot
/// make one reading overwrite another.
class LocalBloodPressureRepository implements BloodPressureRepository {
  static const int systolicMin = 50;
  static const int systolicMax = 300;
  static const int diastolicMin = 30;
  static const int diastolicMax = 200;
  static const int pulseMin = 20;
  static const int pulseMax = 250;

  static String get _key =>
      AccountScope.key('healthylife.bloodPressure.readings.v1');

  final SerialQueue _queue = SerialQueue();

  SafeJsonStore? _safe;
  Future<SafeJsonStore> get _safeStore async => _safe ??= SafeJsonStore(
    backend: SharedPrefsBackend(await SharedPreferences.getInstance()),
  );

  @override
  Future<List<BloodPressureReading>> getReadings() async {
    final SafeJsonStore safe = await _safeStore;
    final List<Object?>? decoded = await safe.readList(_key, area: 'الضغط');
    if (decoded == null) return <BloodPressureReading>[];

    final List<BloodPressureReading> readings = <BloodPressureReading>[];
    for (final Object? item in decoded) {
      if (item is! Map) continue;
      try {
        final BloodPressureReading reading = BloodPressureReading.fromJson(
          Map<String, dynamic>.from(item),
        );
        if (reading.id.isNotEmpty && reading.systolic > 0) readings.add(reading);
      } catch (error) {
        AppLog.warn('lib/services/local_blood_pressure_repository.dart', error);
        // Skip one malformed row but keep the rest of the history.
      }
    }
    readings.sort(
      (BloodPressureReading a, BloodPressureReading b) =>
          b.measuredAt.compareTo(a.measuredAt),
    );
    return readings;
  }

  Future<void> _save(List<BloodPressureReading> readings) async {
    final SafeJsonStore safe = await _safeStore;
    await safe.write(
      _key,
      jsonEncode(
        readings.map((BloodPressureReading item) => item.toJson()).toList(),
      ),
      area: 'الضغط',
    );
  }

  @override
  Future<BloodPressureReading> addReading({
    required int systolic,
    required int diastolic,
    required DateTime measuredAt,
    int? pulse,
    String? note,
  }) => _queue.run(() async {
    _check(systolic: systolic, diastolic: diastolic, pulse: pulse);
    final DateTime now = DateTime.now();
    final BloodPressureReading reading = BloodPressureReading(
      id: 'bp-${now.microsecondsSinceEpoch}',
      systolic: systolic,
      diastolic: diastolic,
      pulse: pulse,
      measuredAt: measuredAt,
      note: (note ?? '').trim().isEmpty ? null : note!.trim(),
    );
    final List<BloodPressureReading> readings = await getReadings();
    readings.add(reading);
    await _save(readings);
    return reading;
  });

  @override
  Future<VitalsDeleteOutcome> deleteReading(String id) => _queue.run(() async {
    final List<BloodPressureReading> readings = await getReadings();
    readings.removeWhere((BloodPressureReading reading) => reading.id == id);
    await _save(readings);
    return VitalsDeleteOutcome.deleted;
  });

  @override
  Future<BloodPressureReading?> getLatest() async {
    final List<BloodPressureReading> readings = await getReadings();
    return readings.isEmpty ? null : readings.first;
  }

  void _check({required int systolic, required int diastolic, int? pulse}) {
    if (systolic < systolicMin || systolic > systolicMax) {
      throw ArgumentError.value(systolic, 'systolic', 'outside 50-300');
    }
    if (diastolic < diastolicMin || diastolic > diastolicMax) {
      throw ArgumentError.value(diastolic, 'diastolic', 'outside 30-200');
    }
    if (pulse != null && (pulse < pulseMin || pulse > pulseMax)) {
      throw ArgumentError.value(pulse, 'pulse', 'outside 20-250');
    }
  }
}
