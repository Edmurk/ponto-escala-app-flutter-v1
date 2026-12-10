import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_escala/controle_aplicativo.dart';
import 'package:ponto_escala/telas/tela_usuarios.dart';

class ControleTeste extends ControleAplicativo {
  bool administrador = true;
  bool falhar = false;
  int chamadas = 0;
  String? idAlterado;
  String? senhaRecebida;

  @override
  EstadoAplicativo build() => EstadoAplicativo(
    carregando: false,
    sessao: {
      'id': 'admin-teste',
      'perfil': administrador ? 'administrador' : 'funcionario',
    },
    usuarios: const [
      {
        'id': 'pessoa-teste',
        'nome': 'Pessoa de teste',
        'email': 'pessoa@example.test',
        'perfil': 'funcionario',
        'ativo': 1,
      },
    ],
  );

  @override
  Future<void> alterarSenhaUsuario(String usuarioId, String novaSenha) async {
    chamadas++;
    if (falhar) throw Exception('Não foi possível conectar ao MySQL.');
    idAlterado = usuarioId;
    senhaRecebida = novaSenha;
  }
}

void main() {
  final capturar = Platform.environment['CAPTURAR_TELAS'] == 'true';
  setUpAll(() async {
    if (capturar) {
      final bytes = await File('C:/Windows/Fonts/segoeui.ttf').readAsBytes();
      final fonte = FontLoader('Segoe UI')
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await fonte.load();
      final icones = await File(
        'C:/Flutter SDK/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ).readAsBytes();
      final fonteIcones = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(icones)));
      await fonteIcones.load();
    }
  });

  Future<void> abrir(
    WidgetTester tester,
    ControleTeste controle, {
    GlobalKey? captura,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [provedorAplicativo.overrideWith(() => controle)],
        child: RepaintBoundary(
          key: captura,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              fontFamily: capturar ? 'Segoe UI' : null,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF9B6AE8),
              ),
            ),
            home: const Scaffold(body: TelaUsuarios()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> abrirDialogo(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Alterar senha de Pessoa de teste'));
    await tester.pumpAndSettle();
  }

  testWidgets('administrador confirma a senha e recebe sucesso', (
    tester,
  ) async {
    final controle = ControleTeste();
    await abrir(tester, controle);
    await abrirDialogo(tester);
    await tester.tap(find.text('Salvar senha'));
    await tester.pumpAndSettle();
    expect(find.text('Informe a nova senha'), findsOneWidget);
    expect(controle.chamadas, 0);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nova senha'),
      ' Nova-ç🔒 ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmar nova senha'),
      'diferente',
    );
    await tester.tap(find.text('Salvar senha'));
    await tester.pumpAndSettle();
    expect(find.text('As senhas não coincidem'), findsOneWidget);
    expect(controle.chamadas, 0);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmar nova senha'),
      ' Nova-ç🔒 ',
    );
    await tester.tap(find.text('Salvar senha'));
    await tester.pumpAndSettle();
    expect(controle.chamadas, 1);
    expect(controle.idAlterado, 'pessoa-teste');
    expect(controle.senhaRecebida, ' Nova-ç🔒 ');
    expect(find.text('Senha de Pessoa de teste alterada.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('funcionário não recebe os botões de gestão', (tester) async {
    await abrir(tester, ControleTeste()..administrador = false);
    expect(
      find.text('Acesso permitido somente ao administrador.'),
      findsOneWidget,
    );
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('erro mantém o formulário aberto e permite tentar novamente', (
    tester,
  ) async {
    final controle = ControleTeste()..falhar = true;
    await abrir(tester, controle);
    await abrirDialogo(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nova senha'),
      'nova1234',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmar nova senha'),
      'nova1234',
    );
    await tester.tap(find.text('Salvar senha'));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível conectar ao MySQL.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    controle.falhar = false;
    await tester.tap(find.text('Salvar senha'));
    await tester.pumpAndSettle();
    expect(controle.chamadas, 2);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('cancelar não altera a senha', (tester) async {
    final controle = ControleTeste();
    await abrir(tester, controle);
    await abrirDialogo(tester);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(controle.chamadas, 0);
    expect(find.byType(AlertDialog), findsNothing);
  });

  if (capturar) {
    testWidgets('captura a equipe e o diálogo em desktop e celular', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final pasta = Directory('.dart_tool/revisao_senha');
      await tester.runAsync(() => pasta.create(recursive: true));
      for (final tamanho in [const Size(1100, 760), const Size(390, 800)]) {
        tester.view.physicalSize = tamanho;
        final chave = GlobalKey();
        await abrir(tester, ControleTeste(), captura: chave);
        for (final etapa in ['equipe', 'dialogo']) {
          if (etapa == 'dialogo') await abrirDialogo(tester);
          final render =
              chave.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final imagem = await render.toImage();
            final bytes = await imagem.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('${pasta.path}/${etapa}_${tamanho.width.toInt()}.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            imagem.dispose();
          });
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    });
  }
}
