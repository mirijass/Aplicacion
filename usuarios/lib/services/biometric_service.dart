import 'biometric_result.dart';
import 'biometric_platform_stub.dart'
    if (dart.library.js_interop) 'biometric_platform_web.dart'
    if (dart.library.io) 'biometric_platform_mobile.dart' as platform;

export 'biometric_result.dart';

/// Servicio unificado de Autenticación Biométrica REAL (Huella Dactilar / Face ID).
///
/// - En Web (iPhone Safari, Android Chrome, Desktop): usa WebAuthn real
///   (`navigator.credentials` con `authenticatorAttachment: "platform"` y
///   `userVerification: "required"`).
/// - En App Nativa (Android / iOS / Windows / macOS): usa `local_auth` con
///   `biometricOnly: true`.
///
/// Nunca simula ni permite el acceso sin una verificación biométrica real exitosa.
class BiometricService {
  static Future<BiometricResult> autenticar({
    required String usuario,
    String motivo =
        'Confirma tu identidad con tu Huella Dactilar o Reconocimiento Facial (Face ID)',
    bool forceReRegister = false,
  }) {
    return platform.authenticatePlatform(
      usuario: usuario,
      motivo: motivo,
      forceReRegister: forceReRegister,
    );
  }
}
