import 'dart:convert';
import 'dart:isolate';

import 'package:bcrypt/bcrypt.dart';

/// Gera hashes irreversíveis; a senha original não é devolvida pelo banco.
class SenhaSegura {
  const SenhaSegura._();

  static final _formatoHash = RegExp(
    r'^\$2[aby]\$(0[4-9]|[12][0-9]|3[01])\$[./A-Za-z0-9]{53}$',
  );

  static bool ehHash(String valor) => _formatoHash.hasMatch(valor);

  static Future<String> gerar(String senha) async {
    if (senha.isEmpty) throw const FormatException('Informe uma senha.');
    if (utf8.encode(senha).length > 72) {
      throw const FormatException(
        'A senha deve ter no máximo 72 bytes em UTF-8.',
      );
    }
    // O cálculo roda fora da interface para não congelar os widgets.
    return Isolate.run(
      () => BCrypt.hashpw(senha, BCrypt.gensalt(logRounds: 12)),
    );
  }

  static Future<bool> conferir(String senha, String hash) async {
    if (senha.isEmpty || utf8.encode(senha).length > 72 || !ehHash(hash)) {
      return false;
    }
    try {
      return await Isolate.run(() => BCrypt.checkpw(senha, hash));
    } on ArgumentError {
      return false;
    } on FormatException {
      return false;
    }
  }
}
