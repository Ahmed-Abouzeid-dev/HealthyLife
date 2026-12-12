import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/medical_history.dart';
import 'package:healthylife/models/medication.dart';
import 'package:healthylife/models/vitals.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_sync.dart';
import 'package:healthylife/services/api/server_blood_pressure_repository.dart';
import 'package:healthylife/services/api/server_blood_sugar_repository.dart';
import 'package:healthylife/services/api/server_medical_history_repository.dart';
import 'package:healthylife/services/api/server_medication_repository.dart';
import 'package:healthylife/services/api/api_action_result.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/local_blood_pressure_repository.dart';
import 'package:healthylife/services/local_blood_sugar_repository.dart';
import 'package:healthylife/services/local_medical_history_repository.dart';
import 'package:healthylife/services/local_medication_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ApiConfig _config = ApiConfig(baseUrl: 'https://api.test');

const Account _account = Account(
  id: 'user-42',
  email: 'a@b.com',
  fullName: 'Ahmed Abouzeid',
  phoneNumber: '01013540817',
  dateOfBirth: '2004-05-06',
  salt: '',
  passwordHash: '',
  createdAt: '2026-12-11T00:00:00',
);

class _FakeAuth implements AuthService {
  _FakeAuth(this.account);

  final Account? account;

  @override
  Account? get currentAccount => account;

  @override
  bool get isServerConnected => true;

  @override
  Duration get pauseRemaining => Duration.zero;

  @override
  String? lastSessionIssue;

  @override
  void clearSessionIssue() => lastSessionIssue = null;

  @override
  Future<Account?> restoreSession() async => account;

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async => const AuthResult(ok: false);

  @override
  Future<AuthResult> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String dateOfBirth,
    required String password,
  }) async => const AuthResult(ok: false);

  @override
  Future<AuthResult> verifyRegistrationOtp({
    required String email,
    required String otp,
  }) async => const AuthResult(ok: false);

  @override
  Future<AuthResult> resendRegistrationOtp({required String email}) async =>
      const AuthResult(ok: false);

  @override
  Future<AuthResult> signInWithGoogle({required bool rememberMe}) async =>
      const AuthResult(ok: false, error: AuthError.googleUnavailable);

  @override
  Future<ApiActionResult> requestPasswordReset({required String email}) async =>
      const ApiActionResult(ok: false);

  @override
  Future<ApiActionResult> verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) async => const ApiActionResult(ok: false);

  @override
  Future<ApiActionResult> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async => const ApiActionResult(ok: false);

  @override
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async => false;

  @override
  Future<void> signOut() async {}

  @override
  Future<bool> deleteCurrentAccount({required String password}) async => false;
}

class _Calls {
  _Calls({this.status = 200, this.data});

  final int status;
  final Object? data;
  final List<http.Request> requests = <http.Request>[];

  ApiSync get sync => ApiSync(
    client: ApiClient(
      config: _config,
      httpClient: MockClient((http.Request request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(<String, Object?>{
            'succeeded': status < 400,
            if (data != null) 'data': data,
          }),
          status,
          headers: <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      }),
    ),
  );
}

/// A client that never answers, the way a phone with no network behaves.
class _Offline {
  int attempts = 0;

  ApiSync get sync => ApiSync(
    client: ApiClient(
      config: _config,
      httpClient: MockClient((http.Request request) async {
        attempts++;
        throw http.ClientException('offline');
      }),
    ),
  );
}

Map<String, Object?> _body(http.Request request) =>
    jsonDecode(request.body) as Map<String, Object?>;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
    AuthService.instance = _FakeAuth(_account);
  });

  tearDown(() {
    AuthService.instance = LocalAuthService();
    ApiSync.instance = ApiSync();
    AccountScope.set(null);
  });

  group('blood pressure on the device', () {
    test('a reading is stored and read back on a new instance', () async {
      final LocalBloodPressureRepository repository =
          LocalBloodPressureRepository();
      await repository.addReading(
        systolic: 128,
        diastolic: 84,
        measuredAt: DateTime(2026, 12, 12, 8),
        pulse: 72,
        note: 'بعد المشي',
      );

      final List<BloodPressureReading> readings =
          await LocalBloodPressureRepository().getReadings();
      expect(readings.length, 1);
      expect(readings.single.valueText, '128/84');
      expect(readings.single.pulse, 72);
      expect(readings.single.note, 'بعد المشي');
    });

    test('newest first', () async {
      final LocalBloodPressureRepository repository =
          LocalBloodPressureRepository();
      await repository.addReading(
        systolic: 120,
        diastolic: 80,
        measuredAt: DateTime(2026, 12, 10, 8),
      );
      await repository.addReading(
        systolic: 130,
        diastolic: 85,
        measuredAt: DateTime(2026, 12, 12, 8),
      );

      final List<BloodPressureReading> readings = await repository.getReadings();
      expect(readings.first.systolic, 130);
      expect((await repository.getLatest())!.systolic, 130);
    });

    test('a reading outside the API range is refused', () async {
      final LocalBloodPressureRepository repository =
          LocalBloodPressureRepository();
      expect(
        () => repository.addReading(
          systolic: 400,
          diastolic: 80,
          measuredAt: DateTime.now(),
        ),
        throwsArgumentError,
      );
      expect(
        () => repository.addReading(
          systolic: 120,
          diastolic: 10,
          measuredAt: DateTime.now(),
        ),
        throwsArgumentError,
      );
    });
  });

  group('blood sugar on the device', () {
    test('a reading keeps its context and the mg/dL unit', () async {
      final LocalBloodSugarRepository repository =
          LocalBloodSugarRepository();
      await repository.addReading(
        value: 104,
        context: BloodSugarContext.fasting,
        measuredAt: DateTime(2026, 12, 12, 7, 30),
      );

      final List<BloodSugarReading> readings =
          await LocalBloodSugarRepository().getReadings();
      expect(readings.single.value, 104);
      expect(readings.single.unit, 'mg/dL');
      expect(readings.single.context, BloodSugarContext.fasting);
      expect(readings.single.valueText, '104');
    });

    test('a value of zero is refused', () async {
      expect(
        () => LocalBloodSugarRepository().addReading(
          value: 0,
          context: BloodSugarContext.random,
          measuredAt: DateTime.now(),
        ),
        throwsArgumentError,
      );
    });
  });

  group('medical history on the device', () {
    test('the four lists are saved and read back', () async {
      final LocalMedicalHistoryRepository repository =
          LocalMedicalHistoryRepository();
      await repository.save(
        const MedicalHistory(
          allergies: <String>['البنسلين'],
          conditions: <String>['السكري'],
          surgeries: <String>['استئصال الزائدة'],
          family: <String>['أمراض القلب'],
        ),
      );

      final MedicalHistory history =
          await LocalMedicalHistoryRepository().getHistory();
      expect(history.allergies, <String>['البنسلين']);
      expect(history.conditions, <String>['السكري']);
      expect(history.surgeries, <String>['استئصال الزائدة']);
      expect(history.family, <String>['أمراض القلب']);
      expect(history.isEmpty, isFalse);
    });

    test('an item is not added twice and removal works', () {
      const MedicalHistory history = MedicalHistory(
        allergies: <String>['البنسلين'],
      );
      final MedicalHistory twice = history
          .withAdded(MedicalHistoryGroup.allergies, 'البنسلين')
          .withAdded(MedicalHistoryGroup.allergies, '  ');
      expect(twice.allergies, <String>['البنسلين']);
      expect(
        twice.withRemoved(MedicalHistoryGroup.allergies, 'البنسلين').isEmpty,
        isTrue,
      );
    });
  });

  group('medications on the device', () {
    test('a medication keeps its times and its doses', () async {
      final LocalMedicationRepository repository = LocalMedicationRepository();
      final medication = await repository.addMedication(
        name: 'فيتامين د 1000',
        dose: 'حبة واحدة',
        times: <String>['20:00', '08:00'],
        note: 'بعد الأكل',
      );

      expect(medication.times, <String>['08:00', '20:00']);
      final List<Medication> saved =
          await LocalMedicationRepository().getMedications();
      expect(saved.single.name, 'فيتامين د 1000');
      expect(saved.single.note, 'بعد الأكل');
      expect(saved.single.remind, isTrue);
    });

    test('the same dose on the same day counts once', () async {
      final LocalMedicationRepository repository = LocalMedicationRepository();
      final medication = await repository.addMedication(
        name: 'أوميغا 3',
        dose: 'كبسولة',
        times: <String>['13:00'],
      );
      final DateTime day = DateTime(2026, 12, 12, 15);
      await repository.logDose(
        medicationId: medication.id,
        date: day,
        time: '13:00',
      );
      await repository.logDose(
        medicationId: medication.id,
        date: day,
        time: '13:00',
      );

      final Medication saved = (await repository.getMedications()).single;
      expect(saved.doses.length, 1);
      expect(saved.takenToday(day), 1);
    });

    test('a medication without a time is refused', () async {
      expect(
        () => LocalMedicationRepository().addMedication(
          name: 'دواء',
          dose: 'حبة',
          times: const <String>[],
        ),
        throwsArgumentError,
      );
      expect(
        () => LocalMedicationRepository().addMedication(
          name: 'دواء',
          dose: 'حبة',
          times: const <String>['25:00'],
        ),
        throwsArgumentError,
      );
    });

    test('deleting a medication removes it and its doses', () async {
      final LocalMedicationRepository repository = LocalMedicationRepository();
      final medication = await repository.addMedication(
        name: 'دواء',
        dose: 'حبة',
        times: <String>['09:00'],
      );
      await repository.deleteMedication(medication.id);
      expect(await repository.getMedications(), isEmpty);
    });
  });

  group('the server copy', () {
    test('a pressure reading is posted with its values', () async {
      final _Calls calls = _Calls(data: <String, Object?>{'id': 3});
      final ServerBloodPressureRepository repository =
          ServerBloodPressureRepository(
            local: LocalBloodPressureRepository(),
            sync: calls.sync,
          );
      await repository.addReading(
        systolic: 120,
        diastolic: 80,
        measuredAt: DateTime(2026, 12, 12, 9),
        pulse: 70,
      );

      expect(calls.requests.single.method, 'POST');
      expect(calls.requests.single.url.path, '/api/blood-pressure');
      final Map<String, Object?> body = _body(calls.requests.single);
      expect(body['systolic'], 120);
      expect(body['diastolic'], 80);
      expect(body['pulse'], 70);
      expect(body['measuredAt'], isA<String>());
    });

    test('sugar is posted in mg/dL with its context', () async {
      final _Calls calls = _Calls(data: <String, Object?>{'id': 4});
      final ServerBloodSugarRepository repository = ServerBloodSugarRepository(
        local: LocalBloodSugarRepository(),
        sync: calls.sync,
      );
      await repository.addReading(
        value: 96,
        context: BloodSugarContext.afterMeal,
        measuredAt: DateTime(2026, 12, 12, 13),
      );

      final Map<String, Object?> body = _body(calls.requests.single);
      expect(calls.requests.single.url.path, '/api/blood-sugar');
      expect(body['value'], 96);
      expect(body['unit'], 'mg/dL');
      expect(body['context'], 'afterMeal');
    });

    test('the history is sent whole', () async {
      final _Calls calls = _Calls(data: <String, Object?>{});
      final ServerMedicalHistoryRepository repository =
          ServerMedicalHistoryRepository(
            local: LocalMedicalHistoryRepository(),
            sync: calls.sync,
          );
      await repository.save(
        const MedicalHistory(allergies: <String>['البنسلين']),
      );

      expect(calls.requests.single.method, 'PUT');
      expect(calls.requests.single.url.path, '/api/medical-history');
      final Map<String, Object?> body = _body(calls.requests.single);
      expect(body['allergies'], <String>['البنسلين']);
      expect(body['conditions'], isEmpty);
      expect(body['surgeries'], isEmpty);
      expect(body['family'], isEmpty);
    });

    test('a medication is created, edited and deleted by its server id', () async {
      final _Calls calls = _Calls(data: <String, Object?>{'id': 7});
      final ServerMedicationRepository repository = ServerMedicationRepository(
        local: LocalMedicationRepository(),
        sync: calls.sync,
      );
      final medication = await repository.addMedication(
        name: 'ميتفورمين 500',
        dose: 'حبة',
        times: <String>['08:00', '20:00'],
      );
      expect(calls.requests.single.url.path, '/api/medications');

      await repository.updateMedication(medication.copyWith(dose: 'حبتان'));
      expect(calls.requests.last.method, 'PUT');
      expect(calls.requests.last.url.path, '/api/medications/7');

      await repository.deleteMedication(medication.id);
      expect(calls.requests.last.method, 'DELETE');
      expect(calls.requests.last.url.path, '/api/medications/7');
    });

    test('a dose is posted for the server medication', () async {
      final _Calls calls = _Calls(data: <String, Object?>{'id': 7});
      final ServerMedicationRepository repository = ServerMedicationRepository(
        local: LocalMedicationRepository(),
        sync: calls.sync,
      );
      final medication = await repository.addMedication(
        name: 'أوميغا 3',
        dose: 'كبسولة',
        times: <String>['13:00'],
      );
      await repository.logDose(
        medicationId: medication.id,
        date: DateTime(2026, 12, 12, 14),
        time: '13:00',
      );

      expect(calls.requests.last.url.path, '/api/medications/7/doses');
      final Map<String, Object?> body = _body(calls.requests.last);
      expect(body['time'], '13:00');
      expect(body['date'], isA<String>());
    });

    test('with nobody signed in nothing is sent but the device keeps it', () async {
      AuthService.instance = _FakeAuth(null);
      final _Calls calls = _Calls(data: <String, Object?>{'id': 7});
      final ServerMedicationRepository repository = ServerMedicationRepository(
        local: LocalMedicationRepository(),
        sync: calls.sync,
      );
      await repository.addMedication(
        name: 'دواء',
        dose: 'حبة',
        times: <String>['09:00'],
      );

      expect(calls.requests, isEmpty);
      expect((await repository.getMedications()).length, 1);
    });

    test('a refused send keeps the reading on the device', () async {
      final _Calls calls = _Calls(status: 500);
      final ServerBloodPressureRepository repository =
          ServerBloodPressureRepository(
            local: LocalBloodPressureRepository(),
            sync: calls.sync,
          );
      await repository.addReading(
        systolic: 118,
        diastolic: 76,
        measuredAt: DateTime.now(),
      );

      expect(calls.requests.length, 1);
      expect((await repository.getReadings()).length, 1);
    });
  });

  group('a phone with no network', () {
    test('a reading stays on the device and the send is tried twice', () async {
      final _Offline offline = _Offline();
      final ServerBloodPressureRepository repository =
          ServerBloodPressureRepository(
            local: LocalBloodPressureRepository(),
            sync: offline.sync,
          );

      await repository.addReading(
        systolic: 125,
        diastolic: 82,
        measuredAt: DateTime.now(),
      );

      expect(offline.attempts, ApiSync.networkAttempts);
      expect((await repository.getReadings()).length, 1);
    });

    test('a medication stays on the device and gets no server id', () async {
      final _Offline offline = _Offline();
      final ServerMedicationRepository repository = ServerMedicationRepository(
        local: LocalMedicationRepository(),
        sync: offline.sync,
      );
      final medication = await repository.addMedication(
        name: 'دواء',
        dose: 'حبة',
        times: <String>['09:00'],
      );

      expect(offline.attempts, ApiSync.networkAttempts);
      // Deleting it afterwards sends nothing: the server never had it.
      final int before = offline.attempts;
      await repository.deleteMedication(medication.id);
      expect(offline.attempts, before);
      expect(await repository.getMedications(), isEmpty);
    });

    test('a server error is not repeated', () async {
      final _Calls calls = _Calls(status: 500);
      final ServerBloodSugarRepository repository = ServerBloodSugarRepository(
        local: LocalBloodSugarRepository(),
        sync: calls.sync,
      );
      await repository.addReading(
        value: 110,
        context: BloodSugarContext.random,
        measuredAt: DateTime.now(),
      );

      expect(calls.requests.length, 1);
      expect((await repository.getReadings()).length, 1);
    });
  });

  group('the cache belongs to one account', () {
    test('two accounts never see each other rows', () async {
      AccountScope.set('user-a');
      await LocalBloodPressureRepository().addReading(
        systolic: 121,
        diastolic: 79,
        measuredAt: DateTime.now(),
      );
      await LocalMedicalHistoryRepository().save(
        const MedicalHistory(allergies: <String>['البنسلين']),
      );
      await LocalMedicationRepository().addMedication(
        name: 'دواء أ',
        dose: 'حبة',
        times: <String>['08:00'],
      );

      AccountScope.set('user-b');
      expect(await LocalBloodPressureRepository().getReadings(), isEmpty);
      expect((await LocalMedicalHistoryRepository().getHistory()).isEmpty, isTrue);
      expect(await LocalMedicationRepository().getMedications(), isEmpty);

      await LocalBloodPressureRepository().addReading(
        systolic: 140,
        diastolic: 95,
        measuredAt: DateTime.now(),
      );
      expect(
        (await LocalBloodPressureRepository().getReadings()).single.systolic,
        140,
      );

      AccountScope.set('user-a');
      final List<BloodPressureReading> first =
          await LocalBloodPressureRepository().getReadings();
      expect(first.length, 1);
      expect(first.single.systolic, 121);
      expect((await LocalMedicalHistoryRepository().getHistory()).allergies,
          <String>['البنسلين']);
    });
  });
}
