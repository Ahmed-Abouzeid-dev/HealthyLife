import 'package:google_sign_in/google_sign_in.dart';

import 'google_sign_in_config.dart';
import 'google_sign_in_gateway.dart';

/// The real gateway: Play Services on Android, the Google SDK on iOS.
///
/// Nothing here is called until the user taps the Google button, so a phone
/// that never uses it pays nothing. The plugin is initialised once, with the
/// Web client id as `serverClientId`, which is what makes the returned token
/// one the backend accepts.
class DeviceGoogleSignInGateway implements GoogleSignInGateway {
  bool _initialised = false;

  Future<void> _ensureInitialised() async {
    if (_initialised) return;
    await GoogleSignIn.instance.initialize(
      clientId: googleIosClientId.trim().isEmpty ? null : googleIosClientId,
      serverClientId: googleWebClientId.trim().isEmpty
          ? null
          : googleWebClientId,
    );
    _initialised = true;
  }

  @override
  Future<GoogleTokenResult> idToken() async {
    if (!isGoogleSignInConfigured) {
      return const GoogleTokenUnavailable('google_web_client_id_missing');
    }
    try {
      await _ensureInitialised();
      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate();
      final String? token = account.authentication.idToken;
      if (token == null || token.isEmpty) {
        return const GoogleTokenUnavailable('no_id_token');
      }
      return GoogleTokenSuccess(token);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return const GoogleTokenCancelled();
      }
      return GoogleTokenUnavailable(error.description ?? error.code.name);
    } catch (error) {
      return GoogleTokenUnavailable('$error');
    }
  }
}
