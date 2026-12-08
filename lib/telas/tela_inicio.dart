import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../controle_aplicativo.dart';
import '../utilitarios/data_hora.dart';
import 'tela_historico.dart';
import 'tela_escalas.dart';
import 'tela_usuarios.dart';

const _corTexto = Color(0xFF211D29);
const _corSecundaria = Color(0xFF817B8A);
const _roxo = Color(0xFF9B6AE8);

class TelaInicio extends ConsumerStatefulWidget {
  const TelaInicio({super.key});

  @override
  ConsumerState<TelaInicio> createState() => _EstadoTelaInicio();
}

class _EstadoTelaInicio extends ConsumerState<TelaInicio> {
  int _indice = 0;

  @override
  Widget build(BuildContext contexto) {
    final aplicativo = ref.watch(provedorAplicativo);
    final ehAdministrador = aplicativo.sessao?['perfil'] == 'administrador';
    final titulos = [
      'Ponto & Escala',
      'Histórico',
      'Escalas',
      if (ehAdministrador) 'Equipe',
    ];
    final paginas = <Widget>[
      ehAdministrador
          ? PainelAdministrador(
              aoNavegar: (indice) => setState(() => _indice = indice),
            )
          : const PainelFuncionario(),
      const TelaHistorico(),
      const TelaEscalas(),
      if (ehAdministrador) const TelaUsuarios(),
    ];
    if (_indice >= paginas.length) _indice = 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titulos[_indice],
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton.filledTonal(
            tooltip: 'Sair',
            onPressed: ref.read(provedorAplicativo.notifier).sair,
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFF0E8FC),
              foregroundColor: const Color(0xFF7145C3),
            ),
            icon: const Icon(Icons.logout_rounded, size: 20),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: paginas[_indice],
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Align(
            alignment: Alignment.center,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Container(
                height: 64,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF17151D),
                  borderRadius: BorderRadius.circular(36),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F17151D),
                      blurRadius: 18,
                      offset: Offset(0, 7),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _ItemNavegacao(
                      icone: Icons.home_rounded,
                      rotulo: 'Início',
                      selecionado: _indice == 0,
                      aoTocar: () => setState(() => _indice = 0),
                    ),
                    _ItemNavegacao(
                      icone: Icons.bar_chart_rounded,
                      rotulo: 'Pontos',
                      selecionado: _indice == 1,
                      aoTocar: () => setState(() => _indice = 1),
                    ),
                    _ItemNavegacao(
                      icone: Icons.calendar_month_rounded,
                      rotulo: 'Escalas',
                      selecionado: _indice == 2,
                      aoTocar: () => setState(() => _indice = 2),
                    ),
                    if (ehAdministrador)
                      _ItemNavegacao(
                        icone: Icons.person_rounded,
                        rotulo: 'Equipe',
                        selecionado: _indice == 3,
                        aoTocar: () => setState(() => _indice = 3),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Home do administrador: resumo operacional e atalhos para as áreas de gestão.
class PainelAdministrador extends ConsumerWidget {
  const PainelAdministrador({required this.aoNavegar, super.key});

  final ValueChanged<int> aoNavegar;

  @override
  Widget build(BuildContext contexto, WidgetRef ref) {
    final aplicativo = ref.watch(provedorAplicativo);
    final hoje = DateTime.now();
    final pontosHoje = aplicativo.pontos.where((ponto) {
      final data = DataHora.doBanco(ponto['registrado_em']);
      return data != null &&
          data.year == hoje.year &&
          data.month == hoje.month &&
          data.day == hoje.day;
    }).toList();
    final pontosRecentes = [...aplicativo.pontos]
      ..sort(
        (a, b) => (DataHora.doBanco(b['registrado_em']) ?? DateTime(1970))
            .compareTo(DataHora.doBanco(a['registrado_em']) ?? DateTime(1970)),
      );
    final nome = '${aplicativo.sessao?['nome'] ?? 'Administrador'}'
        .trim()
        .split(' ')
        .first;

    return RefreshIndicator(
      onRefresh: ref.read(provedorAplicativo.notifier).atualizarDados,
      color: _roxo,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PAINEL DO ADMINISTRADOR',
                    style: Theme.of(contexto).textTheme.labelMedium?.copyWith(
                      color: _roxo,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    'Olá, $nome',
                    style: Theme.of(contexto).textTheme.headlineMedium
                        ?.copyWith(
                          color: _corTexto,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Acompanhe os pontos, a equipe e as escalas da operação.',
                    style: Theme.of(contexto).textTheme.bodyLarge
                        ?.copyWith(color: _corSecundaria),
                  ),
                  const SizedBox(height: 28),
                  LayoutBuilder(
                    builder: (contexto, constraints) {
                      final columns = constraints.maxWidth > 720 ? 3 : 1;
                      final width =
                          (constraints.maxWidth - (columns - 1) * 16) / columns;
                      return Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          SizedBox(
                            width: width,
                            child: _IndicadorAdministrador(
                              icone: Icons.fingerprint_rounded,
                              rotulo: 'Pontos hoje',
                              valor: '${pontosHoje.length}',
                              cor: const Color(0xFF8C58D8),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _IndicadorAdministrador(
                              icone: Icons.groups_rounded,
                              rotulo: 'Pessoas na equipe',
                              valor: '${aplicativo.usuarios.length}',
                              cor: const Color(0xFF4E9B79),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _IndicadorAdministrador(
                              icone: Icons.calendar_month_rounded,
                              rotulo: 'Escalas cadastradas',
                              valor: '${aplicativo.escalas.length}',
                              cor: const Color(0xFFE39A3B),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 30),
                  Text(
                    'Acesso rápido',
                    style: Theme.of(contexto).textTheme.titleLarge?.copyWith(
                      color: _corTexto,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _AcaoAdministrador(
                        icone: Icons.bar_chart_rounded,
                        rotulo: 'Consultar pontos',
                        aoTocar: () => aoNavegar(1),
                      ),
                      _AcaoAdministrador(
                        icone: Icons.event_note_rounded,
                        rotulo: 'Gerenciar escalas',
                        aoTocar: () => aoNavegar(2),
                      ),
                      _AcaoAdministrador(
                        icone: Icons.person_add_alt_1_rounded,
                        rotulo: 'Gerenciar equipe',
                        aoTocar: () => aoNavegar(3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Atividade recente',
                          style: Theme.of(contexto).textTheme.titleLarge
                              ?.copyWith(
                                color: _corTexto,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      Text(
                        '${pontosHoje.length} hoje',
                        style: Theme.of(contexto).textTheme.labelLarge
                            ?.copyWith(color: _corSecundaria),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (pontosRecentes.isEmpty)
                    const _PontosVazios()
                  else
                    ...pontosRecentes
                        .take(6)
                        .map((ponto) => _ItemPonto(ponto: ponto)),
                  if (aplicativo.erro != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      aplicativo.erro!,
                      style: const TextStyle(color: Color(0xFFB4233A)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IndicadorAdministrador extends StatelessWidget {
  const _IndicadorAdministrador({
    required this.icone,
    required this.rotulo,
    required this.valor,
    required this.cor,
  });
  final IconData icone;
  final String rotulo;
  final String valor;
  final Color cor;

  @override
  Widget build(BuildContext contexto) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFF0EDF3)),
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: cor.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icone, color: cor),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              valor,
              style: Theme.of(contexto).textTheme.headlineSmall
                  ?.copyWith(color: _corTexto, fontWeight: FontWeight.w700),
            ),
            Text(
              rotulo,
              style: Theme.of(contexto).textTheme.bodySmall
                  ?.copyWith(color: _corSecundaria),
            ),
          ],
        ),
      ],
    ),
  );
}

class _AcaoAdministrador extends StatelessWidget {
  const _AcaoAdministrador({
    required this.icone,
    required this.rotulo,
    required this.aoTocar,
  });
  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext contexto) => OutlinedButton.icon(
    onPressed: aoTocar,
    icon: Icon(icone, size: 19),
    label: Text(rotulo),
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFF7145C3),
      backgroundColor: Colors.white,
      side: const BorderSide(color: Color(0xFFE9E4EF)),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

class _ItemNavegacao extends StatelessWidget {
  const _ItemNavegacao({
    required this.icone,
    required this.rotulo,
    required this.selecionado,
    required this.aoTocar,
  });
  final IconData icone;
  final String rotulo;
  final bool selecionado;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext contexto) => Tooltip(
    message: rotulo,
    child: InkWell(
      onTap: aoTocar,
      customBorder: const CircleBorder(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: selecionado ? Colors.white : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icone,
          color: selecionado ? const Color(0xFF17151D) : Colors.white,
          size: 21,
        ),
      ),
    ),
  );
}

class PainelFuncionario extends ConsumerWidget {
  const PainelFuncionario({super.key});

  static const _nomes = {
    'entrada': 'Entrada',
    'inicio_intervalo': 'Início do intervalo',
    'fim_intervalo': 'Fim do intervalo',
    'saida': 'Saída',
  };

  static const _icones = {
    'entrada': Icons.login_rounded,
    'inicio_intervalo': Icons.coffee_rounded,
    'fim_intervalo': Icons.play_arrow_rounded,
    'saida': Icons.logout_rounded,
  };

  @override
  Widget build(BuildContext contexto, WidgetRef ref) {
    final aplicativo = ref.watch(provedorAplicativo);
    final controle = ref.read(provedorAplicativo.notifier);
    final proximo = controle.proximoTipoPonto;
    final agora = DateTime.now();
    final usuarioAtualId = aplicativo.sessao?['id'];
    final pontosPessoais =
        aplicativo.sessao?['perfil'] == 'administrador' &&
            usuarioAtualId != null
        ? aplicativo.pontos
              .where((ponto) => '${ponto['usuario_id']}' == '$usuarioAtualId')
              .toList()
        : aplicativo.pontos;
    final registrosHoje = pontosPessoais.where((ponto) {
      final registradoEm = DataHora.doBanco(ponto['registrado_em']);
      return registradoEm != null &&
          registradoEm.year == agora.year &&
          registradoEm.month == agora.month &&
          registradoEm.day == agora.day;
    }).toList();
    final quantidadePontosHoje = registrosHoje.length;
    final nome = '${aplicativo.sessao?['nome'] ?? 'usuário'}';

    return RefreshIndicator(
      onRefresh: controle.atualizarPontos,
      color: _roxo,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Olá,',
                      style: Theme.of(contexto).textTheme.bodyLarge
                          ?.copyWith(color: _corSecundaria),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(contexto).textTheme.headlineSmall
                          ?.copyWith(
                            color: _corTexto,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.8,
                          ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _nomeHoje(agora),
                      style: Theme.of(contexto).textTheme.bodySmall
                          ?.copyWith(color: _corSecundaria),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              CircleAvatar(
                radius: 27,
                backgroundColor: const Color(0xFFE9DDFB),
                child: Text(
                  nome.trim().isEmpty ? 'P' : nome.trim()[0].toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF7145C3),
                    fontWeight: FontWeight.w700,
                    fontSize: 19,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 23),
          _CartaoJornada(
            proximo: proximo,
            ocupado: aplicativo.ocupado,
            quantidadePontos: quantidadePontosHoje,
            pontos: registrosHoje,
            aoRegistrarPonto: proximo == null
                ? null
                : () => controle.registrarPonto(proximo),
          ),
          if (aplicativo.erro != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFB4233A),
                    size: 20,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      aplicativo.erro!,
                      style: const TextStyle(color: Color(0xFFB4233A)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 27),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Registros recentes',
                  style: Theme.of(contexto).textTheme.titleLarge?.copyWith(
                    color: _corTexto,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.55,
                  ),
                ),
              ),
              Text(
                '$quantidadePontosHoje hoje',
                style: Theme.of(contexto).textTheme.labelMedium
                    ?.copyWith(color: _corSecundaria),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (pontosPessoais.isEmpty)
            const _PontosVazios()
          else
            ...pontosPessoais.reversed.map((ponto) => _ItemPonto(ponto: ponto)),
        ],
      ),
    );
  }

  static String _nomeHoje(DateTime data) {
    const diasSemana = [
      'segunda-feira',
      'terça-feira',
      'quarta-feira',
      'quinta-feira',
      'sexta-feira',
      'sábado',
      'domingo',
    ];
    const meses = [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ];
    return '${diasSemana[data.weekday - 1]}, ${data.day} de ${meses[data.month - 1]}';
  }
}

class _CartaoJornada extends StatelessWidget {
  const _CartaoJornada({
    required this.proximo,
    required this.ocupado,
    required this.quantidadePontos,
    required this.pontos,
    required this.aoRegistrarPonto,
  });

  final String? proximo;
  final bool ocupado;
  final int quantidadePontos;
  final List<Map<String, dynamic>> pontos;
  final VoidCallback? aoRegistrarPonto;

  static const nomes = PainelFuncionario._nomes;

  @override
  Widget build(BuildContext contexto) => Container(
    padding: const EdgeInsets.all(21),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(27),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFB18AEF), Color(0xFF8C58D8), Color(0xFF7447C2)],
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x269B6AE8),
          blurRadius: 22,
          offset: Offset(0, 11),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: -48,
          top: -53,
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .1),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 17,
                ),
                const SizedBox(width: 7),
                Text(
                  'SUA JORNADA HOJE',
                  style: Theme.of(contexto).textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: .9),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 19),
            Text(
              proximo == null
                  ? 'Jornada concluída'
                  : 'Tudo pronto\npara ${nomes[proximo]!.toLowerCase()}',
              style: Theme.of(contexto).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                height: 1.12,
                letterSpacing: -.75,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              quantidadePontos == 0
                  ? 'Registre seu primeiro ponto do dia.'
                  : '$quantidadePontos ${quantidadePontos == 1 ? 'registro realizado' : 'registros realizados'} hoje',
              style: Theme.of(contexto).textTheme.bodySmall
                  ?.copyWith(color: Colors.white.withValues(alpha: .88)),
            ),
            const SizedBox(height: 22),
            _ProgressoJornada(proximo: proximo, pontos: pontos),
            const SizedBox(height: 21),
            if (proximo != null)
              SizedBox(
                height: 46,
                child: FilledButton.tonalIcon(
                  onPressed: ocupado ? null : aoRegistrarPonto,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF7447C2),
                    disabledBackgroundColor: Colors.white.withValues(
                      alpha: .55,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 17),
                  ),
                  icon: ocupado
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.fingerprint_rounded, size: 20),
                  label: Text('Registrar ${nomes[proximo] ?? 'ponto'}'),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class _ProgressoJornada extends StatelessWidget {
  const _ProgressoJornada({required this.proximo, required this.pontos});

  final String? proximo;
  final List<Map<String, dynamic>> pontos;

  static const _etapas = [
    ('entrada', 'Entrada'),
    ('inicio_intervalo', 'Início do\nintervalo'),
    ('fim_intervalo', 'Fim do\nintervalo'),
    ('saida', 'Saída'),
  ];

  @override
  Widget build(BuildContext contexto) {
    final concluidos = pontos.map((ponto) => '${ponto['tipo']}').toSet();
    return Row(
      children: [
        for (var indice = 0; indice < _etapas.length; indice++) ...[
          Expanded(
            flex: 3,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: concluidos.contains(_etapas[indice].$1)
                        ? Colors.white
                        : proximo == _etapas[indice].$1
                        ? Colors.white.withValues(alpha: .28)
                        : Colors.white.withValues(alpha: .12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .62),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    concluidos.contains(_etapas[indice].$1)
                        ? Icons.check_rounded
                        : proximo == _etapas[indice].$1
                        ? Icons.more_horiz_rounded
                        : Icons.circle_outlined,
                    size: 17,
                    color: concluidos.contains(_etapas[indice].$1)
                        ? const Color(0xFF8055C8)
                        : Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _etapas[indice].$2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .94),
                    fontSize: 9.5,
                    height: 1.05,
                    fontWeight: proximo == _etapas[indice].$1
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (indice < _etapas.length - 1)
            Expanded(
              flex: 1,
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 22),
                color: concluidos.contains(_etapas[indice].$1)
                    ? Colors.white.withValues(alpha: .82)
                    : Colors.white.withValues(alpha: .28),
              ),
            ),
        ],
      ],
    );
  }
}

class _ItemPonto extends StatelessWidget {
  const _ItemPonto({required this.ponto});

  final Map<String, dynamic> ponto;

  @override
  Widget build(BuildContext contexto) {
    final tipo = '${ponto['tipo']}';
    final instante = DataHora.doBanco(ponto['registrado_em']);
    final data = instante == null
        ? 'Horário indisponível'
        : DateFormat('dd/MM/yyyy').format(instante);
    final horario = instante == null
        ? '--:--'
        : DateFormat('HH:mm').format(instante);
    final ehSaida = tipo == 'saida';
    final icone = PainelFuncionario._icones[tipo] ?? Icons.schedule_rounded;
    final rotulo = PainelFuncionario._nomes[tipo] ?? tipo;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0EDF3)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
        leading: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: ehSaida ? const Color(0xFFEDE7F8) : const Color(0xFFF4F0FA),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icone, color: const Color(0xFF8055C8), size: 21),
        ),
        title: Text(
          rotulo,
          style: const TextStyle(color: _corTexto, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          data,
          style: const TextStyle(color: _corSecundaria, fontSize: 12),
        ),
        trailing: Text(
          horario,
          style: const TextStyle(
            color: _corTexto,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}

class _PontosVazios extends StatelessWidget {
  const _PontosVazios();

  @override
  Widget build(BuildContext contexto) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 27),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFF0EDF3)),
    ),
    child: const Column(
      children: [
        Icon(Icons.event_available_rounded, size: 30, color: Color(0xFF9B6AE8)),
        SizedBox(height: 9),
        Text(
          'Nenhum registro por aqui',
          style: TextStyle(color: _corTexto, fontWeight: FontWeight.w600),
        ),
        SizedBox(height: 4),
        Text(
          'Seus pontos do dia vão aparecer nesta lista.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _corSecundaria, fontSize: 13),
        ),
      ],
    ),
  );
}
