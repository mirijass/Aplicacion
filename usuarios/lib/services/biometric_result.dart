/// Resultado de una verificación biométrica real (Huella Dactilar / Face ID / Windows Hello)
class BiometricResult {
  final bool authenticated;
  final String message;
  final String code;

  const BiometricResult({
    required this.authenticated,
    required this.message,
    this.code = '',
  });
}
