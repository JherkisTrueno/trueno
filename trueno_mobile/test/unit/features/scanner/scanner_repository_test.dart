import 'package:flutter_test/flutter_test.dart';
import 'package:trueno_mobile/features/scanner/data/repositories/scanner_repository_impl.dart';

void main() {
  group('ScannerRepositoryImpl', () {
    late ScannerRepositoryImpl repository;

    setUp(() {
      repository = ScannerRepositoryImpl();
    });

    test('esFormatoValido retorna false para código vacío', () {
      expect(repository.esFormatoValido(''), false);
    });

    test('esFormatoValido retorna false para código muy corto', () {
      expect(repository.esFormatoValido('AB'), false);
    });

    test('esFormatoValido retorna true para código EAN-13 válido', () {
      expect(repository.esFormatoValido('7891234567890'), true);
    });

    test('esFormatoValido retorna true para código con guiones', () {
      expect(repository.esFormatoValido('FOC-20W-LED'), true);
    });

    test('esFormatoValido retorna false para código con espacios', () {
      expect(repository.esFormatoValido('ABC 123'), false);
    });

    group('detectarFormato', () {
      test('detecta EAN-13 (13 dígitos)', () {
        expect(
          repository.detectarFormato('7891234567890'),
          CodigoBarrasFormato.ean13,
        );
      });

      test('detecta UPC-A (12 dígitos)', () {
        expect(
          repository.detectarFormato('123456789012'),
          CodigoBarrasFormato.upcA,
        );
      });

      test('detecta Code 128 (alphanumeric mayúsculas)', () {
        expect(
          repository.detectarFormato('ABC123DEF'),
          CodigoBarrasFormato.code128,
        );
      });

      test('retorna desconocido para formato no reconocido', () {
        expect(
          repository.detectarFormato('ab cd'),
          CodigoBarrasFormato.desconocido,
        );
      });
    });

    group('normalizarCodigo', () {
      test('elimina espacios al inicio y final', () {
        expect(repository.normalizarCodigo('  ABC123  '), 'ABC123');
      });

      test('mantiene código sin cambios si no tiene espacios', () {
        expect(repository.normalizarCodigo('ABC123'), 'ABC123');
      });
    });
  });
}
