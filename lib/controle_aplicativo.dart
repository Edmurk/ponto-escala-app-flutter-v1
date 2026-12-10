import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dados/banco_dados.dart';
import 'utilitarios/data_hora.dart';

final provedorBanco = Provider<BancoDados>((ref) => const BancoDados());
final provedorAplicativo =
    NotifierProvider<ControleAplicativo, EstadoAplicativo>(
      ControleAplicativo.new,
    );

class EstadoAplicativo {
  const EstadoAplicativo({
    this.carregando = true,
    this.sessao,
    this.pontos = const [],
    this.escalas = const [],
    this.usuarios = const [],
    this.ocupado = false,
    this.erro,
  });

  final bool carregando;
  final Map<String, dynamic>? sessao;
  final List<Map<String, dynamic>> pontos;
  final List<Map<String, dynamic>> escalas;
  final List<Map<String, dynamic>> usuarios;
  final bool ocupado;
  final String? erro;

  EstadoAplicativo copiar({
    bool? carregando,
    Map<String, dynamic>? sessao,
    List<Map<String, dynamic>>? pontos,
    List<Map<String, dynamic>>? escalas,
    List<Map<String, dynamic>>? usuarios,
    bool? ocupado,
    String? erro,
    bool limparErro = false,
  }) => EstadoAplicativo(
    carregando: carregando ?? this.carregando,
    sessao: sessao ?? this.sessao,
    pontos: pontos ?? this.pontos,
    escalas: escalas ?? this.escalas,
    usuarios: usuarios ?? this.usuarios,
    ocupado: ocupado ?? this.ocupado,
    erro: limparErro ? null : (erro ?? this.erro),
  );
}

class ControleAplicativo extends Notifier<EstadoAplicativo> {
  BancoDados get _banco => ref.read(provedorBanco);
  String? get _usuarioId => state.sessao?['id'] as String?;
  DateTime? _validadeSessao;

  @override
  EstadoAplicativo build() {
    Future.microtask(_restaurarSessao);
    return const EstadoAplicativo();
  }

  Future<void> _restaurarSessao() async {
    try {
      final preferencias = await SharedPreferences.getInstance();
      final id = preferencias.getString('usuario_conectado');
      _validadeSessao = DateTime.tryParse(
        preferencias.getString('validade_sessao') ?? '',
      );
      if (id == null ||
          _validadeSessao == null ||
          !_validadeSessao!.isAfter(DateTime.now())) {
        await sair();
        return;
      }
      final usuario = await _banco.restaurarUsuario(id);
      state = EstadoAplicativo(carregando: false, sessao: usuario);
      await atualizarDados();
    } catch (_) {
      await sair();
    }
  }

  Future<void> entrar(String email, String senha) async {
    state = state.copiar(ocupado: true, limparErro: true);
    try {
      final usuario = await _banco.entrar(email, senha);
      final preferencias = await SharedPreferences.getInstance();
      _validadeSessao = DateTime.now().add(const Duration(hours: 12));
      await preferencias.setString(
        'usuario_conectado',
        usuario['id'] as String,
      );
      await preferencias.setString(
        'validade_sessao',
        _validadeSessao!.toIso8601String(),
      );
      state = EstadoAplicativo(carregando: false, sessao: usuario);
      await atualizarDados();
    } catch (erro) {
      state = state.copiar(ocupado: false, erro: _mensagemErro(erro));
    }
  }

  Future<String> _conferirSessao() async {
    if (_usuarioId == null ||
        _validadeSessao == null ||
        !_validadeSessao!.isAfter(DateTime.now())) {
      await sair();
      throw Exception('Sessão encerrada. Entre novamente.');
    }
    return _usuarioId!;
  }

  Future<void> atualizarDados() async {
    await Future.wait([
      atualizarPontos(),
      atualizarEscalas(),
      if (state.sessao?['perfil'] == 'administrador') atualizarUsuarios(),
    ]);
  }

  Future<void> atualizarPontos() async {
    if (_usuarioId == null) return;
    try {
      final pontos = await _banco.listarPontos(await _conferirSessao());
      state = state.copiar(pontos: pontos, ocupado: false, limparErro: true);
    } catch (erro) {
      state = state.copiar(ocupado: false, erro: _mensagemErro(erro));
    }
  }

  Future<void> atualizarEscalas() async {
    if (_usuarioId == null) return;
    try {
      final escalas = await _banco.listarEscalas(await _conferirSessao());
      state = state.copiar(escalas: escalas, ocupado: false, limparErro: true);
    } catch (erro) {
      state = state.copiar(ocupado: false, erro: _mensagemErro(erro));
    }
  }

  Future<void> atualizarUsuarios() async {
    if (_usuarioId == null || state.sessao?['perfil'] != 'administrador') {
      return;
    }
    try {
      final usuarios = await _banco.listarUsuarios(await _conferirSessao());
      state = state.copiar(
        usuarios: usuarios,
        ocupado: false,
        limparErro: true,
      );
    } catch (erro) {
      state = state.copiar(ocupado: false, erro: _mensagemErro(erro));
    }
  }

  Future<void> registrarPonto(String tipo) async {
    if (_usuarioId == null) return;
    state = state.copiar(ocupado: true, limparErro: true);
    try {
      await _banco.registrarPonto(await _conferirSessao(), tipo);
      await atualizarPontos();
    } catch (erro) {
      state = state.copiar(ocupado: false, erro: _mensagemErro(erro));
    }
  }

  Future<void> salvarUsuario(Map<String, dynamic> dados, {String? id}) async {
    if (_usuarioId == null) return;
    state = state.copiar(ocupado: true, limparErro: true);
    try {
      await _banco.salvarUsuario(await _conferirSessao(), dados, id: id);
      await atualizarUsuarios();
    } catch (erro) {
      state = state.copiar(ocupado: false, erro: _mensagemErro(erro));
      rethrow;
    }
  }

  Future<void> alterarSenhaUsuario(String usuarioId, String novaSenha) async {
    state = state.copiar(ocupado: true, limparErro: true);
    try {
      await _banco.alterarSenhaUsuario(
        await _conferirSessao(),
        usuarioId,
        novaSenha,
      );
      state = state.copiar(ocupado: false, limparErro: true);
    } catch (erro) {
      state = state.copiar(ocupado: false, erro: _mensagemErro(erro));
      rethrow;
    }
  }

  Future<void> salvarEscala(Map<String, dynamic> dados, {String? id}) async {
    if (_usuarioId == null) return;
    state = state.copiar(ocupado: true, limparErro: true);
    try {
      await _banco.salvarEscala(await _conferirSessao(), dados, id: id);
      await atualizarEscalas();
    } catch (erro) {
      state = state.copiar(ocupado: false, erro: _mensagemErro(erro));
      rethrow;
    }
  }

  Future<void> salvarEscalasEmLote(Map<String, dynamic> dados) async {
    if (_usuarioId == null) return;
    state = state.copiar(ocupado: true, limparErro: true);
    try {
      await _banco.salvarEscalasEmLote(await _conferirSessao(), dados);
      await atualizarEscalas();
    } catch (erro) {
      state = state.copiar(ocupado: false, erro: _mensagemErro(erro));
      rethrow;
    }
  }

  Future<void> sair() async {
    _validadeSessao = null;
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.remove('usuario_conectado');
    await preferencias.remove('validade_sessao');
    state = const EstadoAplicativo(carregando: false);
  }

  String? get proximoTipoPonto {
    final id = _usuarioId;
    final pontos = state.sessao?['perfil'] == 'administrador' && id != null
        ? state.pontos.where((ponto) => '${ponto['usuario_id']}' == id).toList()
        : state.pontos;
    final agora = DateTime.now();
    final hoje = pontos.where((ponto) {
      final horario = DataHora.doBanco(ponto['registrado_em']);
      return horario != null &&
          horario.year == agora.year &&
          horario.month == agora.month &&
          horario.day == agora.day;
    }).toList();
    if (hoje.isEmpty) return 'entrada';
    final ultimo = hoje.reduce(
      (a, b) =>
          (DataHora.doBanco(a['registrado_em']) ?? DateTime(1970)).isAfter(
            DataHora.doBanco(b['registrado_em']) ?? DateTime(1970),
          )
          ? a
          : b,
    );
    return switch (ultimo['tipo']) {
      'entrada' => 'inicio_intervalo',
      'fim_intervalo' => 'saida',
      'inicio_intervalo' => 'fim_intervalo',
      'saida' => 'entrada',
      _ => null,
    };
  }

  static String _mensagemErro(Object erro) => erro is SocketException
      ? 'Não foi possível conectar ao MySQL. Confira se o banco está iniciado.'
      : erro.toString().replaceFirst('Exception: ', '');
}
