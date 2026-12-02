import 'biometric_result.dart';

/// Implementación por defecto para plataformas sin soporte biométrico.
Future<BiometricResult> authenticatePlatform({
  required String usuario,
  required String motivo,
  bool forceReRegister = false,
}) async {
  return const BiometricResult(
    authenticated: false,
    message: 'Autenticación biométrica no soportada en esta plataforma.',
    code: 'UNSUPPORTED',
  );
}
