import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controle_aplicativo.dart';
import '../utilitarios/data_hora.dart';
import 'tela_edicao_escala.dart';

class TelaEscalas extends ConsumerWidget {
  const TelaEscalas({super.key});

  @override
  Widget build(BuildContext contexto, WidgetRef ref) {
    final aplicativo = ref.watch(provedorAplicativo);
    final controle = ref.read(provedorAplicativo.notifier);
    final ehAdministrador = aplicativo.sessao?['perfil'] == 'administrador';
    final sorted = [...aplicativo.escalas]
      ..sort((a, b) {
        final horarioA = DataHora.doBanco(a['inicio']) ?? DateTime(1970);
        final horarioB = DataHora.doBanco(b['inicio']) ?? DateTime(1970);
        return horarioA.compareTo(horarioB);
      });
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: ehAdministrador
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(contexto).push<bool>(
                MaterialPageRoute(builder: (_) => const TelaEdicaoEscala()),
              ),
              backgroundColor: const Color(0xFF9B6AE8),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nova escala'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: controle.atualizarEscalas,
        color: const Color(0xFF9B6AE8),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
          children: [
            Text(
              ehAdministrador
                  ? 'Organize os turnos da equipe.'
                  : 'Seus próximos turnos.',
              style: Theme.of(contexto).textTheme.bodyMedium
                  ?.copyWith(color: const Color(0xFF817B8A)),
            ),
            const SizedBox(height: 18),
            if (sorted.isEmpty)
              const _EscalasVazias()
            else
              ...sorted.map((escala) {
                final inicio = DataHora.doBanco(escala['inicio']);
                final fim = DataHora.doBanco(escala['fim']);
                final inicioIntervalo = DataHora.doBanco(
                  escala['inicio_intervalo'],
                );
                final fimIntervalo = DataHora.doBanco(escala['fim_intervalo']);
                final pessoa =
                    escala['nome_usuario'] ??
                    aplicativo.usuarios
                        .where(
                          (usuario) =>
                              '${usuario['id']}' == '${escala['usuario_id']}',
                        )
                        .map((usuario) => usuario['nome'])
                        .firstOrNull;
                return _ItemEscala(
                  pessoa: ehAdministrador ? '${pessoa ?? 'Funcionário'}' : null,
                  data: inicio == null
                      ? 'Data indisponível'
                      : _dateLabel(inicio),
                  inicio: inicio == null
                      ? '--:--'
                      : '${inicio.hour.toString().padLeft(2, '0')}:${inicio.minute.toString().padLeft(2, '0')}',
                  fim: fim == null
                      ? '--:--'
                      : '${fim.hour.toString().padLeft(2, '0')}:${fim.minute.toString().padLeft(2, '0')}',
                  intervalo: inicioIntervalo == null || fimIntervalo == null
                      ? 'Almoço não informado'
                      : 'Intervalo ${_timeLabel(inicioIntervalo)}–${_timeLabel(fimIntervalo)}',
                  observacao: '${escala['observacao'] ?? ''}',
                  podeEditar: ehAdministrador,
                  aoTocar: ehAdministrador
                      ? () => Navigator.of(contexto).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => TelaEdicaoEscala(escala: escala),
                          ),
                        )
                      : null,
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _ItemEscala extends StatelessWidget {
  const _ItemEscala({
    required this.data,
    required this.inicio,
    required this.fim,
    required this.intervalo,
    required this.observacao,
    required this.podeEditar,
    this.pessoa,
    this.aoTocar,
  });
  final String data, inicio, fim, intervalo, observacao;
  final String? pessoa;
  final bool podeEditar;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext contexto) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFF0EDF3)),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: aoTocar,
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2ECFB),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    color: Color(0xFF8055C8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      if (pessoa != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          pessoa!,
                          style: const TextStyle(
                            color: Color(0xFF817B8A),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (podeEditar)
                  const Icon(
                    Icons.edit_outlined,
                    size: 19,
                    color: Color(0xFF817B8A),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _BlocoHorario(rotulo: 'Início', valor: inicio),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 17,
                  color: Color(0xFFB2AAB9),
                ),
                Expanded(
                  child: _BlocoHorario(rotulo: 'Fim', valor: fim),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.coffee_outlined,
                  size: 16,
                  color: Color(0xFF8B58D8),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    intervalo,
                    style: const TextStyle(
                      color: Color(0xFF716A79),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            if (observacao.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                observacao,
                style: const TextStyle(color: Color(0xFF817B8A), fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _BlocoHorario extends StatelessWidget {
  const _BlocoHorario({required this.rotulo, required this.valor});
  final String rotulo, valor;

  @override
  Widget build(BuildContext contexto) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        rotulo,
        style: const TextStyle(color: Color(0xFF817B8A), fontSize: 11),
      ),
      const SizedBox(height: 3),
      Text(
        valor,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
      ),
    ],
  );
}

class _EscalasVazias extends StatelessWidget {
  const _EscalasVazias();

  @override
  Widget build(BuildContext contexto) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFF0EDF3)),
    ),
    child: const Column(
      children: [
        Icon(Icons.calendar_month_rounded, size: 30, color: Color(0xFF9B6AE8)),
        SizedBox(height: 9),
        Text(
          'Nenhuma escala cadastrada',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        SizedBox(height: 4),
        Text(
          'As escalas aparecerão aqui.',
          style: TextStyle(color: Color(0xFF817B8A), fontSize: 13),
        ),
      ],
    ),
  );
}

String _dateLabel(DateTime data) {
  const diasSemana = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
  const meses = [
    'jan',
    'fev',
    'mar',
    'abr',
    'mai',
    'jun',
    'jul',
    'ago',
    'set',
    'out',
    'nov',
    'dez',
  ];
  return '${diasSemana[data.weekday - 1]}, ${data.day.toString().padLeft(2, '0')} ${meses[data.month - 1]}';
}

String _timeLabel(DateTime data) =>
    '${data.hour.toString().padLeft(2, '0')}:${data.minute.toString().padLeft(2, '0')}';
