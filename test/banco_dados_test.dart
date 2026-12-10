import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mysql_dart/mysql_dart.dart';
import 'package:ponto_escala/dados/banco_dados.dart';
import 'package:ponto_escala/dados/configuracao_banco.dart';
import 'package:ponto_escala/utilitarios/senha_segura.dart';

void main() {
  final ambiente = Platform.environment;
  const nomeBanco = 'ponto_escala_teste';
  final banco = BancoDados(
    configuracao: ConfiguracaoBanco(
      servidor: ambiente['BANCO_TESTE_SERVIDOR'] ?? '127.0.0.1',
      porta: int.parse(ambiente['BANCO_TESTE_PORTA'] ?? '3306'),
      usuario: ambiente['BANCO_TESTE_USUARIO'] ?? 'root',
      senha: ambiente['BANCO_TESTE_SENHA'] ?? '',
      nome: nomeBanco,
    ),
  );
  late MySQLConnection conexao;
  late String administradorId, funcionarioId, outroId, prefixo;

  Future<List<Map<String, dynamic>>> consultar(
    String sql, [
    Map<String, dynamic> parametros = const {},
  ]) async => (await conexao.execute(
    sql,
    parametros,
  )).rows.map((linha) => linha.assoc()).toList();

  group(
    'MySQL direto em banco isolado',
    () {
      setUp(() async {
        conexao = await banco.conectar();
        prefixo = 'teste-${DateTime.now().microsecondsSinceEpoch}';
        administradorId = '$prefixo-a';
        funcionarioId = '$prefixo-f';
        outroId = '$prefixo-o';
        final hash = await SenhaSegura.gerar('1234');
        for (final id in [administradorId, funcionarioId, outroId]) {
          await conexao.execute(
            'INSERT INTO usuarios(id,nome,email,senha,perfil) VALUES(:id,:nome,:email,:senha,:perfil)',
            {
              'id': id,
              'nome': 'Pessoa de teste',
              'email': '$id@example.test',
              'senha': hash,
              'perfil': id == administradorId ? 'administrador' : 'funcionario',
            },
          );
        }
      });

      tearDown(() async {
        final parametros = {'prefixo': '$prefixo%'};
        try {
          await conexao.execute(
            'DELETE FROM pontos WHERE usuario_id LIKE :prefixo',
            parametros,
          );
          await conexao.execute(
            'DELETE FROM escalas WHERE usuario_id LIKE :prefixo',
            parametros,
          );
          await conexao.execute(
            'DELETE FROM usuarios WHERE id LIKE :prefixo OR email LIKE :prefixo',
            parametros,
          );
        } finally {
          await conexao.close();
        }
      });

      test('login com bcrypt, senha incorreta e usuário desativado', () async {
        final usuario = await banco.entrar(
          '$funcionarioId@example.test',
          '1234',
        );
        expect(usuario['id'], funcionarioId);
        expect(usuario.containsKey('senha'), isFalse);
        await expectLater(
          banco.entrar('$funcionarioId@example.test', ''),
          throwsException,
        );
        await expectLater(
          banco.entrar('$funcionarioId@example.test', 'errada'),
          throwsException,
        );
        await conexao.execute('UPDATE usuarios SET ativo=0 WHERE id=:id', {
          'id': funcionarioId,
        });
        await expectLater(
          banco.entrar('$funcionarioId@example.test', '1234'),
          throwsException,
        );
        await expectLater(
          banco.restaurarUsuario(funcionarioId),
          throwsException,
        );
      });

      test(
        'funcionário vê apenas seus registros e não gerencia equipe ou escalas',
        () async {
          await banco.registrarPonto(funcionarioId, 'entrada');
          await banco.registrarPonto(outroId, 'entrada');
          final proprios = await banco.listarPontos(funcionarioId);
          expect(proprios, hasLength(1));
          expect(proprios.single['usuario_id'], funcionarioId);
          expect(
            (await banco.listarPontos(administradorId)).where(
              (ponto) => [funcionarioId, outroId].contains(ponto['usuario_id']),
            ),
            hasLength(2),
          );
          await expectLater(
            banco.listarUsuarios(funcionarioId),
            throwsException,
          );
          await expectLater(
            banco.salvarUsuario(funcionarioId, {}),
            throwsException,
          );
          await expectLater(
            banco.salvarEscala(funcionarioId, {}),
            throwsException,
          );
          await expectLater(
            banco.salvarEscalasEmLote(funcionarioId, {}),
            throwsException,
          );
        },
      );

      test('jornada mantém sequência, repetição do identificador e horário do banco', () async {
        final identificador = '$prefixo-p';
        await expectLater(
          banco.registrarPonto(funcionarioId, 'saida'),
          throwsException,
        );
        final antes = DateTime.now().toUtc().subtract(
          const Duration(seconds: 1),
        );
        await banco.registrarPonto(
          funcionarioId,
          'entrada',
          identificador: identificador,
        );
        await banco.registrarPonto(
          funcionarioId,
          'entrada',
          identificador: identificador,
        );
        await expectLater(
          banco.registrarPonto(funcionarioId, 'entrada'),
          throwsException,
        );
        await banco.registrarPonto(funcionarioId, 'inicio_intervalo');
        await expectLater(
          banco.registrarPonto(funcionarioId, 'saida'),
          throwsException,
        );
        await banco.registrarPonto(funcionarioId, 'fim_intervalo');
        await banco.registrarPonto(funcionarioId, 'saida');
        final pontos = await banco.listarPontos(funcionarioId);
        expect(pontos.map((ponto) => ponto['tipo']), [
          'entrada',
          'inicio_intervalo',
          'fim_intervalo',
          'saida',
        ]);
        final registrado = DateTime.parse(
          '${pontos.first['registrado_em'].toString().replaceFirst(' ', 'T')}Z',
        );
        expect(registrado.isAfter(antes), isTrue);
      });

      test(
        'administrador cadastra, edita, ativa e desativa usuários',
        () async {
          final email = '$prefixo-novo@example.test';
          await banco.salvarUsuario(administradorId, {
            'nome': 'Nova pessoa',
            'email': email,
            'perfil': 'funcionario',
            'senha': '1234',
          });
          final novo = (await banco.listarUsuarios(administradorId))
              .singleWhere((usuario) => usuario['email'] == email);
          final armazenada =
              (await consultar('SELECT senha FROM usuarios WHERE id=:id', {
                    'id': novo['id'],
                  })).single['senha']
                  as String;
          expect(armazenada, isNot('1234'));
          expect(SenhaSegura.ehHash(armazenada), isTrue);
          expect(await SenhaSegura.conferir('1234', armazenada), isTrue);
          expect(novo.containsKey('senha'), isFalse);
          await banco.salvarUsuario(administradorId, {
            'nome': 'Pessoa editada',
            'email': email,
            'perfil': 'administrador',
            'ativo': false,
          }, id: novo['id'] as String);
          await expectLater(banco.entrar(email, '1234'), throwsException);
          await banco.salvarUsuario(administradorId, {
            'nome': 'Pessoa editada',
            'email': email,
            'perfil': 'funcionario',
            'ativo': true,
          }, id: novo['id'] as String);
          expect((await banco.entrar(email, '1234'))['perfil'], 'funcionario');
          await expectLater(
            banco.salvarUsuario(administradorId, {
              'nome': 'Administrador',
              'email': '$administradorId@example.test',
              'perfil': 'funcionario',
            }, id: administradorId),
            throwsException,
          );
        },
      );

      test(
        'somente administrador altera senhas e o hash substitui o anterior',
        () async {
          final anterior = (await consultar(
            'SELECT senha FROM usuarios WHERE id=:id',
            {'id': funcionarioId},
          )).single['senha'];
          await expectLater(
            banco.alterarSenhaUsuario(funcionarioId, outroId, 'nova-senha'),
            throwsException,
          );
          await expectLater(
            banco.alterarSenhaUsuario(
              funcionarioId,
              funcionarioId,
              'nova-senha',
            ),
            throwsException,
          );
          await banco.alterarSenhaUsuario(
            administradorId,
            funcionarioId,
            ' Nova-ç🔒 ',
          );
          await expectLater(
            banco.entrar('$funcionarioId@example.test', '1234'),
            throwsException,
          );
          expect(
            (await banco.entrar(
              '$funcionarioId@example.test',
              ' Nova-ç🔒 ',
            ))['id'],
            funcionarioId,
          );
          final atual =
              (await consultar('SELECT senha FROM usuarios WHERE id=:id', {
                    'id': funcionarioId,
                  })).single['senha']
                  as String;
          expect(atual, isNot(anterior));
          expect(atual, isNot(' Nova-ç🔒 '));
          expect(SenhaSegura.ehHash(atual), isTrue);
          expect(
            (await banco.entrar('$outroId@example.test', '1234'))['id'],
            outroId,
          );
          await banco.alterarSenhaUsuario(
            administradorId,
            administradorId,
            'senha-admin',
          );
          expect(
            (await banco.entrar(
              '$administradorId@example.test',
              'senha-admin',
            ))['id'],
            administradorId,
          );
        },
      );

      test('senha inválida, usuário inexistente e administrador inativo não alteram o acesso', () async {
        await expectLater(
          banco.alterarSenhaUsuario(administradorId, funcionarioId, ''),
          throwsFormatException,
        );
        await expectLater(
          banco.alterarSenhaUsuario(
            administradorId,
            funcionarioId,
            List.filled(73, 'a').join(),
          ),
          throwsFormatException,
        );
        await expectLater(
          banco.alterarSenhaUsuario(
            administradorId,
            '$prefixo-inexistente',
            'nova',
          ),
          throwsException,
        );
        await conexao.execute('UPDATE usuarios SET ativo=0 WHERE id=:id', {
          'id': administradorId,
        });
        await expectLater(
          banco.alterarSenhaUsuario(administradorId, funcionarioId, 'nova'),
          throwsException,
        );
        expect(
          (await banco.entrar('$funcionarioId@example.test', '1234'))['id'],
          funcionarioId,
        );
      });

      test('migração mantém acessos e não duplica hash', () async {
        await conexao.execute('UPDATE usuarios SET senha=:senha WHERE id=:id', {
          'id': funcionarioId,
          'senha': '1234',
        });
        await expectLater(
          banco.entrar('$funcionarioId@example.test', '1234'),
          throwsException,
        );
        final antes = (await consultar(
          'SELECT senha FROM usuarios WHERE id=:id',
          {'id': administradorId},
        )).single['senha'];
        expect(await banco.migrarSenhas(), greaterThanOrEqualTo(1));
        expect(
          (await banco.entrar('$funcionarioId@example.test', '1234'))['id'],
          funcionarioId,
        );
        final convertida =
            (await consultar('SELECT senha FROM usuarios WHERE id=:id', {
                  'id': funcionarioId,
                })).single['senha']
                as String;
        expect(SenhaSegura.ehHash(convertida), isTrue);
        expect(await banco.migrarSenhas(), 0);
        expect(
          (await consultar('SELECT senha FROM usuarios WHERE id=:id', {
            'id': funcionarioId,
          })).single['senha'],
          convertida,
        );
        expect(
          (await consultar('SELECT senha FROM usuarios WHERE id=:id', {
            'id': administradorId,
          })).single['senha'],
          antes,
        );
      });

      test('falha na migração desfaz as conversões do conjunto', () async {
        await conexao.execute('UPDATE usuarios SET senha=:senha WHERE id=:id', {
          'id': funcionarioId,
          'senha': '1234',
        });
        await conexao.execute('UPDATE usuarios SET senha=:senha WHERE id=:id', {
          'id': outroId,
          'senha': r'$2b$12$invalido',
        });
        await expectLater(banco.migrarSenhas(), throwsFormatException);
        expect(
          (await consultar('SELECT senha FROM usuarios WHERE id=:id', {
            'id': funcionarioId,
          })).single['senha'],
          '1234',
        );
      });

      Map<String, dynamic> escala(String dia) => {
        'usuario_id': funcionarioId,
        'inicio': '${dia}T08:00:00Z',
        'inicio_intervalo': '${dia}T12:00:00Z',
        'fim_intervalo': '${dia}T13:00:00Z',
        'fim': '${dia}T17:00:00Z',
        'observacao': 'Teste de escala',
      };

      test(
        'escalas preservam intervalo, edição, turnos noturnos e isolamento',
        () async {
          await banco.salvarEscala(administradorId, escala('2035-01-02'));
          final criada = (await banco.listarEscalas(funcionarioId)).single;
          expect(criada['inicio_intervalo'], isNotNull);
          expect(await banco.listarEscalas(outroId), isEmpty);
          await banco.salvarEscala(administradorId, {
            ...escala('2035-01-02'),
            'observacao': 'Editada',
          }, id: criada['id'] as String);
          expect(
            (await banco.listarEscalas(funcionarioId)).single['observacao'],
            'Editada',
          );
          await expectLater(
            banco.salvarEscala(administradorId, escala('2035-01-02')),
            throwsException,
          );
          await banco.salvarEscala(administradorId, {
            'usuario_id': funcionarioId,
            'inicio': '2035-01-03T22:00:00Z',
            'inicio_intervalo': '2035-01-04T02:00:00Z',
            'fim_intervalo': '2035-01-04T03:00:00Z',
            'fim': '2035-01-04T06:00:00Z',
          });
          expect(await banco.listarEscalas(funcionarioId), hasLength(2));
          await expectLater(
            banco.salvarEscala(administradorId, {
              ...escala('2035-01-05'),
              'fim_intervalo': '2035-01-05T11:00:00Z',
            }),
            throwsException,
          );
        },
      );

      test(
        'lote salva todos os dias ou desfaz o conjunto se houver conflito',
        () async {
          await banco.salvarEscalasEmLote(administradorId, {
            'usuario_id': funcionarioId,
            'escalas': [escala('2035-02-01'), escala('2035-02-02')],
          });
          expect(await banco.listarEscalas(funcionarioId), hasLength(2));
          await expectLater(
            banco.salvarEscalasEmLote(administradorId, {
              'usuario_id': funcionarioId,
              'escalas': [escala('2035-02-03'), escala('2035-02-02')],
            }),
            throwsException,
          );
          expect(await banco.listarEscalas(funcionarioId), hasLength(2));
          expect(
            (await consultar('SELECT id FROM escalas WHERE usuario_id=:id', {
              'id': funcionarioId,
            })),
            hasLength(2),
          );
        },
      );
    },
    skip: ambiente['TESTAR_MYSQL'] != 'true'
        ? 'Defina TESTAR_MYSQL=true e prepare ponto_escala_teste.'
        : false,
  );
}
