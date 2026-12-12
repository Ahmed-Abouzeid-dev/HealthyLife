import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/medical_history.dart';
import 'account_scope.dart';
import 'app_feedback.dart';
import 'medical_history_repository.dart';
import 'serial_queue.dart';
import 'storage/safe_json_store.dart';

/// The medical history on this device, scoped to the signed-in account.
class LocalMedicalHistoryRepository implements MedicalHistoryRepository {
  static String get _key => AccountScope.key('healthylife.medicalHistory.v1');

  final SerialQueue _queue = SerialQueue();

  SafeJsonStore? _safe;
  Future<SafeJsonStore> get _safeStore async => _safe ??= SafeJsonStore(
    backend: SharedPrefsBackend(await SharedPreferences.getInstance()),
  );

  @override
  Future<MedicalHistory> getHistory() async {
    final SafeJsonStore safe = await _safeStore;
    final Map<String, Object?>? decoded = await safe.readMap(
      _key,
      area: 'التاريخ المرضي',
    );
    if (decoded == null) return MedicalHistory.empty;
    try {
      return MedicalHistory.fromJson(Map<String, dynamic>.from(decoded));
    } catch (error) {
      AppLog.warn('lib/services/local_medical_history_repository.dart', error);
      return MedicalHistory.empty;
    }
  }

  @override
  Future<void> save(MedicalHistory history) => _queue.run(() async {
    final SafeJsonStore safe = await _safeStore;
    await safe.write(
      _key,
      jsonEncode(history.toJson()),
      area: 'التاريخ المرضي',
    );
  });
}
