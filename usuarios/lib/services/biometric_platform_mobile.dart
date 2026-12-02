import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'biometric_result.dart';

final LocalAuthentication _localAuth = LocalAuthentication();

/// Autenticación biométrica REAL para dispositivos nativos (Android, iOS, Windows, macOS)
/// usando el sensor físico de Huella Dactilar o Reconocimiento Facial (Face ID).
Future<BiometricResult> authenticatePlatform({
  required String usuario,
  required String motivo,
  bool forceReRegister = false,
}) async {
  try {
    final bool canCheckBiometrics = await _localAuth.canCheckBiometrics;
    final bool isDeviceSupported = await _localAuth.isDeviceSupported();

    if (!canCheckBiometrics || !isDeviceSupported) {
      return const BiometricResult(
        authenticated: false,
        message:
            'Tu dispositivo no cuenta con sensor de Huella Dactilar o Reconocimiento Facial disponible.',
        code: 'NO_HARDWARE',
      );
    }

    final List<BiometricType> availableBiometrics =
        await _localAuth.getAvailableBiometrics();
    if (availableBiometrics.isEmpty) {
      return const BiometricResult(
        authenticated: false,
        message:
            'No tienes ninguna huella ni rostro registrado en los ajustes de tu teléfono.',
        code: 'NOT_ENROLLED',
      );
    }

    final bool didAuthenticate = await _localAuth.authenticate(
      localizedReason: motivo,
      biometricOnly: true,
      persistAcrossBackgrounding: true,
    );

    if (didAuthenticate) {
      return const BiometricResult(
        authenticated: true,
        message: 'Identidad biométrica verificada con éxito.',
        code: 'OK',
      );
    }

    return const BiometricResult(
      authenticated: false,
      message:
          'No se reconoció tu huella o rostro, o cancelaste la verificación. Acceso denegado.',
      code: 'FAILED',
    );
  } on LocalAuthException catch (e) {
    String msg;
    switch (e.code) {
      case LocalAuthExceptionCode.noBiometricsEnrolled:
      case LocalAuthExceptionCode.noCredentialsSet:
        msg = 'No tienes huella ni Face ID configurado en tu dispositivo.';
        break;
      case LocalAuthExceptionCode.noBiometricHardware:
      case LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
        msg = 'El sensor biométrico no está disponible en este dispositivo.';
        break;
      case LocalAuthExceptionCode.temporaryLockout:
      case LocalAuthExceptionCode.biometricLockout:
        msg =
            'Demasiados intentos fallidos. Biometría bloqueada temporalmente.';
        break;
      case LocalAuthExceptionCode.userCanceled:
      case LocalAuthExceptionCode.systemCanceled:
      case LocalAuthExceptionCode.userRequestedFallback:
        msg = 'Verificación biométrica cancelada. Acceso denegado.';
        break;
      case LocalAuthExceptionCode.timeout:
        msg = 'Tiempo agotado esperando tu huella o rostro. Intenta de nuevo.';
        break;
      default:
        msg = e.description ??
            'No se pudo verificar tu huella o rostro. Acceso denegado.';
    }
    return BiometricResult(
      authenticated: false,
      message: msg,
      code: e.code.name,
    );
  } on MissingPluginException {
    return const BiometricResult(
      authenticated: false,
      message:
          'No se detectó un sensor de huella o reconocimiento facial en este entorno.',
      code: 'NO_HARDWARE',
    );
  } on PlatformException catch (e) {
    return BiometricResult(
      authenticated: false,
      message: e.message ??
          'Error al verificar tu huella o rostro. Acceso denegado.',
      code: e.code,
    );
  } catch (_) {
    return const BiometricResult(
      authenticated: false,
      message: 'No se pudo verificar tu identidad biométrica. Acceso denegado.',
      code: 'ERROR',
    );
  }
}
