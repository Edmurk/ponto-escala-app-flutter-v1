/// A mesma sequência é usada pela tela e pela gravação no banco.
bool transicaoValida(String? anterior, String proximo) => switch (anterior) {
  null || 'saida' => proximo == 'entrada',
  'entrada' ||
  'fim_intervalo' => proximo == 'inicio_intervalo' || proximo == 'saida',
  'inicio_intervalo' => proximo == 'fim_intervalo',
  _ => false,
};

const nomesTiposPonto = {
  'entrada': 'Entrada',
  'inicio_intervalo': 'Início do intervalo',
  'fim_intervalo': 'Fim do intervalo',
  'saida': 'Saída',
};
