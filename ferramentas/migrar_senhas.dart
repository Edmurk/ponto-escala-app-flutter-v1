import 'dart:convert';
import 'dart:io';

import 'package:ponto_escala/dados/banco_dados.dart';
import 'package:ponto_escala/dados/configuracao_banco.dart';

/// Execute na raiz: dart run ferramentas/migrar_senhas.dart [arquivo-json]
Future<void> main(List<String> argumentos) async {
  if (argumentos.length > 1) {
    stderr.writeln(
      'Uso: dart run ferramentas/migrar_senhas.dart [arquivo-json]',
    );
    exitCode = 64;
    return;
  }
  try {
    final arquivo = File(
      argumentos.isEmpty ? 'Credenciais/banco.local.json' : argumentos.single,
    );
    final dados =
        jsonDecode(await arquivo.readAsString()) as Map<String, dynamic>;
    final banco = BancoDados(
      configuracao: ConfiguracaoBanco(
        servidor: dados['BANCO_SERVIDOR'] as String,
        porta: int.parse('${dados['BANCO_PORTA']}'),
        usuario: dados['BANCO_USUARIO'] as String,
        senha: dados['BANCO_SENHA'] as String,
        nome: dados['BANCO_NOME'] as String,
      ),
    );
    final quantidade = await banco.migrarSenhas();
    stdout.writeln(
      'Migração concluída: $quantidade senha(s) convertida(s) para bcrypt. '
      'As senhas de acesso permanecem iguais.',
    );
  } catch (_) {
    // Não imprime senhas, hashes nem o conteúdo da configuração.
    stderr.writeln(
      'Não foi possível migrar as senhas. Confira a conexão e os dados do banco.',
    );
    exitCode = 1;
  }
}
