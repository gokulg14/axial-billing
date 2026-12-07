/// User-fixable application error carrying an English log message and l10n key.
class AppException implements Exception {
  const AppException(
    this.message, {
    this.key,
    this.params = const <String, String>{},
  });

  final String message;
  final String? key;
  final Map<String, String> params;

  @override
  String toString() =>
      'AppException($message${key == null ? '' : ', key: $key'})';
}
