import 'dart:math';

import 'package:mysql_dart/mysql_dart.dart';
import 'package:mysql_dart/exception.dart';

import '../regras_ponto.dart';
import '../utilitarios/senha_segura.dart';
import 'configuracao_banco.dart';

/// Consultas SQL do aplicativo. Não existe servidor HTTP intermediário.
class BancoDados {
  const BancoDados({this.configuracao = const ConfiguracaoBanco()});

  final ConfiguracaoBanco configuracao;

  Future<MySQLConnection> conectar() async {
    final conexao = await MySQLConnection.createConnection(
      host: configuracao.servidor,
      port: configuracao.porta,
      userName: configuracao.usuario,
      password: configuracao.senha,
      databaseName: configuracao.nome,
      secure: false,
    );
    await conexao.connect();
    try {
      await conexao.execute("SET time_zone = '+00:00'");
      return conexao;
    } catch (_) {
      await conexao.close();
      rethrow;
    }
  }

  Future<T> _consultar<T>(Future<T> Function(MySQLConnection) acao) async {
    final conexao = await conectar();
    try {
      return await acao(conexao);
    } on MySQLServerException catch (erro) {
      if (erro.errorCode == 1062) {
        throw Exception('Este e-mail ou identificador já está cadastrado.');
      }
      rethrow;
    } finally {
      await conexao.close();
    }
  }

  Future<List<Map<String, dynamic>>> _linhas(
    MySQLConnection conexao,
    String sql, [
    Map<String, dynamic> parametros = const {},
  ]) async => (await conexao.execute(
    sql,
    parametros,
  )).rows.map((linha) => linha.assoc()).toList();

  Future<T> _transacao<T>(
    MySQLConnection conexao,
    Future<T> Function() acao,
  ) async {
    await conexao.execute('START TRANSACTION');
    try {
      final resultado = await acao();
      await conexao.execute('COMMIT');
      return resultado;
    } catch (_) {
      await conexao.execute('ROLLBACK');
      rethrow;
    }
  }

  static String _novoId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1000000000)}';
  static bool estaAtivo(Object? valor) =>
      valor == true || valor == 1 || valor == '1' || valor == 'true';

  Future<Map<String, dynamic>> _usuarioAtual(
    MySQLConnection conexao,
    String id,
  ) async {
    final encontrados = await _linhas(
      conexao,
      'SELECT id,nome,email,perfil,ativo FROM usuarios WHERE id=:id',
      {'id': id},
    );
    if (encontrados.isEmpty || !estaAtivo(encontrados.single['ativo'])) {
      throw Exception('Usuário inativo ou não encontrado. Entre novamente.');
    }
    return encontrados.single;
  }

  void _exigirAdministrador(Map usuario) {
    if (usuario['perfil'] != 'administrador') {
      throw Exception('Acesso permitido somente ao administrador.');
    }
  }

  Future<Map<String, dynamic>> entrar(String email, String senha) =>
      _consultar((conexao) async {
        final encontrados = await _linhas(
          conexao,
          'SELECT id,nome,email,senha,perfil,ativo FROM usuarios WHERE email=:email',
          {'email': email.trim()},
        );
        if (encontrados.isEmpty ||
            !estaAtivo(encontrados.single['ativo']) ||
            !await SenhaSegura.conferir(
              senha,
              encontrados.single['senha'] as String,
            )) {
          throw Exception('E-mail ou senha inválidos.');
        }
        final usuario = Map<String, dynamic>.of(encontrados.single);
        usuario.remove('senha');
        return usuario;
      });

  /// Conversão única das senhas antigas; executar novamente preserva os hashes.
  Future<int> migrarSenhas() => _consultar(
    (conexao) => _transacao(conexao, () async {
      final usuarios = await _linhas(
        conexao,
        'SELECT id,senha FROM usuarios FOR UPDATE',
      );
      var convertidas = 0;
      for (final usuario in usuarios) {
        final senha = usuario['senha'] as String;
        if (SenhaSegura.ehHash(senha)) continue;
        if (senha.startsWith(r'$2')) {
          throw const FormatException(
            'Foi encontrado um hash bcrypt inválido.',
          );
        }
        final hash = await SenhaSegura.gerar(senha);
        await conexao.execute('UPDATE usuarios SET senha=:senha WHERE id=:id', {
          'id': usuario['id'],
          'senha': hash,
        });
        convertidas++;
      }
      return convertidas;
    }),
  );

  Future<Map<String, dynamic>> restaurarUsuario(String id) =>
      _consultar((conexao) => _usuarioAtual(conexao, id));

  Future<List<Map<String, dynamic>>> listarPontos(
    String usuarioAtualId,
  ) => _consultar((conexao) async {
    final usuario = await _usuarioAtual(conexao, usuarioAtualId);
    return _linhas(
      conexao,
      'SELECT id,usuario_id,tipo,registrado_em FROM pontos '
      '${usuario['perfil'] == 'administrador' ? '' : 'WHERE usuario_id=:usuario_id '}'
      'ORDER BY registrado_em',
      usuario['perfil'] == 'administrador'
          ? const {}
          : {'usuario_id': usuarioAtualId},
    );
  });

  Future<void> registrarPonto(
    String usuarioAtualId,
    String tipo, {
    String? identificador,
  }) => _consultar(
    (conexao) => _transacao(conexao, () async {
      await _usuarioAtual(conexao, usuarioAtualId);
      if (!nomesTiposPonto.containsKey(tipo)) {
        throw Exception('Tipo de ponto inválido.');
      }
      await conexao.execute('SELECT id FROM usuarios WHERE id=:id FOR UPDATE', {
        'id': usuarioAtualId,
      });
      final id = identificador ?? _novoId();
      final existentes = await _linhas(
        conexao,
        'SELECT usuario_id,tipo FROM pontos WHERE id=:id',
        {'id': id},
      );
      if (existentes.isNotEmpty) {
        if (existentes.single['usuario_id'] == usuarioAtualId &&
            existentes.single['tipo'] == tipo) {
          return;
        }
        throw Exception('Identificador de ponto já utilizado.');
      }
      final anteriores = await _linhas(
        conexao,
        'SELECT tipo FROM pontos WHERE usuario_id=:id ORDER BY registrado_em DESC LIMIT 1',
        {'id': usuarioAtualId},
      );
      if (!transicaoValida(
        anteriores.isEmpty ? null : anteriores.single['tipo'] as String,
        tipo,
      )) {
        throw Exception('Sequência de ponto inválida.');
      }
      await conexao.execute(
        'INSERT INTO pontos(id,usuario_id,tipo,registrado_em) VALUES(:id,:usuario_id,:tipo,UTC_TIMESTAMP(6))',
        {'id': id, 'usuario_id': usuarioAtualId, 'tipo': tipo},
      );
    }),
  );

  Future<List<Map<String, dynamic>>> listarUsuarios(String usuarioAtualId) =>
      _consultar((conexao) async {
        _exigirAdministrador(await _usuarioAtual(conexao, usuarioAtualId));
        return _linhas(
          conexao,
          'SELECT id,nome,email,perfil,ativo FROM usuarios ORDER BY nome',
        );
      });

  Future<void> salvarUsuario(
    String usuarioAtualId,
    Map<String, dynamic> dados, {
    String? id,
  }) => _consultar((conexao) async {
    _exigirAdministrador(await _usuarioAtual(conexao, usuarioAtualId));
    final nome = dados['nome'];
    final email = dados['email'];
    final perfil = dados['perfil'] ?? 'funcionario';
    if (nome is! String ||
        nome.trim().isEmpty ||
        nome.length > 120 ||
        email is! String ||
        !email.contains('@') ||
        email.length > 190 ||
        !{'administrador', 'funcionario'}.contains(perfil)) {
      throw Exception('Dados de usuário inválidos.');
    }
    final ativo = dados['ativo'] == false ? 0 : 1;
    final parametros = {
      'id': id ?? _novoId(),
      'nome': nome.trim(),
      'email': email.trim(),
      'perfil': perfil,
      'ativo': ativo,
    };
    if (id == null) {
      final senha = dados['senha'];
      if (senha is! String || senha.isEmpty) {
        throw Exception('Informe uma senha.');
      }
      await conexao.execute(
        'INSERT INTO usuarios(id,nome,email,senha,perfil,ativo) VALUES(:id,:nome,:email,:senha,:perfil,:ativo)',
        {...parametros, 'senha': await SenhaSegura.gerar(senha)},
      );
    } else {
      if (id == usuarioAtualId && (perfil != 'administrador' || ativo == 0)) {
        throw Exception(
          'Não é possível remover o próprio acesso de administrador.',
        );
      }
      if ((await _linhas(conexao, 'SELECT id FROM usuarios WHERE id=:id', {
        'id': id,
      })).isEmpty) {
        throw Exception('Usuário não encontrado.');
      }
      await conexao.execute(
        'UPDATE usuarios SET nome=:nome,email=:email,perfil=:perfil,ativo=:ativo WHERE id=:id',
        parametros,
      );
    }
  });

  Future<void> alterarSenhaUsuario(
    String usuarioAtualId,
    String usuarioId,
    String novaSenha,
  ) => _consultar((conexao) async {
    _exigirAdministrador(await _usuarioAtual(conexao, usuarioAtualId));
    final encontrados = await _linhas(
      conexao,
      'SELECT id FROM usuarios WHERE id=:id',
      {'id': usuarioId},
    );
    if (encontrados.isEmpty) throw Exception('Usuário não encontrado.');
    final hash = await SenhaSegura.gerar(novaSenha);
    await conexao.execute('UPDATE usuarios SET senha=:senha WHERE id=:id', {
      'id': usuarioId,
      'senha': hash,
    });
  });

  Future<List<Map<String, dynamic>>> listarEscalas(String usuarioAtualId) =>
      _consultar((conexao) async {
        final usuario = await _usuarioAtual(conexao, usuarioAtualId);
        if (usuario['perfil'] == 'administrador') {
          return _linhas(
            conexao,
            'SELECT e.*,u.nome AS nome_usuario FROM escalas e '
            'JOIN usuarios u ON u.id=e.usuario_id ORDER BY e.inicio',
          );
        }
        return _linhas(
          conexao,
          'SELECT * FROM escalas WHERE usuario_id=:id ORDER BY inicio',
          {'id': usuarioAtualId},
        );
      });

  Map<String, dynamic> _validarEscala(Map dados) {
    DateTime lerHorario(String campo) {
      final valor = dados[campo];
      final horario = valor is String ? DateTime.tryParse(valor) : null;
      if (horario == null) throw Exception('Horário inválido.');
      return horario.toUtc();
    }

    final inicio = lerHorario('inicio');
    final fim = lerHorario('fim');
    final inicioIntervalo = dados['inicio_intervalo'] == null
        ? null
        : lerHorario('inicio_intervalo');
    final fimIntervalo = dados['fim_intervalo'] == null
        ? null
        : lerHorario('fim_intervalo');
    if ((inicioIntervalo == null) != (fimIntervalo == null)) {
      throw Exception('Informe os dois horários de intervalo.');
    }
    if (!fim.isAfter(inicio) ||
        (inicioIntervalo != null &&
            (!inicioIntervalo.isAfter(inicio) ||
                !fimIntervalo!.isAfter(inicioIntervalo) ||
                !fim.isAfter(fimIntervalo)))) {
      throw Exception('Ordem dos horários inválida.');
    }
    final observacao = dados['observacao'] ?? '';
    if (dados['usuario_id'] is! String ||
        observacao is! String ||
        observacao.length > 255) {
      throw Exception('Dados de escala inválidos.');
    }
    String horarioSql(DateTime valor) =>
        valor.toIso8601String().replaceFirst('T', ' ').replaceFirst('Z', '');
    return {
      'usuario_id': dados['usuario_id'],
      'inicio': horarioSql(inicio),
      'inicio_intervalo': inicioIntervalo == null
          ? null
          : horarioSql(inicioIntervalo),
      'fim_intervalo': fimIntervalo == null ? null : horarioSql(fimIntervalo),
      'fim': horarioSql(fim),
      'observacao': observacao,
    };
  }

  Future<void> _conferirConflito(
    MySQLConnection conexao,
    Map<String, dynamic> dados, {
    String? id,
  }) async {
    final encontrados = await _linhas(
      conexao,
      'SELECT id FROM escalas WHERE usuario_id=:usuario_id AND inicio<:fim AND fim>:inicio'
      '${id == null ? '' : ' AND id<>:id'} LIMIT 1',
      {
        'usuario_id': dados['usuario_id'],
        'inicio': dados['inicio'],
        'fim': dados['fim'],
        'id': ?id,
      },
    );
    if (encontrados.isNotEmpty) {
      throw Exception('A escala conflita com outra existente.');
    }
  }

  Future<void> _gravarEscala(
    MySQLConnection conexao,
    Map<String, dynamic> dados, {
    String? id,
  }) async {
    await _conferirConflito(conexao, dados, id: id);
    if (id == null) {
      await conexao.execute(
        'INSERT INTO escalas(id,usuario_id,inicio,inicio_intervalo,fim_intervalo,fim,observacao) '
        'VALUES(:id,:usuario_id,:inicio,:inicio_intervalo,:fim_intervalo,:fim,:observacao)',
        {'id': _novoId(), ...dados},
      );
    } else {
      if ((await _linhas(conexao, 'SELECT id FROM escalas WHERE id=:id', {
        'id': id,
      })).isEmpty) {
        throw Exception('Escala não encontrada.');
      }
      await conexao.execute(
        'UPDATE escalas SET usuario_id=:usuario_id,inicio=:inicio,inicio_intervalo=:inicio_intervalo,'
        'fim_intervalo=:fim_intervalo,fim=:fim,observacao=:observacao WHERE id=:id',
        {'id': id, ...dados},
      );
    }
  }

  Future<void> salvarEscala(
    String usuarioAtualId,
    Map<String, dynamic> dados, {
    String? id,
  }) => _consultar((conexao) async {
    _exigirAdministrador(await _usuarioAtual(conexao, usuarioAtualId));
    await _gravarEscala(conexao, _validarEscala(dados), id: id);
  });

  Future<void> salvarEscalasEmLote(
    String usuarioAtualId,
    Map<String, dynamic> dados,
  ) => _consultar((conexao) async {
    _exigirAdministrador(await _usuarioAtual(conexao, usuarioAtualId));
    final escalas = dados['escalas'];
    if (escalas is! List || escalas.isEmpty || escalas.length > 90) {
      throw Exception('Selecione entre 1 e 90 dias.');
    }
    final preparadas = escalas.map((escala) {
      if (escala is! Map) throw Exception('Dia da escala inválido.');
      return _validarEscala({
        ...escala,
        'usuario_id': dados['usuario_id'],
        'observacao': dados['observacao'] ?? '',
      });
    }).toList();
    await _transacao(conexao, () async {
      for (final escala in preparadas) {
        await _gravarEscala(conexao, escala);
      }
    });
  });
}
