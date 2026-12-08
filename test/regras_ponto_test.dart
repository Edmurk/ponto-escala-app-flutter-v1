import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_escala/regras_ponto.dart';
import 'package:ponto_escala/utilitarios/data_hora.dart';

void main() {
  test('jornada completa e reinício após saída', () {
    String? anterior;
    for (final proximo in [
      'entrada',
      'inicio_intervalo',
      'fim_intervalo',
      'saida',
      'entrada',
    ]) {
      expect(transicaoValida(anterior, proximo), isTrue);
      anterior = proximo;
    }
  });
  test('sequências inválidas continuam sendo recusadas', () {
    expect(transicaoValida(null, 'saida'), isFalse);
    expect(transicaoValida('entrada', 'entrada'), isFalse);
    expect(transicaoValida('inicio_intervalo', 'saida'), isFalse);
    expect(transicaoValida('entrada', 'saida'), isTrue);
  });
  test('horário UTC vindo do MySQL preserva o instante na tela', () {
    expect(
      DataHora.doBanco('2026-12-07 15:30:00')!.toUtc(),
      DateTime.utc(2026, 12, 7, 15, 30),
    );
    expect(
      DataHora.paraBanco(DataHora.doBanco('2026-12-07 15:30:00')!),
      '2026-12-07T15:30:00.000Z',
    );
  });
}
