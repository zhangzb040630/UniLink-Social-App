class ApiException implements Exception {
  final int code;
  final String message;
  final int? statusCode;

  const ApiException(this.code, this.message, {this.statusCode});

  bool get isUnauthorized => statusCode == 401 || code == 40100;

  @override
  String toString() => 'ApiException($code): $message';
}
