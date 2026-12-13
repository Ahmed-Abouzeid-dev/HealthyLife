import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/models/vitals.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_sync.dart';
import 'package:healthylife/services/api/server_blood_pressure_repository.dart';
import 'package:healthylife/services/api/server_blood_sugar_repository.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/local_blood_pressure_repository.dart';
import 'package:healthylife/services/local_blood_sugar_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/services/vitals_delete_outcome.dart';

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

class _FakeAuth extends AuthService {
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
  _Calls({this.deleteStatus = 200, this.deleteBody, this.throwOnDelete = false});

  final List<http.Request> requests = <http.Request>[];
  List<Map<String, Object?>> rows = const <Map<String, Object?>>[];
  int deleteStatus;
  Object? deleteBody;
  bool throwOnDelete;

  ApiSync sync() => ApiSync(
    client: ApiClient(
      config: _config,
      httpClient: MockClient((http.Request request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return _json(<String, Object?>{'succeeded': true, 'data': rows});
        }
        if (request.method == 'DELETE' && throwOnDelete) {
          throw http.ClientException('offline');
        }
        return _json(
          deleteBody ?? <String, Object?>{'succeeded': true, 'data': true},
          status: deleteStatus,
        );
      }),
    ),
  );

  http.Response _json(Object? body, {int status = 200}) => http.Response(
    jsonEncode(body),
    status,
    headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
  );

  List<http.Request> get writes => requests
      .where((http.Request request) => request.method == 'DELETE')
      .toList();
}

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

  final DateTime at = DateTime(2026, 12, 13, 9, 30);

  group('a blood-pressure reading', () {
    test('is deleted from the account first, then from the device', () async {
      final LocalBloodPressureRepository local = LocalBloodPressureRepository();
      final BloodPressureReading reading = await local.addReading(
        systolic: 128,
        diastolic: 84,
        measuredAt: at,
      );
      final _Calls calls = _Calls()
        ..rows = <Map<String, Object?>>[
          <String, Object?>{
            'id': 7,
            'systolic': 128,
            'diastolic': 84,
            'pulse': null,
            'measuredAt': at.toUtc().toIso8601String(),
            'note': null,
          },
        ];
      ApiSync.instance = calls.sync();
      final ServerBloodPressureRepository repository =
          ServerBloodPressureRepository(local: local);

      final VitalsDeleteOutcome outcome = await repository.deleteReading(
        reading.id,
      );

      expect(outcome, VitalsDeleteOutcome.deleted);
      expect(calls.writes.single.url.path, '/api/blood-pressure/7');
      expect(await repository.getReadings(), isEmpty);
    });

    test('that the account says is gone is removed here too', () async {
      final LocalBloodPressureRepository local = LocalBloodPressureRepository();
      final BloodPressureReading reading = await local.addReading(
        systolic: 120,
        diastolic: 80,
        measuredAt: at,
      );
      final _Calls calls = _Calls(deleteStatus: 400)
        ..rows = <Map<String, Object?>>[
          <String, Object?>{
            'id': 3,
            'systolic': 120,
            'diastolic': 80,
            'measuredAt': at.toUtc().toIso8601String(),
          },
        ];
      ApiSync.instance = calls.sync();
      final ServerBloodPressureRepository repository =
          ServerBloodPressureRepository(local: local);

      final VitalsDeleteOutcome outcome = await repository.deleteReading(
        reading.id,
      );

      expect(outcome, VitalsDeleteOutcome.notFound);
      expect(await repository.getReadings(), isEmpty);
    });

    test('stays put when the account cannot be reached', () async {
      final LocalBloodPressureRepository local = LocalBloodPressureRepository();
      final BloodPressureReading reading = await local.addReading(
        systolic: 118,
        diastolic: 76,
        measuredAt: at,
      );
      final _Calls calls = _Calls(throwOnDelete: true)
        ..rows = <Map<String, Object?>>[
          <String, Object?>{
            'id': 5,
            'systolic': 118,
            'diastolic': 76,
            'measuredAt': at.toUtc().toIso8601String(),
          },
        ];
      ApiSync.instance = calls.sync();
      final ServerBloodPressureRepository repository =
          ServerBloodPressureRepository(local: local);

      final VitalsDeleteOutcome outcome = await repository.deleteReading(
        reading.id,
      );

      expect(outcome, VitalsDeleteOutcome.failed);
      expect(await repository.getReadings(), hasLength(1));
    });

    test('with nobody signed in is only removed from the device', () async {
      AuthService.instance = _FakeAuth(null);
      final LocalBloodPressureRepository local = LocalBloodPressureRepository();
      final BloodPressureReading reading = await local.addReading(
        systolic: 115,
        diastolic: 75,
        measuredAt: at,
      );
      final _Calls calls = _Calls();
      ApiSync.instance = calls.sync();
      final ServerBloodPressureRepository repository =
          ServerBloodPressureRepository(local: local);

      final VitalsDeleteOutcome outcome = await repository.deleteReading(
        reading.id,
      );

      expect(outcome, VitalsDeleteOutcome.deleted);
      expect(calls.requests, isEmpty);
      expect(await repository.getReadings(), isEmpty);
    });
  });

  group('a blood-sugar reading', () {
    test('goes to its own route and leaves the device', () async {
      final LocalBloodSugarRepository local = LocalBloodSugarRepository();
      final BloodSugarReading reading = await local.addReading(
        value: 96,
        context: BloodSugarContext.fasting,
        measuredAt: at,
      );
      final _Calls calls = _Calls()
        ..rows = <Map<String, Object?>>[
          <String, Object?>{
            'id': 11,
            'value': 96,
            'unit': 'mg/dL',
            'context': 'fasting',
            'measuredAt': at.toUtc().toIso8601String(),
            'note': null,
          },
        ];
      ApiSync.instance = calls.sync();
      final ServerBloodSugarRepository repository = ServerBloodSugarRepository(
        local: local,
      );

      final VitalsDeleteOutcome outcome = await repository.deleteReading(
        reading.id,
      );

      expect(outcome, VitalsDeleteOutcome.deleted);
      expect(calls.writes.single.url.path, '/api/blood-sugar/11');
      expect(await repository.getReadings(), isEmpty);
    });

    test('a 400 removes it here as well', () async {
      final LocalBloodSugarRepository local = LocalBloodSugarRepository();
      final BloodSugarReading reading = await local.addReading(
        value: 140,
        context: BloodSugarContext.afterMeal,
        measuredAt: at,
      );
      final _Calls calls = _Calls(deleteStatus: 400)
        ..rows = <Map<String, Object?>>[
          <String, Object?>{
            'id': 12,
            'value': 140,
            'measuredAt': at.toUtc().toIso8601String(),
          },
        ];
      ApiSync.instance = calls.sync();
      final ServerBloodSugarRepository repository = ServerBloodSugarRepository(
        local: local,
      );

      final VitalsDeleteOutcome outcome = await repository.deleteReading(
        reading.id,
      );

      expect(outcome, VitalsDeleteOutcome.notFound);
      expect(await repository.getReadings(), isEmpty);
    });
  });
}
