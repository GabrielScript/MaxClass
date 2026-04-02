import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maxclass_app/core/network/connectivity_provider.dart';
import 'package:maxclass_app/core/theme/app_theme.dart';
import 'package:maxclass_app/features/auth/presentation/login_screen.dart';
import 'package:maxclass_app/features/auth/providers/auth_provider.dart';
import 'package:mocktail/mocktail.dart';

// ─── Mock do AuthNotifier ─────────────────────────────────────────────────────

class MockAuthNotifier extends StateNotifier<AsyncValue<void>>
    with Mock
    implements AuthNotifier {
  MockAuthNotifier() : super(const AsyncData(null));

  @override
  Future<void> login(String username, String password) async {}

  @override
  Future<void> loginWithGoogle() async {}
}

// ─── Helper ───────────────────────────────────────────────────────────────────

Widget _buildLoginScreen() {
  final mockNotifier = MockAuthNotifier();

  return ProviderScope(
    overrides: [
      connectivityProvider.overrideWith(
        (ref) => Stream.value(true), // sempre online
      ),
      authStateProvider.overrideWith((_) => mockNotifier),
    ],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: const LoginScreen(),
    ),
  );
}

// ─── Testes ───────────────────────────────────────────────────────────────────

void main() {
  group('LoginScreen — validação de formulário', () {
    testWidgets('exibe erro de email quando campo está vazio', (tester) async {
      await tester.pumpWidget(_buildLoginScreen());
      await tester.pump();

      // Toca no botão Entrar sem preencher nada
      await tester.tap(find.text('Entrar'));
      await tester.pump();

      expect(find.text('Insira um email válido'), findsOneWidget);
    });

    testWidgets('exibe erro de email para formato inválido', (tester) async {
      await tester.pumpWidget(_buildLoginScreen());
      await tester.pump();

      await tester.enterText(
        find.byType(TextFormField).first,
        'emailinvalido',
      );
      await tester.tap(find.text('Entrar'));
      await tester.pump();

      expect(find.text('Insira um email válido'), findsOneWidget);
    });

    testWidgets('não exibe erro de email com formato válido', (tester) async {
      await tester.pumpWidget(_buildLoginScreen());
      await tester.pump();

      await tester.enterText(
        find.byType(TextFormField).first,
        'user@example.com',
      );
      await tester.tap(find.text('Entrar'));
      await tester.pump();

      expect(find.text('Insira um email válido'), findsNothing);
    });

    testWidgets('exibe erro de senha quando campo está vazio', (tester) async {
      await tester.pumpWidget(_buildLoginScreen());
      await tester.pump();

      await tester.enterText(
        find.byType(TextFormField).first,
        'user@example.com',
      );
      await tester.tap(find.text('Entrar'));
      await tester.pump();

      expect(
        find.text('A senha deve ter pelo menos 6 caracteres'),
        findsOneWidget,
      );
    });

    testWidgets('exibe erro de senha quando menos de 6 caracteres',
        (tester) async {
      await tester.pumpWidget(_buildLoginScreen());
      await tester.pump();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'user@example.com');
      await tester.enterText(fields.last, '123');
      await tester.tap(find.text('Entrar'));
      await tester.pump();

      expect(
        find.text('A senha deve ter pelo menos 6 caracteres'),
        findsOneWidget,
      );
    });

    testWidgets('não exibe erros quando formulário é válido', (tester) async {
      await tester.pumpWidget(_buildLoginScreen());
      await tester.pump();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'user@example.com');
      await tester.enterText(fields.last, 'senha123');
      await tester.tap(find.text('Entrar'));
      await tester.pump();

      expect(find.text('Insira um email válido'), findsNothing);
      expect(
        find.text('A senha deve ter pelo menos 6 caracteres'),
        findsNothing,
      );
    });

    testWidgets('renderiza botão Entrar e campos de email/senha',
        (tester) async {
      await tester.pumpWidget(_buildLoginScreen());
      await tester.pump();

      expect(find.text('Entrar'), findsOneWidget);
      expect(find.text('Bem-vindo de volta'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
    });
  });
}
