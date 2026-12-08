import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../controle_aplicativo.dart';
import '../utilitarios/data_hora.dart';

const _nomes = {
  'entrada': 'Entrada',
  'inicio_intervalo': 'Início do intervalo',
  'fim_intervalo': 'Fim do intervalo',
  'saida': 'Saída',
};

const _icones = {
  'entrada': Icons.login_rounded,
  'inicio_intervalo': Icons.coffee_rounded,
  'fim_intervalo': Icons.play_arrow_rounded,
  'saida': Icons.logout_rounded,
};

class TelaHistorico extends ConsumerStatefulWidget {
  const TelaHistorico({super.key});

  @override
  ConsumerState<TelaHistorico> createState() => _EstadoTelaHistorico();
}

class _EstadoTelaHistorico extends ConsumerState<TelaHistorico> {
  String? _tipo;
  String? _usuarioId;

  @override
  Widget build(BuildContext contexto) {
    final aplicativo = ref.watch(provedorAplicativo);
    final controle = ref.read(provedorAplicativo.notifier);
    final ehAdministrador = aplicativo.sessao?['perfil'] == 'administrador';
    final usuariosPorId = {
      for (final usuario in aplicativo.usuarios) '${usuario['id']}': usuario,
    };
    final registros =
        aplicativo.pontos.where((ponto) {
          return (_tipo == null || ponto['tipo'] == _tipo) &&
              (!ehAdministrador ||
                  _usuarioId == null ||
                  '${ponto['usuario_id']}' == _usuarioId);
        }).toList()..sort((a, b) {
          final horarioA =
              DataHora.doBanco(a['registrado_em']) ?? DateTime(1970);
          final horarioB =
              DataHora.doBanco(b['registrado_em']) ?? DateTime(1970);
          return horarioB.compareTo(horarioA);
        });

    return RefreshIndicator(
      onRefresh: controle.atualizarDados,
      color: const Color(0xFF9B6AE8),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text(
            ehAdministrador
                ? 'Acompanhe os registros da equipe.'
                : 'Consulte os horários dos seus registros.',
            style: Theme.of(contexto).textTheme.bodyMedium
                ?.copyWith(color: const Color(0xFF817B8A)),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: ehAdministrador ? 210 : 250,
                child: DropdownButtonFormField<String?>(
                  initialValue: _tipo,
                  decoration: const InputDecoration(labelText: 'Tipo de ponto'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Todos'),
                    ),
                    ..._nomes.entries.map(
                      (item) => DropdownMenuItem<String?>(
                        value: item.key,
                        child: Text(item.value),
                      ),
                    ),
                  ],
                  onChanged: (valor) => setState(() => _tipo = valor),
                ),
              ),
              if (ehAdministrador)
                SizedBox(
                  width: 260,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _usuarioId,
                    decoration: const InputDecoration(labelText: 'Pessoa'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Toda a equipe'),
                      ),
                      ...aplicativo.usuarios.map(
                        (usuario) => DropdownMenuItem<String?>(
                          value: '${usuario['id']}',
                          child: Text(
                            '${usuario['nome']}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (valor) => setState(() => _usuarioId = valor),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Registros',
                  style: Theme.of(contexto).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '${registros.length} ${registros.length == 1 ? 'item' : 'itens'}',
                style: Theme.of(contexto).textTheme.labelMedium
                    ?.copyWith(color: const Color(0xFF817B8A)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (registros.isEmpty)
            const _HistoricoVazio()
          else
            ...registros.map((registro) {
              final tipo = '${registro['tipo']}';
              final horarioA = DataHora.doBanco(registro['registrado_em']);
              final nome = usuariosPorId['${registro['usuario_id']}']?['nome'];
              return _ItemHistorico(
                rotulo: _nomes[tipo] ?? tipo,
                pessoa: ehAdministrador ? '${nome ?? 'Pessoa'}' : null,
                data: horarioA == null
                    ? 'Data indisponível'
                    : DateFormat('dd/MM/yyyy').format(horarioA),
                horario: horarioA == null
                    ? '--:--'
                    : DateFormat('HH:mm').format(horarioA),
                icone: _icones[tipo] ?? Icons.schedule_rounded,
              );
            }),
        ],
      ),
    );
  }
}

class _ItemHistorico extends StatelessWidget {
  const _ItemHistorico({
    required this.rotulo,
    required this.data,
    required this.horario,
    required this.icone,
    this.pessoa,
  });
  final String rotulo;
  final String data;
  final String horario;
  final IconData icone;
  final String? pessoa;

  @override
  Widget build(BuildContext contexto) => Container(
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
          color: const Color(0xFFF2ECFB),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(icone, color: const Color(0xFF8055C8), size: 21),
      ),
      title: Text(rotulo, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        pessoa == null ? data : '$pessoa • $data',
        style: const TextStyle(color: Color(0xFF817B8A), fontSize: 12),
      ),
      trailing: Text(
        horario,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
  );
}

class _HistoricoVazio extends StatelessWidget {
  const _HistoricoVazio();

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
        Icon(Icons.receipt_long_rounded, size: 30, color: Color(0xFF9B6AE8)),
        SizedBox(height: 9),
        Text(
          'Nenhum registro encontrado',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        SizedBox(height: 4),
        Text(
          'Ajuste os filtros ou registre um ponto.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF817B8A), fontSize: 13),
        ),
      ],
    ),
  );
}
