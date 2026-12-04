/// Backend location. The production URL is the default; another backend can be
/// used without touching code:
///   flutter run --dart-define=API_BASE_URL=https://otro-backend.example.com
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://platform-icetrackiot-production.up.railway.app',
  );

  static const String apiPrefix = '/api/v1';

  /// The mobile app always signs in through the MOBILE channel (TECHNICIAN_ROLE).
  static const String channel = 'MOBILE';

  /// OAuth client the backend accepts in Google ID tokens (`GOOGLE_CLIENT_ID` on Railway).
  /// It is a public identifier, not a secret.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue: '1005537799897-dl6jhf6j3jnd53fn0u419uqihamfng3e.apps.googleusercontent.com',
  );

  static const Duration timeout = Duration(seconds: 25);

  /// Landing site that publishes the legal documents (privacy policy, terms, DPA, compliance center).
  ///   flutter run --dart-define=LANDING_BASE_URL=https://otro-sitio.example.com
  static const String landingBaseUrl = String.fromEnvironment(
    'LANDING_BASE_URL',
    defaultValue: 'https://icetrack-iot.github.io/LandingPage-IceTrack_IoT',
  );

  /// Web application used by owners (`OWNER_ROLE`). The technician app sends them there when they try
  /// to sign in with the MOBILE channel. Empty means not configured: the redirect screen then only explains.
  ///   flutter run --dart-define=WEB_APP_BASE_URL=https://otra-web.example.com
  static const String webAppBaseUrl = String.fromEnvironment(
    'WEB_APP_BASE_URL',
    defaultValue: 'https://frontend-ice-track-io-t-tan.vercel.app/',
  );

  /// Absolute URL of the web application, or null when it is not configured.
  static Uri? get webAppUri => webAppBaseUrl.isEmpty ? null : Uri.parse(webAppBaseUrl);

  /// Absolute URL of a page of the landing site.
  static Uri landingUri(String page) {
    final base = landingBaseUrl.endsWith('/') ? landingBaseUrl.substring(0, landingBaseUrl.length - 1) : landingBaseUrl;
    return Uri.parse('$base/$page');
  }

  static Uri uri(String path, [Map<String, String>? query]) {
    final base = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final uri = Uri.parse('$base$apiPrefix$path');
    return query == null || query.isEmpty ? uri : uri.replace(queryParameters: query);
  }
}
