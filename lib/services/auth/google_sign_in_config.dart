/// Everything Google sign-in needs from Google Cloud, in one place.
///
/// [googleWebClientId] is the **Web** OAuth client id (not the Android one).
/// It is the value Google signs the ID token for, and the same value has to be
/// registered on the backend: `POST /api/Auth/google-login` checks the token's
/// audience, and a token issued for a different client comes back as
/// "Google Token غير صالح أو منتهي الصلاحية".
///
/// Where to get it: Google Cloud console -> APIs & Services -> Credentials ->
/// OAuth 2.0 Client IDs -> the client of type "Web application".
///
/// The Android client (package `com.healthylife.app` + the SHA-1 of the signing
/// key) is not referenced in code: Google matches it through the package name
/// and the signature, so a debug build needs the debug key's SHA-1 registered
/// and a release build needs the release (or Play App Signing) SHA-1.
///
/// Paste the id below, or pass it at build time with
/// `--dart-define=GOOGLE_WEB_CLIENT_ID=...`.
const String googleWebClientId = String.fromEnvironment(
  'GOOGLE_WEB_CLIENT_ID',
  defaultValue: '',
);

/// The iOS OAuth client id. Empty on Android, which is what ships first.
/// iOS also needs the reversed form of this id as a URL scheme in Info.plist.
const String googleIosClientId = String.fromEnvironment(
  'GOOGLE_IOS_CLIENT_ID',
  defaultValue: '',
);

/// False until [googleWebClientId] is filled in. The sign-in screen says so
/// instead of letting the flow fail inside Google.
bool get isGoogleSignInConfigured => googleWebClientId.trim().isNotEmpty;
