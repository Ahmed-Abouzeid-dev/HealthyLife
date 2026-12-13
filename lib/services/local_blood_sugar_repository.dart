import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/vitals.dart';
import 'vitals_delete_outcome.dart';
import 'account_scope.dart';
import 'app_feedback.dart';
import 'blood_sugar_repository.dart';
import 'serial_queue.dart';
import 'storage/safe_json_store.dart';

/// Blood-sugar readings on this device, scoped to the signed-in account.
///
/// The unit is fixed at mg/dL, which is what the product decision and the
/// screen say, so a reading is never stored in a unit the list does not show.
class LocalBloodSugarRepository implements BloodSugarRepository {
  static const double valueMin = 0.1;
  static const double valueMax = 1000;

  static String get _key =>
      AccountScope.key('healthylife.bloodSugar.readings.v1');

  final SerialQueue _queue = SerialQueue();

  SafeJsonStore? _safe;
  Future<SafeJsonStore> get _safeStore async => _safe ??= SafeJsonStore(
    backend: SharedPrefsBackend(await SharedPreferences.getInstance()),
  );

  @override
  Future<List<BloodSugarReading>> getReadings() async {
    final SafeJsonStore safe = await _safeStore;
    final List<Object?>? decoded = await safe.readList(_key, area: 'السكر');
    if (decoded == null) return <BloodSugarReading>[];

    final List<BloodSugarReading> readings = <BloodSugarReading>[];
    for (final Object? item in decoded) {
      if (item is! Map) continue;
      try {
        final BloodSugarReading reading = BloodSugarReading.fromJson(
          Map<String, dynamic>.from(item),
        );
        if (reading.id.isNotEmpty && reading.value > 0) readings.add(reading);
      } catch (error) {
        AppLog.warn('lib/services/local_blood_sugar_repository.dart', error);
      }
    }
    readings.sort(
      (BloodSugarReading a, BloodSugarReading b) =>
          b.measuredAt.compareTo(a.measuredAt),
    );
    return readings;
  }

  Future<void> _save(List<BloodSugarReading> readings) async {
    final SafeJsonStore safe = await _safeStore;
    await safe.write(
      _key,
      jsonEncode(
        readings.map((BloodSugarReading item) => item.toJson()).toList(),
      ),
      area: 'السكر',
    );
  }

  @override
  Future<BloodSugarReading> addReading({
    required double value,
    required BloodSugarContext context,
    required DateTime measuredAt,
    String? note,
  }) => _queue.run(() async {
    if (value.isNaN || value < valueMin || value > valueMax) {
      throw ArgumentError.value(value, 'value', 'outside 0.1-1000');
    }
    final DateTime now = DateTime.now();
    final BloodSugarReading reading = BloodSugarReading(
      id: 'sugar-${now.microsecondsSinceEpoch}',
      value: double.parse(value.toStringAsFixed(1)),
      context: context,
      measuredAt: measuredAt,
      note: (note ?? '').trim().isEmpty ? null : note!.trim(),
    );
    final List<BloodSugarReading> readings = await getReadings();
    readings.add(reading);
    await _save(readings);
    return reading;
  });

  @override
  Future<VitalsDeleteOutcome> deleteReading(String id) => _queue.run(() async {
    final List<BloodSugarReading> readings = await getReadings();
    readings.removeWhere((BloodSugarReading reading) => reading.id == id);
    await _save(readings);
    return VitalsDeleteOutcome.deleted;
  });

  @override
  Future<BloodSugarReading?> getLatest() async {
    final List<BloodSugarReading> readings = await getReadings();
    return readings.isEmpty ? null : readings.first;
  }
}
