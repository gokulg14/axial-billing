/// Application version & build string synchronized with `pubspec.yaml` (`0.1.0+1`).
const String kAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '0.1.0+1',
);
