import 'package:flutter_test/flutter_test.dart';
import 'package:trueno_mobile/core/services/update_service.dart';

void main() {
  group('UpdateService.compararVersiones', () {
    test('versiones iguales retornan 0', () {
      expect(UpdateService.compararVersiones('1.0.0', '1.0.0'), 0);
    });

    test('versión menor retorna -1', () {
      expect(UpdateService.compararVersiones('1.0.0', '1.1.0'), -1);
      expect(UpdateService.compararVersiones('1.0.0', '2.0.0'), -1);
      expect(UpdateService.compararVersiones('1.9.0', '1.10.0'), -1);
    });

    test('versión mayor retorna 1', () {
      expect(UpdateService.compararVersiones('1.1.0', '1.0.0'), 1);
      expect(UpdateService.compararVersiones('2.0.0', '1.9.9'), 1);
      expect(UpdateService.compararVersiones('1.10.0', '1.9.0'), 1);
    });

    test('maneja versiones con diferente número de partes', () {
      expect(UpdateService.compararVersiones('1.0', '1.0.0'), 0);
      expect(UpdateService.compararVersiones('1', '1.0.0'), 0);
      expect(UpdateService.compararVersiones('1.0.1', '1.0'), 1);
    });

    test('maneja partes no numéricas como 0', () {
      expect(UpdateService.compararVersiones('1.0.0-beta', '1.0.0'), 0);
    });

    test('caso real: 1.0.0 instalada vs 1.2.0 disponible', () {
      expect(UpdateService.compararVersiones('1.0.0', '1.2.0'), -1);
    });
  });

  group('UpdateCheckResult', () {
    test('sinActualizacion crea resultado correcto', () {
      final result = UpdateCheckResult.sinActualizacion('1.0.0');
      expect(result.hayActualizacion, false);
      expect(result.obligatoria, false);
      expect(result.versionActual, '1.0.0');
    });

    test('error crea resultado con mensaje', () {
      final result = UpdateCheckResult.error('Error de red');
      expect(result.hayActualizacion, false);
      expect(result.mensaje, contains('Error de red'));
    });
  });
}
