import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_escala/utilitarios/senha_segura.dart';

void main() {
  test(
    'mesma senha produz hashes diferentes e ambos permitem o acesso',
    () async {
      const senha = ' Senha-áçúcar🔒 ';
      final primeiro = await SenhaSegura.gerar(senha);
      final segundo = await SenhaSegura.gerar(senha);
      expect(primeiro, isNot(senha));
      expect(primeiro, isNot(segundo));
      expect(SenhaSegura.ehHash(primeiro), isTrue);
      expect(await SenhaSegura.conferir(senha, primeiro), isTrue);
      expect(await SenhaSegura.conferir(senha, segundo), isTrue);
      expect(await SenhaSegura.conferir(senha.trim(), primeiro), isFalse);
      expect(await SenhaSegura.conferir('incorreta', primeiro), isFalse);
    },
  );

  test('texto simples e hash malformado não autenticam', () async {
    expect(await SenhaSegura.conferir('1234', '1234'), isFalse);
    expect(await SenhaSegura.conferir('1234', r'$2b$12$incompleto'), isFalse);
    expect(await SenhaSegura.conferir('', ''), isFalse);
  });

  test('limite do bcrypt considera bytes UTF-8 e não trunca a senha', () async {
    final limite = List.filled(36, 'á').join();
    final excedida = '${limite}a';
    expect(utf8.encode(limite), hasLength(72));
    final hash = await SenhaSegura.gerar(limite);
    expect(await SenhaSegura.conferir(limite, hash), isTrue);
    expect(await SenhaSegura.conferir(excedida, hash), isFalse);
    await expectLater(SenhaSegura.gerar(excedida), throwsFormatException);
    await expectLater(SenhaSegura.gerar(''), throwsFormatException);
  });
}
