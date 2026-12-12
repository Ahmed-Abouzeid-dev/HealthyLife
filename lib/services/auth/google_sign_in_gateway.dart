/// What asking Google for an ID token ended with.
sealed class GoogleTokenResult {
  const GoogleTokenResult();
}

/// Google signed the user in and returned a token for the backend.
class GoogleTokenSuccess extends GoogleTokenResult {
  const GoogleTokenSuccess(this.idToken);

  final String idToken;
}

/// The user closed the Google sheet without picking an account.
class GoogleTokenCancelled extends GoogleTokenResult {
  const GoogleTokenCancelled();
}

/// Google could not sign anyone in: not configured, no Play Services, or an
/// error from the plugin. [description] is the plugin's own text, for the log.
class GoogleTokenUnavailable extends GoogleTokenResult {
  const GoogleTokenUnavailable(this.description);

  final String description;
}

/// The seam between the app and Google Play Services.
///
/// The account service never talks to the plugin directly, so a test can
/// answer with a token, a cancel or a failure without a device.
abstract class GoogleSignInGateway {
  Future<GoogleTokenResult> idToken();
}
