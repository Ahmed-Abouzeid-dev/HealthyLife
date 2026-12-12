import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/screens/auth/forgot_password_screen.dart';
import 'package:healthylife/services/api/api_action_result.dart';
import 'package:healthylife/services/auth_service.dart';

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

  final List<String> calls = <String>[];
  ApiActionResult resetRequest = const ApiActionResult(ok: true, message: 'sent');
  ApiActionResult verifyResult = const ApiActionResult(
    ok: true,
    token: 'reset-token',
  );
  ApiActionResult saveResult = const ApiActionResult(ok: true);
  String lastEmail = '';
  String lastOtp = '';
  String lastToken = '';
  String lastPassword = '';

  @override
  Future<ApiActionResult> requestPasswordReset({required String email}) async {
    calls.add('request');
    lastEmail = email;
    return resetRequest;
  }

  @override
  Future<ApiActionResult> verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) async {
    calls.add('verify');
    lastEmail = email;
    lastOtp = otp;
    return verifyResult;
  }

  @override
  Future<ApiActionResult> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    calls.add('reset');
    lastEmail = email;
    lastToken = token;
    lastPassword = newPassword;
    return saveResult;
  }

  @override
  Future<AuthResult> signInWithGoogle({required bool rememberMe}) async =>
      const AuthResult(ok: false, error: AuthError.googleUnavailable);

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
    home: const ForgotPasswordScreen(),
  );
}

Future<void> _enter(WidgetTester tester, int index, String text) async {
  await tester.enterText(find.byType(TextFormField).at(index), text);
  await tester.pump();
}

void main() {
  late _FakeAuth auth;

  setUp(() {
    AppPalette.current = AppPalette.light;
    auth = _FakeAuth(null);
    AuthService.instance = auth;
  });

  tearDown(() => AuthService.instance = LocalAuthService());

  testWidgets('the email step sends the code and opens the code step', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await _enter(tester, 0, 'ahmed@example.com');
    await tester.tap(find.text('إعادة تعيين كلمة المرور'));
    await tester.pumpAndSettle();

    expect(auth.calls, <String>['request']);
    expect(auth.lastEmail, 'ahmed@example.com');
    expect(find.text('كود التحقق'), findsOneWidget);
    expect(find.text('تأكيد الكود'), findsOneWidget);
  });

  testWidgets('a refused email shows the server message', (
    WidgetTester tester,
  ) async {
    auth.resetRequest = const ApiActionResult(
      ok: false,
      message: 'صيغة البريد الإلكتروني غير صحيحة',
    );
    await tester.pumpWidget(_app());
    await _enter(tester, 0, 'ahmed@example.com');
    await tester.tap(find.text('إعادة تعيين كلمة المرور'));
    await tester.pumpAndSettle();

    expect(find.text('صيغة البريد الإلكتروني غير صحيحة'), findsOneWidget);
    expect(find.text('كود التحقق'), findsNothing);
  });

  testWidgets('a wrong code keeps the user on the code step', (
    WidgetTester tester,
  ) async {
    auth.verifyResult = const ApiActionResult(
      ok: false,
      message: 'الكود غير صحيح',
    );
    await tester.pumpWidget(_app());
    await _enter(tester, 0, 'ahmed@example.com');
    await tester.tap(find.text('إعادة تعيين كلمة المرور'));
    await tester.pumpAndSettle();

    await _enter(tester, 0, '123456');
    await tester.tap(find.text('تأكيد الكود'));
    await tester.pumpAndSettle();

    expect(auth.lastOtp, '123456');
    expect(find.text('الكود غير صحيح'), findsOneWidget);
    expect(find.text('كلمة المرور الجديدة'), findsNothing);
  });

  testWidgets('the right code opens the password step and saves it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await _enter(tester, 0, 'ahmed@example.com');
    await tester.tap(find.text('إعادة تعيين كلمة المرور'));
    await tester.pumpAndSettle();
    await _enter(tester, 0, '654321');
    await tester.tap(find.text('تأكيد الكود'));
    await tester.pumpAndSettle();

    expect(find.text('كلمة المرور الجديدة'), findsOneWidget);
    await _enter(tester, 0, 'newpassword1');
    await _enter(tester, 1, 'newpassword1');
    await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
    await tester.pumpAndSettle();

    expect(auth.calls, <String>['request', 'verify', 'reset']);
    expect(auth.lastToken, 'reset-token');
    expect(auth.lastPassword, 'newpassword1');
    expect(find.text('تم تغيير كلمة المرور. سجّل الدخول بكلمة المرور الجديدة.'),
        findsOneWidget);
  });

  testWidgets('a short password is refused before it is sent', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await _enter(tester, 0, 'ahmed@example.com');
    await tester.tap(find.text('إعادة تعيين كلمة المرور'));
    await tester.pumpAndSettle();
    await _enter(tester, 0, '654321');
    await tester.tap(find.text('تأكيد الكود'));
    await tester.pumpAndSettle();

    await _enter(tester, 0, 'short');
    await _enter(tester, 1, 'short');
    await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
    await tester.pumpAndSettle();

    expect(auth.calls, <String>['request', 'verify']);
    // Both fields show the same rule, so the message appears twice.
    expect(find.text('استخدم 8 أحرف على الأقل.'), findsNWidgets(2));
  });

  testWidgets('two different passwords are refused', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await _enter(tester, 0, 'ahmed@example.com');
    await tester.tap(find.text('إعادة تعيين كلمة المرور'));
    await tester.pumpAndSettle();
    await _enter(tester, 0, '654321');
    await tester.tap(find.text('تأكيد الكود'));
    await tester.pumpAndSettle();

    await _enter(tester, 0, 'newpassword1');
    await _enter(tester, 1, 'newpassword2');
    await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
    await tester.pumpAndSettle();

    expect(auth.calls, <String>['request', 'verify']);
    expect(find.text('كلمتا المرور غير متطابقتين.'), findsOneWidget);
  });
}
