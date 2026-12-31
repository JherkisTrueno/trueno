import 'package:flutter_test/flutter_test.dart';
import 'package:trueno_mobile/features/auth/domain/entities/user_entity.dart';

void main() {
  group('UserEntity', () {
    UserEntity crearUsuario({String nombre = 'Juan Pérez'}) {
      return UserEntity(
        id: 1,
        username: 'juan',
        nombre: nombre,
        rol: 'vendedor',
        activo: true,
        verificado: true,
        fechaCreacion: DateTime(2026, 1, 1),
      );
    }

    test('copyWith cambia nombre y mantiene otros campos', () {
      final original = crearUsuario();
      final copiado = original.copyWith(nombre: 'María López');
      expect(copiado.nombre, 'María López');
      expect(copiado.username, original.username);
      expect(copiado.id, original.id);
      expect(copiado.rol, original.rol);
    });

    test('equality: dos entidades con mismos campos son iguales', () {
      final u1 = crearUsuario();
      final u2 = crearUsuario();
      expect(u1, equals(u2));
      expect(u1.hashCode, u2.hashCode);
    });

    test('equality: entidades con diferente id no son iguales', () {
      final u1 = crearUsuario();
      final u2 = UserEntity(
        id: 2,
        username: 'juan',
        nombre: 'Juan Pérez',
        rol: 'vendedor',
        activo: true,
        verificado: true,
        fechaCreacion: DateTime(2026, 1, 1),
      );
      expect(u1, isNot(equals(u2)));
    });

    test('toString contiene username y nombre', () {
      final u = crearUsuario();
      expect(u.toString(), contains('juan'));
      expect(u.toString(), contains('Juan Pérez'));
    });
  });
}
