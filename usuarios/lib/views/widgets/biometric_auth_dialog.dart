import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/biometric_service.dart';
import '../../utils/app_theme.dart';

/// Diálogo interactivo para Autenticación Biométrica REAL
/// (Huella Dactilar y Reconocimiento Facial / Face ID).
///
/// Utiliza el hardware real del dispositivo (WebAuthn en navegador HTTPS /
/// `local_auth` en Android e iOS). Nunca aprueba automáticamente sin
/// verificación real del sensor.
class BiometricAuthDialog extends StatefulWidget {
  final String titulo;
  final String subtitulo;
  final String usuarioNombreOEmail;
  final VoidCallback onSuccess;

  const BiometricAuthDialog({
    super.key,
    this.titulo = 'Autenticación Biométrica',
    this.subtitulo = 'Confirma tu identidad para continuar',
    required this.usuarioNombreOEmail,
    required this.onSuccess,
  });

  /// Método estático para mostrar el diálogo fácilmente
  static Future<void> show(
    BuildContext context, {
    String titulo = 'Autenticación Biométrica',
    String subtitulo = 'Confirma tu identidad para continuar',
    required String usuarioNombreOEmail,
    required VoidCallback onSuccess,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => BiometricAuthDialog(
        titulo: titulo,
        subtitulo: subtitulo,
        usuarioNombreOEmail: usuarioNombreOEmail,
        onSuccess: onSuccess,
      ),
    );
  }

  @override
  State<BiometricAuthDialog> createState() => _BiometricAuthDialogState();
}

class _BiometricAuthDialogState extends State<BiometricAuthDialog>
    with SingleTickerProviderStateMixin {
  // 0: Huella dactilar, 1: Reconocimiento Facial
  int _modoBiometrico = 0;
  bool _isScanning = false;
  bool _isSuccess = false;
  bool _hasError = false;
  bool _biometriaHabilitadaEnAjustes = true;
  String _scanStatusText = 'Toca el sensor para verificar con tu dispositivo';

  late AnimationController _animController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.08).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _cargarPreferenciaBiometria();
  }

  Future<void> _cargarPreferenciaBiometria() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('biometria_habilitada') ?? true;
      if (mounted) {
        setState(() {
          _biometriaHabilitadaEnAjustes = enabled;
          if (!enabled) {
            _hasError = true;
            _scanStatusText =
                'La biometría está desactivada en Ajustes. Actívala o usa contraseña/código.';
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _iniciarEscaneo({bool forceReRegister = false}) async {
    if (_isScanning || _isSuccess) return;

    if (!_biometriaHabilitadaEnAjustes) {
      setState(() {
        _hasError = true;
        _scanStatusText =
            'La autenticación biométrica está desactivada en Ajustes.';
      });
      return;
    }

    final motivo = _modoBiometrico == 0
        ? 'Coloca tu huella dactilar en el sensor para verificar tu identidad'
        : 'Mira a la cámara para verificar tu identidad con Reconocimiento Facial (Face ID)';

    setState(() {
      _isScanning = true;
      _hasError = false;
      _scanStatusText = _modoBiometrico == 0
          ? 'Esperando tu huella dactilar en el sensor del dispositivo...'
          : 'Esperando reconocimiento facial (Face ID) del dispositivo...';
    });

    // Llamada REAL al hardware biométrico (sin demoras previas para respetar gesto en iOS Safari)
    final result = await BiometricService.autenticar(
      usuario: widget.usuarioNombreOEmail,
      motivo: motivo,
      forceReRegister: forceReRegister,
    );

    if (!mounted) return;

    if (result.authenticated) {
      setState(() {
        _isScanning = false;
        _hasError = false;
        _isSuccess = true;
        _scanStatusText = _modoBiometrico == 0
            ? '¡Huella dactilar verificada con éxito!'
            : '¡Reconocimiento facial verificado con éxito!';
      });

      await Future.delayed(const Duration(milliseconds: 550));
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSuccess();
    } else {
      // Verificación fallida, cancelada o sensor no disponible: BLOQUEAR acceso
      setState(() {
        _isScanning = false;
        _isSuccess = false;
        _hasError = true;
        _scanStatusText = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppTheme.pastelMauve : AppTheme.primaryPurple;
    final textMain = AppTheme.getTextMain(context);

    final Color activeBorderColor = _isSuccess
        ? AppTheme.successColor
        : (_hasError
            ? AppTheme.errorColor
            : (_isScanning ? primaryColor : primaryColor.withAlpha(80)));

    final Color activeBgColor = _isSuccess
        ? AppTheme.successColor.withAlpha(30)
        : (_hasError
            ? AppTheme.errorColor.withAlpha(25)
            : (_isScanning
                ? primaryColor.withAlpha(30)
                : AppTheme.primaryExtraLight));

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: AppTheme.getSurfaceCard(context),
      elevation: 12,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabecera con Icono y Título
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryExtraLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _modoBiometrico == 0
                        ? Icons.fingerprint_rounded
                        : Icons.face_retouching_natural_rounded,
                    color: primaryColor,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.titulo,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textMain,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitulo,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Selector de Modo Biométrico: Huella vs Reconocimiento Facial
            Container(
              decoration: BoxDecoration(
                color: AppTheme.inputFill,
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _isScanning || _isSuccess
                          ? null
                          : () => setState(() {
                                _modoBiometrico = 0;
                                _hasError = false;
                                _scanStatusText =
                                    'Toca el sensor para verificar con tu huella';
                              }),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _modoBiometrico == 0
                              ? AppTheme.getSurfaceCard(context)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _modoBiometrico == 0
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(15),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.fingerprint_rounded,
                              size: 18,
                              color: _modoBiometrico == 0
                                  ? primaryColor
                                  : AppTheme.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Huella Digital',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: _modoBiometrico == 0
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: _modoBiometrico == 0
                                    ? primaryColor
                                    : AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: _isScanning || _isSuccess
                          ? null
                          : () => setState(() {
                                _modoBiometrico = 1;
                                _hasError = false;
                                _scanStatusText =
                                    'Toca para activar Face ID / reconocimiento facial';
                              }),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _modoBiometrico == 1
                              ? AppTheme.getSurfaceCard(context)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _modoBiometrico == 1
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(15),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.face_rounded,
                              size: 18,
                              color: _modoBiometrico == 1
                                  ? primaryColor
                                  : AppTheme.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Face ID / Facial',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: _modoBiometrico == 1
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: _modoBiometrico == 1
                                    ? primaryColor
                                    : AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tarjeta interactiva del sensor (Huella o Cámara Facial)
            Center(
              child: GestureDetector(
                onTap: () => _iniciarEscaneo(),
                child: ScaleTransition(
                  scale: (_isScanning && !_isSuccess)
                      ? _pulseAnimation
                      : const AlwaysStoppedAnimation(1.0),
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: activeBgColor,
                      border: Border.all(
                        color: activeBorderColor,
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: activeBorderColor.withAlpha(50),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _isSuccess
                          ? const Icon(
                              Icons.check_circle_rounded,
                              size: 64,
                              color: AppTheme.successColor,
                            )
                          : (_hasError
                              ? const Icon(
                                  Icons.gpp_bad_rounded,
                                  size: 64,
                                  color: AppTheme.errorColor,
                                )
                              : (_modoBiometrico == 0
                                  ? Icon(
                                      Icons.fingerprint_rounded,
                                      size: 68,
                                      color: _isScanning
                                          ? primaryColor
                                          : primaryColor.withAlpha(200),
                                    )
                                  : Icon(
                                      Icons.face_retouching_natural_rounded,
                                      size: 68,
                                      color: _isScanning
                                          ? primaryColor
                                          : primaryColor.withAlpha(200),
                                    ))),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Estado y retroalimentación del escaneo
            Text(
              _scanStatusText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _isSuccess
                    ? AppTheme.successColor
                    : (_hasError ? AppTheme.errorColor : primaryColor),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.usuarioNombreOEmail.isNotEmpty
                  ? 'Usuario: ${widget.usuarioNombreOEmail}'
                  : 'Toca el círculo para verificar',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 20),

            // Botón de acción principal
            ElevatedButton(
              onPressed: (_isScanning || _isSuccess)
                  ? null
                  : () => _iniciarEscaneo(),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isScanning
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _modoBiometrico == 0
                              ? Icons.fingerprint_rounded
                              : Icons.camera_alt_rounded,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _hasError
                              ? 'Reintentar Verificación Real'
                              : (_modoBiometrico == 0
                                  ? 'Verificar Huella Dactilar'
                                  : 'Verificar Rostro (Face ID)'),
                        ),
                      ],
                    ),
            ),

            // Opción en Web para re-vincular biometría si cambió la llave del teléfono
            if (kIsWeb && _hasError && !_isScanning) ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: () => _iniciarEscaneo(forceReRegister: true),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text(
                  'Re-vincular huella / Face ID en este dispositivo',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],

            const SizedBox(height: 6),

            // Botón Cancelar
            TextButton(
              onPressed: _isScanning ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancelar / Usar Contraseña o Código'),
            ),
          ],
        ),
      ),
    );
  }
}
