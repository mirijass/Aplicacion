import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:usuarios/services/biometric_service.dart';
import 'package:usuarios/views/widgets/biometric_auth_dialog.dart';

void main() {
  group('BiometricAuthDialog - Seguridad Biométrica Real', () {
    test('BiometricService rechaza acceso si no hay hardware biométrico disponible', () async {
      final result = await BiometricService.autenticar(
        usuario: 'prueba@gmail.com',
        motivo: 'Prueba de seguridad biométrica',
      );
      expect(result.authenticated, isFalse);
      expect(result.message, isNotEmpty);
    });

    testWidgets('BiometricAuthDialog NUNCA permite entrar automáticamente sin sensor real', (tester) async {
      bool accedioSinHuella = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BiometricAuthDialog(
              usuarioNombreOEmail: 'miriam@gmail.com',
              onSuccess: () {
                accedioSinHuella = true;
              },
            ),
          ),
        ),
      );

      // Tocar botón de verificación biométrica
      final btn = find.text('Verificar Huella Dactilar');
      await tester.ensureVisible(btn);
      await tester.tap(btn);
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await tester.pump();

      // Confirmar que NO entró por sí solo
      expect(accedioSinHuella, isFalse);
      expect(find.byIcon(Icons.gpp_bad_rounded), findsOneWidget);
      expect(find.text('Reintentar Verificación Real'), findsOneWidget);
    });
  });
}
