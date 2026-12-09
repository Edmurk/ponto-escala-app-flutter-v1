import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_escala/controle_aplicativo.dart';
import 'package:ponto_escala/dados/banco_dados.dart';
import 'package:ponto_escala/regras_ponto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BancoSimulado extends BancoDados {
  bool ativo = true;
  int consultasUsuarios = 0;
  final List<Map<String, dynamic>> pontos = [];
  final Map<String, dynamic> usuario = {
    'id': 'pessoa-local',
    'nome': 'Pessoa de teste',
    'email': 'pessoa@example.test',
    'perfil': 'funcionario',
    'ativo': '1',
  };

  @override
  Future<Map<String, dynamic>> entrar(String email, String senha) async {
    if (!ativo || email != usuario['email'] || senha != '1234') {
      throw Exception('E-mail ou senha inválidos.');
    }
    return Map.of(usuario);
  }

  @override
  Future<Map<String, dynamic>> restaurarUsuario(String id) async {
    if (!ativo || id != usuario['id']) throw Exception('Usuário inativo.');
    return Map.of(usuario);
  }

  @override
  Future<List<Map<String, dynamic>>> listarPontos(
    String usuarioAtualId,
  ) async => pontos.map((ponto) => Map<String, dynamic>.of(ponto)).toList();
  @override
  Future<List<Map<String, dynamic>>> listarEscalas(
    String usuarioAtualId,
  ) async => [];
  @override
  Future<void> registrarPonto(
    String usuarioAtualId,
    String tipo, {
    String? identificador,
  }) async {
    final anterior = pontos.isEmpty ? null : pontos.last['tipo'] as String;
    if (!transicaoValida(anterior, tipo)) {
      throw Exception('Sequência de ponto inválida.');
    }
    final hoje = DateTime.now();
    pontos.add({
      'id': identificador ?? 'ponto-${pontos.length}',
      'usuario_id': usuarioAtualId,
      'tipo': tipo,
      'registrado_em': DateTime(
        hoje.year,
        hoje.month,
        hoje.day,
        12,
        0,
        pontos.length,
      ).toUtc().toIso8601String(),
    });
  }

  @override
  Future<List<Map<String, dynamic>>> listarUsuarios(
    String usuarioAtualId,
  ) async {
    consultasUsuarios++;
    return [Map.of(usuario)];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BancoSimulado banco;

  Future<ProviderContainer> abrirAplicativo() async {
    final recipiente = ProviderContainer(
      overrides: [provedorBanco.overrideWithValue(banco)],
    );
    addTearDown(recipiente.dispose);
    recipiente.read(provedorAplicativo);
    await pumpEventQueue();
    return recipiente;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    banco = BancoSimulado();
  });

  test('entrar e reabrir restaura o usuário sem guardar a senha', () async {
    final aplicativo = await abrirAplicativo();
    expect(aplicativo.read(provedorAplicativo).sessao, isNull);
    await aplicativo
        .read(provedorAplicativo.notifier)
        .entrar('pessoa@example.test', '1234');
    expect(aplicativo.read(provedorAplicativo).sessao?['id'], 'pessoa-local');
    expect(banco.consultasUsuarios, 0);
    final preferencias = await SharedPreferences.getInstance();
    expect(preferencias.getKeys(), {'usuario_conectado', 'validade_sessao'});
    final reaberto = await abrirAplicativo();
    expect(reaberto.read(provedorAplicativo).sessao?['id'], 'pessoa-local');
  });

  test('senha incorreta mantém a tela de entrada e mostra a falha', () async {
    final aplicativo = await abrirAplicativo();
    await aplicativo
        .read(provedorAplicativo.notifier)
        .entrar('pessoa@example.test', 'incorreta');
    final estado = aplicativo.read(provedorAplicativo);
    expect(estado.sessao, isNull);
    expect(estado.ocupado, isFalse);
    expect(estado.erro, contains('inválidos'));
  });

  test(
    'sair remove a sessão e impede a restauração no próximo início',
    () async {
      final aplicativo = await abrirAplicativo();
      await aplicativo
          .read(provedorAplicativo.notifier)
          .entrar('pessoa@example.test', '1234');
      await aplicativo.read(provedorAplicativo.notifier).sair();
      expect(aplicativo.read(provedorAplicativo).sessao, isNull);
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
      final reaberto = await abrirAplicativo();
      expect(reaberto.read(provedorAplicativo).sessao, isNull);
    },
  );

  test('sessão expirada ou usuário desativado pede nova entrada', () async {
    final aplicativo = await abrirAplicativo();
    await aplicativo
        .read(provedorAplicativo.notifier)
        .entrar('pessoa@example.test', '1234');
    banco.ativo = false;
    final desativado = await abrirAplicativo();
    expect(desativado.read(provedorAplicativo).sessao, isNull);
    banco.ativo = true;
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.setString('usuario_conectado', 'pessoa-local');
    await preferencias.setString(
      'validade_sessao',
      DateTime.now().subtract(const Duration(hours: 13)).toIso8601String(),
    );
    final expirado = await abrirAplicativo();
    expect(expirado.read(provedorAplicativo).sessao, isNull);
  });

  test('funcionário conclui a jornada sem repetir o intervalo', () async {
    final aplicativo = await abrirAplicativo();
    final controle = aplicativo.read(provedorAplicativo.notifier);
    await controle.entrar('pessoa@example.test', '1234');

    for (final tipo in [
      'entrada',
      'inicio_intervalo',
      'fim_intervalo',
      'saida',
    ]) {
      expect(controle.proximoTipoPonto, tipo);
      await controle.registrarPonto(controle.proximoTipoPonto!);
      expect(aplicativo.read(provedorAplicativo).erro, isNull);
      expect(aplicativo.read(provedorAplicativo).pontos.last['tipo'], tipo);
    }

    expect(banco.pontos.map((ponto) => ponto['tipo']), [
      'entrada',
      'inicio_intervalo',
      'fim_intervalo',
      'saida',
    ]);
    expect(controle.proximoTipoPonto, 'entrada');

    final reaberto = await abrirAplicativo();
    expect(reaberto.read(provedorAplicativo).pontos, hasLength(4));
    expect(
      reaberto.read(provedorAplicativo.notifier).proximoTipoPonto,
      'entrada',
    );
  });

  test('administrador carrega a equipe na entrada', () async {
    banco.usuario['perfil'] = 'administrador';
    final aplicativo = await abrirAplicativo();
    await aplicativo
        .read(provedorAplicativo.notifier)
        .entrar('pessoa@example.test', '1234');
    expect(banco.consultasUsuarios, 1);
    expect(aplicativo.read(provedorAplicativo).usuarios, hasLength(1));
  });
}
