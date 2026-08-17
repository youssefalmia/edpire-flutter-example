/// Everything you need to change to point this example at your own setup.
///
/// Pass these at run time so no secret or environment detail is baked into the
/// committed source:
///
///   flutter run --dart-define=TOKEN_SERVER=http://10.0.2.2:8787 \
///               --dart-define=ASSESSMENT_ID=your-uuid
library;

class Config {
  /// Base URL of YOUR backend, the one that mints tokens. Never Edpire directly:
  /// the app must not hold an API key.
  ///
  /// The default is the Android emulator's alias for the host machine's
  /// localhost. `127.0.0.1` inside the emulator means the emulator itself, so a
  /// server running on your laptop is unreachable at that address. This is the
  /// single most common reason the example appears to hang on first run.
  ///
  ///   Android emulator   ->  http://10.0.2.2:8787
  ///   iOS simulator      ->  http://localhost:8787
  ///   Physical device    ->  http://your-laptop-LAN-IP:8787
  static const tokenServer = String.fromEnvironment(
    'TOKEN_SERVER',
    defaultValue: 'http://10.0.2.2:8787',
  );

  /// A published assessment in your Edpire org.
  static const assessmentId = String.fromEnvironment('ASSESSMENT_ID');

  /// Which Edpire the player talks to. Empty means the SDK default,
  /// https://edpire.com, which is what you want in production.
  ///
  /// Override it to point at staging or a self-hosted instance. Remember this
  /// value is resolved inside the WebView on the device, so `localhost` means
  /// the device. Use `10.0.2.2` for the Android emulator, as above.
  static const edpireBaseUrl = String.fromEnvironment('EDPIRE_BASE_URL');

  /// Pinned deliberately. The SDK is pre-1.0, so a minor release can change
  /// behaviour under you. Bump this on purpose, not by accident.
  static const sdkVersion = '0.6.10';

  /// Learner-facing language of the assessment, which decides text direction.
  /// This is the assessment's language, not your app's UI language: a French
  /// exercise reads left to right even inside a right-to-left product.
  static const locale = String.fromEnvironment('LOCALE', defaultValue: 'en');

  static bool get isConfigured => assessmentId.isNotEmpty;
}
