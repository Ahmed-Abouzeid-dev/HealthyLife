/// Everything Google sign-in needs from Google Cloud, in one place.
///
/// [googleWebClientIdFallback] is the **Web** OAuth client id (not the Android
/// one). Google signs the ID token for it, and the same value has to be
/// registered on the backend: `POST /api/Auth/google-login` checks the token's
/// audience, and a token issued for a different client comes back as
/// "Google Token غير صالح أو منتهي الصلاحية".
///
/// Where it comes from: Google Cloud console -> APIs & Services -> Credentials
/// -> OAuth 2.0 Client IDs -> the client of type "Web application".
///
/// A build can override it with
/// `--dart-define=GOOGLE_WEB_CLIENT_ID=...`, which wins over the value below.
const String googleWebClientIdFallback =
    '292072239107-egjbfmcdroj7brlsk8ageisbqtb9her5.apps.googleusercontent.com';

const String _googleWebClientIdFromBuild = String.fromEnvironment(
  'GOOGLE_WEB_CLIENT_ID',
  defaultValue: '',
);

/// The iOS OAuth client id. Empty on Android, which is what ships first.
/// iOS also needs the reversed form of this id as a URL scheme in Info.plist.
const String googleIosClientId = String.fromEnvironment(
  'GOOGLE_IOS_CLIENT_ID',
  defaultValue: '',
);

/// Set to '' by a test to exercise the "not set up yet" path. Never set by the
/// app.
String? googleWebClientIdTestOverride;

/// The Web client id this build uses.
String get googleWebClientId =>
    googleWebClientIdTestOverride ??
    (_googleWebClientIdFromBuild.trim().isNotEmpty
        ? _googleWebClientIdFromBuild.trim()
        : googleWebClientIdFallback.trim());

/// False when no Web client id is compiled in. The sign-in screen says so
/// instead of letting the flow fail inside Google.
bool get isGoogleSignInConfigured => googleWebClientId.isNotEmpty;
