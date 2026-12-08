/// Valores informados em Credenciais/banco.local.json ao executar o aplicativo.
class ConfiguracaoBanco {
  const ConfiguracaoBanco({
    this.servidor = const String.fromEnvironment(
      'BANCO_SERVIDOR',
      defaultValue: '127.0.0.1',
    ),
    this.porta = const int.fromEnvironment('BANCO_PORTA', defaultValue: 3306),
    this.usuario = const String.fromEnvironment(
      'BANCO_USUARIO',
      defaultValue: 'ponto_app_local',
    ),
    this.senha = const String.fromEnvironment('BANCO_SENHA'),
    this.nome = const String.fromEnvironment(
      'BANCO_NOME',
      defaultValue: 'ponto_enxuto',
    ),
  });

  final String servidor;
  final int porta;
  final String usuario;
  final String senha;
  final String nome;
}
