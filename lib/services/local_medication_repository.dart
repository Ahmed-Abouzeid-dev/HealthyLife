import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/medication.dart';
import 'account_scope.dart';
import 'app_feedback.dart';
import 'medication_repository.dart';
import 'serial_queue.dart';
import 'storage/safe_json_store.dart';

/// Medications and their taken doses on this device, scoped to the account.
///
/// The limits are the API's own (`SaveMedicationDto`): a name up to 150
/// characters, a dose up to 100, and one to twenty "HH:mm" times.
class LocalMedicationRepository implements MedicationRepository {
  static const int nameMax = 150;
  static const int doseMax = 100;
  static const int noteMax = 500;
  static const int timesMax = 20;

  static final RegExp _timeShape = RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$');

  static String get _key => AccountScope.key('healthylife.medications.v1');

  final SerialQueue _queue = SerialQueue();

  SafeJsonStore? _safe;
  Future<SafeJsonStore> get _safeStore async => _safe ??= SafeJsonStore(
    backend: SharedPrefsBackend(await SharedPreferences.getInstance()),
  );

  @override
  Future<List<Medication>> getMedications() async {
    final SafeJsonStore safe = await _safeStore;
    final List<Object?>? decoded = await safe.readList(_key, area: 'الأدوية');
    if (decoded == null) return <Medication>[];

    final List<Medication> medications = <Medication>[];
    for (final Object? item in decoded) {
      if (item is! Map) continue;
      try {
        final Medication medication = Medication.fromJson(
          Map<String, dynamic>.from(item),
        );
        if (medication.id.isNotEmpty && medication.name.isNotEmpty) {
          medications.add(medication);
        }
      } catch (error) {
        AppLog.warn('lib/services/local_medication_repository.dart', error);
      }
    }
    return medications;
  }

  Future<void> _save(List<Medication> medications) async {
    final SafeJsonStore safe = await _safeStore;
    await safe.write(
      _key,
      jsonEncode(medications.map((Medication item) => item.toJson()).toList()),
      area: 'الأدوية',
    );
  }

  @override
  Future<Medication> addMedication({
    required String name,
    required String dose,
    required List<String> times,
    String? note,
    bool remind = true,
  }) => _queue.run(() async {
    final String cleanName = name.trim();
    final String cleanDose = dose.trim();
    final List<String> cleanTimes = _cleanTimes(times);
    _check(name: cleanName, dose: cleanDose, times: cleanTimes, note: note);

    final DateTime now = DateTime.now();
    final Medication medication = Medication(
      id: 'med-${now.microsecondsSinceEpoch}',
      name: cleanName,
      dose: cleanDose,
      times: cleanTimes,
      note: (note ?? '').trim().isEmpty ? null : note!.trim(),
      remind: remind,
    );
    final List<Medication> medications = await getMedications();
    medications.add(medication);
    await _save(medications);
    return medication;
  });

  @override
  Future<void> updateMedication(Medication medication) => _queue.run(() async {
    _check(
      name: medication.name.trim(),
      dose: medication.dose.trim(),
      times: _cleanTimes(medication.times),
      note: medication.note,
    );
    final List<Medication> medications = await getMedications();
    final int index = medications.indexWhere(
      (Medication item) => item.id == medication.id,
    );
    if (index == -1) throw StateError('Medication was not found.');
    medications[index] = medication;
    await _save(medications);
  });

  @override
  Future<void> deleteMedication(String id) => _queue.run(() async {
    final List<Medication> medications = await getMedications();
    medications.removeWhere((Medication item) => item.id == id);
    await _save(medications);
  });

  @override
  Future<void> logDose({
    required String medicationId,
    required DateTime date,
    required String time,
  }) => _queue.run(() async {
    final List<Medication> medications = await getMedications();
    final int index = medications.indexWhere(
      (Medication item) => item.id == medicationId,
    );
    if (index == -1) throw StateError('Medication was not found.');
    final Medication medication = medications[index];
    final DateTime day = DateTime(date.year, date.month, date.day);
    final List<MedicationDose> doses = medication.doses
        .where(
          (MedicationDose dose) =>
              !(dose.time == time &&
                  dose.date.year == day.year &&
                  dose.date.month == day.month &&
                  dose.date.day == day.day),
        )
        .toList();
    doses.add(
      MedicationDose(
        id: 'dose-${DateTime.now().microsecondsSinceEpoch}',
        date: day,
        time: time,
        takenAt: DateTime.now(),
      ),
    );
    medications[index] = medication.copyWith(doses: doses);
    await _save(medications);
  });

  /// Sorted, de-duplicated "HH:mm" values, in the order they were given.
  static List<String> _cleanTimes(List<String> times) {
    final List<String> clean = <String>[];
    for (final String time in times) {
      final String value = time.trim();
      if (value.isEmpty || clean.contains(value)) continue;
      clean.add(value);
    }
    clean.sort();
    return clean;
  }

  void _check({
    required String name,
    required String dose,
    required List<String> times,
    String? note,
  }) {
    if (name.isEmpty || name.length > nameMax) {
      throw ArgumentError.value(name, 'name', 'empty or longer than 150');
    }
    if (dose.isEmpty || dose.length > doseMax) {
      throw ArgumentError.value(dose, 'dose', 'empty or longer than 100');
    }
    if (times.isEmpty || times.length > timesMax) {
      throw ArgumentError.value(times, 'times', 'needs 1-20 times');
    }
    for (final String time in times) {
      if (!_timeShape.hasMatch(time)) {
        throw ArgumentError.value(time, 'times', 'not HH:mm');
      }
    }
    if (note != null && note.trim().length > noteMax) {
      throw ArgumentError.value(note, 'note', 'longer than 500');
    }
  }
}
