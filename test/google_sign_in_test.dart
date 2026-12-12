import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/screens/auth/login_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_auth_service.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_tokens.dart';
import 'package:healthylife/services/auth/google_sign_in_config.dart';
import 'package:healthylife/services/auth/google_sign_in_gateway.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ApiConfig _config = ApiConfig(baseUrl: 'https://api.test');

/// A gateway that answers with whatever the test asks for, without a device.
class _FakeGoogle implements GoogleSignInGateway {
  _FakeGoogle(this.result);

  final GoogleTokenResult result;
  int calls = 0;

  @override
  Future<GoogleTokenResult> idToken() async {
    calls++;
    return result;
  }
}

class _Api {
  _Api({this.status = 200, this.body});

  final int status;
  final Map<String, Object?>? body;
  final List<http.Request> requests = <http.Request>[];

  ApiClient get client => ApiClient(
    config: _config,
    httpClient: MockClient((http.Request request) async {
      requests.add(request);
      return http.Response(
        jsonEncode(
          body ??
              <String, Object?>{
                'succeeded': status < 400,
                'message': 'تمت العملية بنجاح',
                'data': status < 400
                    ? <String, Object?>{
                        'token': 'access-token',
                        'refreshToken': 'refresh-token',
                        'refreshTokenExpiresAt': '2027-01-01T00:00:00Z',
                        'userId': 'user-9',
                        'userName': 'Ahmed',
                        'email': 'ahmed@example.com',
                        'role': 'User',
                        'isNewUser': false,
                      }
                    : null,
              },
        ),
        status,
        headers: <String, String>{
          'content-type': 'application/json; charset=utf-8',
        },
      );
    }),
  );
}

Widget _app() {
  AppPalette.current = AppPalette.light;
  return MaterialApp(
    locale: const Locale('ar'),
    localizationsDelegates: const <LocalizationsDelegate<Object>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
    theme: AppTheme.of(AppPalette.light),
    home: const LoginScreen(),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
    AuthService.instance = LocalAuthService();
    googleWebClientIdTestOverride = null;
  });

  tearDown(() {
    AuthService.instance = LocalAuthService();
    AccountScope.set(null);
    googleWebClientIdTestOverride = null;
  });

  test('a Google token signs the account in and starts the session', () async {
    final _Api api = _Api();
    final _FakeGoogle google = _FakeGoogle(const GoogleTokenSuccess('id-token-1'));
    final ApiAuthService service = ApiAuthService(
      client: api.client,
      tokens: ApiTokenStore.shared,
      googleGateway: google,
    );

    final AuthResult result = await service.signInWithGoogle(rememberMe: true);

    expect(result.ok, isTrue);
    expect(result.account?.email, 'ahmed@example.com');
    expect(api.requests.single.url.path, '/api/Auth/google-login');
    expect(
      jsonDecode(api.requests.single.body),
      <String, Object?>{'idToken': 'id-token-1'},
    );
    // The session is what a later launch restores from.
    expect(await service.restoreSession(), isNotNull);
    expect(AccountScope.accountId, isNotNull);
  });

  test('closing the Google sheet sends nothing and reports a cancel', () async {
    final _Api api = _Api();
    final ApiAuthService service = ApiAuthService(
      client: api.client,
      tokens: ApiTokenStore.shared,
      googleGateway: _FakeGoogle(const GoogleTokenCancelled()),
    );

    final AuthResult result = await service.signInWithGoogle(rememberMe: true);

    expect(result.ok, isFalse);
    expect(result.error, AuthError.googleCancelled);
    expect(api.requests, isEmpty);
  });

  test('Google being unavailable sends nothing', () async {
    final _Api api = _Api();
    final ApiAuthService service = ApiAuthService(
      client: api.client,
      tokens: ApiTokenStore.shared,
      googleGateway: _FakeGoogle(const GoogleTokenUnavailable('no_play_services')),
    );

    final AuthResult result = await service.signInWithGoogle(rememberMe: true);

    expect(result.ok, isFalse);
    expect(result.error, AuthError.googleUnavailable);
    expect(api.requests, isEmpty);
  });

  test('a token the backend refuses keeps the user signed out', () async {
    final _Api api = _Api(
      status: 400,
      body: <String, Object?>{
        'succeeded': false,
        'message': 'حدث خطأ اثناء معالجة الطلب',
        'error': <String>['Google Token غير صالح أو منتهي الصلاحية'],
        'data': null,
      },
    );
    final ApiAuthService service = ApiAuthService(
      client: api.client,
      tokens: ApiTokenStore.shared,
      googleGateway: _FakeGoogle(const GoogleTokenSuccess('bad-token')),
    );

    final AuthResult result = await service.signInWithGoogle(rememberMe: true);

    expect(result.ok, isFalse);
    expect(result.error, AuthError.googleUnavailable);
    expect(result.message, 'Google Token غير صالح أو منتهي الصلاحية');
    expect(AuthService.instance.currentAccount, isNull);
  });

  test('the compiled Web client id is the one Google Cloud issued', () {
    googleWebClientIdTestOverride = null;
    expect(
      googleWebClientId,
      '292072239107-egjbfmcdroj7brlsk8ageisbqtb9her5.apps.googleusercontent.com',
    );
    expect(isGoogleSignInConfigured, isTrue);
  });

  testWidgets('the button says the build is not configured yet', (
    WidgetTester tester,
  ) async {
    // A build without a Web client id answers before Google is asked.
    googleWebClientIdTestOverride = '';
    await tester.pumpWidget(_app());
    final Finder button = find.text('المتابعة باستخدام Google');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.textContaining('Google'),
      ),
      findsOneWidget,
    );
  });
}
