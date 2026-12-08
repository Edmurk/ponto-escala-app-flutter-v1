class DataHora {
  const DataHora._();

  /// O MySQL guarda horários em UTC; a tela apresenta o horário local.
  static DateTime? doBanco(Object? valor) {
    if (valor == null) return null;
    final texto = valor.toString().trim();
    if (texto.isEmpty) return null;
    final normalizado = texto.contains('T')
        ? texto
        : texto.replaceFirst(' ', 'T');
    final temFuso = RegExp(
      r'(Z|[+-]\d\d:\d\d)$',
      caseSensitive: false,
    ).hasMatch(normalizado);
    return DateTime.tryParse(temFuso ? normalizado : '${normalizado}Z')
        ?.toLocal();
  }

  static String paraBanco(DateTime local) => local.toUtc().toIso8601String();

  static String chaveDia(DateTime data) =>
      '${data.year.toString().padLeft(4, '0')}-${data.month.toString().padLeft(2, '0')}-${data.day.toString().padLeft(2, '0')}';
}
