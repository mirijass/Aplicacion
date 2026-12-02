import 'dart:convert';
import 'dart:js_interop';
import 'biometric_result.dart';

@JS('realBiometricAuth')
external JSPromise<JSString> _realBiometricAuth(
  JSString userId,
  JSString displayName,
  JSBoolean forceReRegister,
);

/// Autenticación biométrica REAL para Web (iOS Safari Face ID/Touch ID,
/// Android Chrome Huella/Rostro, Windows Hello, macOS Touch ID) mediante WebAuthn.
Future<BiometricResult> authenticatePlatform({
  required String usuario,
  required String motivo,
  bool forceReRegister = false,
}) async {
  try {
    final cleanUser =
        usuario.trim().isNotEmpty ? usuario.trim() : 'usuario@mitiendita.app';
    // Invocación directa y síncrona al gesto del usuario (requerido por iOS Safari)
    final jsResult = await _realBiometricAuth(
      cleanUser.toJS,
      cleanUser.toJS,
      forceReRegister.toJS,
    ).toDart;

    final decoded = jsonDecode(jsResult.toDart);
    if (decoded is Map<String, dynamic>) {
      final ok = decoded['ok'] == true;
      final msg = (decoded['msg'] as String?) ??
          (ok
              ? 'Identidad biométrica verificada correctamente.'
              : 'No se reconoció tu huella o rostro. Acceso denegado.');
      final code = (decoded['code'] as String?) ?? (ok ? 'OK' : 'FAILED');
      return BiometricResult(authenticated: ok, message: msg, code: code);
    }

    return const BiometricResult(
      authenticated: false,
      message: 'Respuesta biométrica inválida. Acceso denegado.',
      code: 'INVALID',
    );
  } catch (_) {
    return const BiometricResult(
      authenticated: false,
      message:
          'No se pudo completar la verificación biométrica real (Huella / Face ID).',
      code: 'ERROR',
    );
  }
}
