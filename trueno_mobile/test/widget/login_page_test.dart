import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:trueno_mobile/features/auth/presentation/providers/auth_provider.dart';

class MockAuthProvider extends Mock implements AuthProvider {}

void main() {
  group('LoginPage Widget', () {
    late MockAuthProvider mockAuth;

    setUp(() {
      mockAuth = MockAuthProvider();
      when(() => mockAuth.isLoading).thenReturn(false);
      when(() => mockAuth.error).thenReturn(null);
      when(() => mockAuth.user).thenReturn(null);
      when(() => mockAuth.login(any(), any())).thenAnswer((_) async => false);
    });

    Widget crearWidget() {
      return ChangeNotifierProvider<AuthProvider>.value(
        value: mockAuth,
        child: const MaterialApp(home: LoginPage()),
      );
    }

    testWidgets('muestra el título TRUENO MOTORS', (tester) async {
      await tester.pumpWidget(crearWidget());
      expect(find.text('TRUENO MOTORS'), findsOneWidget);
    });

    testWidgets('muestra el subtítulo del sistema', (tester) async {
      await tester.pumpWidget(crearWidget());
      expect(
        find.text('Sistema de Inventario y Ventas · Uyuni'),
        findsOneWidget,
      );
    });

    testWidgets('muestra campos de usuario y contraseña', (tester) async {
      await tester.pumpWidget(crearWidget());
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Usuario'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
    });

    testWidgets('muestra botón de Iniciar Sesión', (tester) async {
      await tester.pumpWidget(crearWidget());
      expect(find.text('Iniciar Sesión'), findsOneWidget);
    });

    testWidgets('muestra el logo de la tienda', (tester) async {
      await tester.pumpWidget(crearWidget());
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('al presionar Iniciar Sesión con campos vacíos muestra validación', (tester) async {
      await tester.pumpWidget(crearWidget());

      // Presionar botón sin llenar campos
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pump();

      // No debe llamar a login (la validación del formulario impide el submit)
      verifyNever(() => mockAuth.login(any(), any()));
    });

    testWidgets('al presionar Iniciar Sesión con credenciales llama a login', (tester) async {
      await tester.pumpWidget(crearWidget());

      // Llenar credenciales válidas
      await tester.enterText(find.byType(TextFormField).first, 'vendedor1');
      await tester.enterText(find.byType(TextFormField).last, 'password123');

      // Presionar botón
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pump();

      // Verificar que se llamó a login
      verify(() => mockAuth.login('vendedor1', 'password123')).called(1);
    });

    testWidgets('muestra mensaje de error cuando hay un error de autenticación', (tester) async {
      // Configurar un error de autenticación en el mock
      when(() => mockAuth.error).thenReturn(
        const AuthFailure(message: 'Usuario o contraseña incorrectos.'),
      );

      await tester.pumpWidget(crearWidget());

      // Verificar que se muestra el mensaje de error
      expect(find.text('Usuario o contraseña incorrectos.'), findsOneWidget);
    });
  });
}
