/// This build's version, set by the release build (`--dart-define=SHIORI_VERSION`).
const appVersion = String.fromEnvironment('SHIORI_VERSION', defaultValue: 'dev');
