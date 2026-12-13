import '../app_feedback.dart';
import '../auth_service.dart';
import 'api_client.dart';
import 'api_exception.dart';

/// Sends a local write to the backend, without letting the backend decide
/// whether the write happened.
///
/// Every module keeps its data on the device first, exactly as before, and
/// mirrors it to the API afterwards. With no signed-in account there is
/// nothing to mirror to and nothing is sent. When the server is unreachable,
/// refuses or answers something unexpected, the failure is logged and the
/// local write stands: the user's tap is never lost because the network is
/// down.
class ApiSync {
  ApiSync({ApiClient? client}) : client = client ?? ApiClient.shared;

  /// The one instance the app uses. Replaceable so tests can inject a client.
  static ApiSync instance = ApiSync();

  final ApiClient client;

  /// True when there is an account to send data for.
  bool get isSignedIn => AuthService.instance.currentAccount != null;

  /// How many times a call that never reached the server is tried again.
  ///
  /// Only a call that got no answer at all is repeated: a timeout or a server
  /// error may have written the row already, and repeating a write would add
  /// it twice.
  static const int networkAttempts = 2;

  static const Duration retryDelay = Duration(milliseconds: 300);

  /// Runs [call] when someone is signed in and hands back its answer, so a
  /// caller that needs something out of the body (a row's id) can read it.
  /// Null when nobody is signed in or the call failed.
  Future<ApiResponse?> attemptValue(
    String where,
    Future<ApiResponse> Function(ApiClient client) call,
  ) async {
    if (!isSignedIn) return null;
    for (int attempt = 1; ; attempt++) {
      try {
        return await call(client);
      } on ApiException catch (error) {
        AppLog.warn('lib/services/api/api_sync.dart $where', error);
        if (error.failure != ApiFailure.network ||
            attempt >= networkAttempts) {
          return null;
        }
        await Future<void>.delayed(retryDelay);
      } catch (error) {
        AppLog.warn('lib/services/api/api_sync.dart $where', error);
        return null;
      }
    }
  }

  /// Runs [call] when someone is signed in, and never throws.
  Future<void> attempt(
    String where,
    Future<void> Function(ApiClient client) call,
  ) async {
    if (!isSignedIn) return;
    for (int attempt = 1; ; attempt++) {
      try {
        await call(client);
        return;
      } on ApiException catch (error) {
        // The message is the server's; the local write already happened.
        AppLog.warn('lib/services/api/api_sync.dart $where', error);
        if (error.failure != ApiFailure.network ||
            attempt >= networkAttempts) {
          return;
        }
        await Future<void>.delayed(retryDelay);
      } catch (error) {
        AppLog.warn('lib/services/api/api_sync.dart $where', error);
        return;
      }
    }
  }
}
