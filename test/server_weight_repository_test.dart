import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/weight_entry.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_sync.dart';
import 'package:healthylife/services/api/server_weight_repository.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/local_weight_repository.dart';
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
  final List<http.Request> requests = <http.Request>[];

  /// The rows `GET /api/weight` answers with.
  List<Map<String, Object?>> rows = const <Map<String, Object?>>[];

  ApiSync sync({int status = 200}) => ApiSync(
    client: ApiClient(
      config: _config,
      httpClient: MockClient((http.Request request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode(<String, Object?>{'succeeded': true, 'data': rows}),
            200,
            headers: <String, String>{
              'content-type': 'application/json; charset=utf-8',
            },
          );
        }
        return http.Response(
          jsonEncode(<String, Object?>{'succeeded': true}),
          status,
          headers: <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      }),
    ),
  );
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

  test('a new measurement is saved on the device and posted to the API', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );

    await repository.addEntry(weightKg: 82.5, recordedAt: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).single.weightKg, 82.5);
    expect(calls.requests.length, 1);
    expect(calls.requests.single.method, 'POST');
    expect(calls.requests.single.url.path, '/api/weight');
    expect(jsonDecode(calls.requests.single.body), <String, double>{
      'weightKg': 82.5,
    });
  });

  test('a weight outside the API range is kept on the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );

    // 25 kg is a weight the app accepts and the API does not (its minimum is
    // 30).
    await repository.addEntry(weightKg: 25, recordedAt: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).single.weightKg, 25);
    expect(calls.requests, isEmpty);
  });

  test('with nobody signed in nothing is sent', () async {
    AuthService.instance = _FakeAuth(null);
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );

    await repository.addEntry(weightKg: 80, recordedAt: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).length, 1);
    expect(calls.requests, isEmpty);
  });

  test('a refused send keeps the measurement on the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync(status: 500);
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );

    await repository.addEntry(weightKg: 78, recordedAt: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).single.weightKg, 78);
  });

  test('the target stays on the device and an unmatched row is never written', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );

    final entry = await repository.addEntry(
      weightKg: 90,
      recordedAt: DateTime(2026, 12, 10),
    );
    await repository.updateEntry(entry.copyWith(weightKg: 89.5));
    expect((await repository.getEntries()).single.weightKg, 89.5);

    await repository.setTargetWeightKg(80);
    expect(await repository.getTargetWeightKg(), 80);

    await repository.deleteEntry(entry.id);
    expect(await repository.getEntries(), isEmpty);

    // Only the add is a write: the account listed no row for this
    // measurement, so there is nothing to edit or delete there, and the target
    // weight has no endpoint at all.
    final List<http.Request> writes = calls.requests
        .where((http.Request request) => request.method != 'GET')
        .toList();
    expect(writes.length, 1);
    expect(writes.single.method, 'POST');
  });

  test('an edit is sent to the row the device already knows', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final LocalWeightRepository local = LocalWeightRepository();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: local,
    );
    await repository.addEntry(weightKg: 82.5, recordedAt: DateTime(2026, 12, 11));
    final WeightEntry saved = (await repository.getEntries()).single;
    await local.updateEntry(saved.copyWith(serverId: 7));
    calls.requests.clear();

    await repository.updateEntry(
      saved.copyWith(weightKg: 81, serverId: 7, updatedAt: DateTime(2026, 12, 12)),
    );

    expect(calls.requests.single.method, 'PUT');
    expect(calls.requests.single.url.path, '/api/weight/7');
    expect(jsonDecode(calls.requests.single.body), <String, double>{
      'weightKg': 81.0,
    });
    expect((await repository.getEntries()).single.weightKg, 81);
  });

  test('a measurement with no row yet is matched to its row by day and kilos', () async {
    final _Calls calls = _Calls()
      ..rows = <Map<String, Object?>>[
        <String, Object?>{
          'id': 12,
          'weightKg': 82.5,
          'recordedAt': '2026-12-11T00:00:00',
          'loggedAt': '2026-12-11T08:00:00',
        },
      ];
    ApiSync.instance = calls.sync();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );
    await repository.addEntry(weightKg: 82.5, recordedAt: DateTime(2026, 12, 11));
    calls.requests.clear();

    final WeightEntry saved = (await repository.getEntries()).single;
    await repository.updateEntry(saved.copyWith(weightKg: 80));

    final List<http.Request> writes = calls.requests
        .where((http.Request request) => request.method != 'GET')
        .toList();
    expect(writes.single.method, 'PUT');
    expect(writes.single.url.path, '/api/weight/12');
    expect((await repository.getEntries()).single.serverId, 12);
  });

  test('a delete removes the row from the account and the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final LocalWeightRepository local = LocalWeightRepository();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: local,
    );
    await repository.addEntry(weightKg: 78, recordedAt: DateTime(2026, 12, 11));
    final WeightEntry saved = (await repository.getEntries()).single;
    await local.updateEntry(saved.copyWith(serverId: 9));
    calls.requests.clear();

    await repository.deleteEntry(saved.id);

    expect(calls.requests.single.method, 'DELETE');
    expect(calls.requests.single.url.path, '/api/weight/9');
    expect(await repository.getEntries(), isEmpty);
  });

  test('a measurement the account never took is only removed from the device', () async {
    AuthService.instance = _FakeAuth(null);
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );
    await repository.addEntry(weightKg: 78, recordedAt: DateTime(2026, 12, 11));
    final WeightEntry saved = (await repository.getEntries()).single;
    calls.requests.clear();

    await repository.deleteEntry(saved.id);

    expect(calls.requests, isEmpty);
    expect(await repository.getEntries(), isEmpty);
  });

  test('the server id survives being written to the device', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final LocalWeightRepository local = LocalWeightRepository();
    await local.addEntry(weightKg: 80, recordedAt: DateTime(2026, 12, 11));
    final WeightEntry saved = (await local.getEntries()).single;
    await local.updateEntry(saved.copyWith(serverId: 21));

    final WeightEntry read = (await LocalWeightRepository().getEntries()).single;
    expect(read.serverId, 21);
    expect(read.weightKg, 80);
  });
}
