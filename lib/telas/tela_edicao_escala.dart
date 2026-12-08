import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../controle_aplicativo.dart';
import '../utilitarios/data_hora.dart';

const _destaque = Color(0xFF9B6AE8);

class TelaEdicaoEscala extends ConsumerStatefulWidget {
  const TelaEdicaoEscala({super.key, this.escala});
  final Map<String, dynamic>? escala;

  @override
  ConsumerState<TelaEdicaoEscala> createState() => _EstadoTelaEdicaoEscala();
}

class _EstadoTelaEdicaoEscala extends ConsumerState<TelaEdicaoEscala> {
  BuildContext get contexto => context;
  final _observacao = TextEditingController();
  final Set<String> _diasSelecionados = {};
  late DateTime _mes;
  String? _usuarioId;
  int _etapa = 0;
  bool _turnoNoturno = false;
  TimeOfDay _inicio = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _inicioIntervalo = const TimeOfDay(hour: 12, minute: 0);
  TimeOfDay _fimIntervalo = const TimeOfDay(hour: 13, minute: 0);
  TimeOfDay _fim = const TimeOfDay(hour: 17, minute: 0);
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final escala = widget.escala;
    final inicio = DataHora.doBanco(escala?['inicio']);
    final fim = DataHora.doBanco(escala?['fim']);
    final inicioIntervalo = DataHora.doBanco(escala?['inicio_intervalo']);
    final fimIntervalo = DataHora.doBanco(escala?['fim_intervalo']);
    final dia = inicio == null
        ? DateTime.now()
        : DateTime(inicio.year, inicio.month, inicio.day);
    _mes = DateTime(dia.year, dia.month);
    if (escala != null) {
      _etapa = 1;
      _usuarioId = '${escala['usuario_id']}';
      _diasSelecionados.add(DataHora.chaveDia(dia));
      _inicio = _horarioDe(inicio) ?? _inicio;
      _inicioIntervalo = _horarioDe(inicioIntervalo) ?? _inicioIntervalo;
      _fimIntervalo = _horarioDe(fimIntervalo) ?? _fimIntervalo;
      _fim = _horarioDe(fim) ?? _fim;
      _turnoNoturno =
          fim != null && DateTime(fim.year, fim.month, fim.day).isAfter(dia);
      _observacao.text = '${escala['observacao'] ?? ''}';
    }
  }

  TimeOfDay? _horarioDe(DateTime? valor) =>
      valor == null ? null : TimeOfDay(hour: valor.hour, minute: valor.minute);

  @override
  void dispose() {
    _observacao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext contexto) {
    final aplicativo = ref.watch(provedorAplicativo);
    final controle = ref.read(provedorAplicativo.notifier);
    final editando = widget.escala != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          editando
              ? 'Editar escala'
              : _etapa == 0
              ? 'Nova escala'
              : 'Horários do turno',
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (!editando && _etapa == 1) {
              setState(() => _etapa = 0);
            } else {
              Navigator.of(contexto).pop(false);
            }
          },
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  _CabecalhoEtapas(etapa: editando ? 1 : _etapa),
                  const SizedBox(height: 20),
                  if (_etapa == 0 && !editando) ...[
                    _campoFuncionario(aplicativo.usuarios),
                    const SizedBox(height: 18),
                    _calendario(),
                    const SizedBox(height: 12),
                    Text(
                      '${_diasSelecionados.length} ${_diasSelecionados.length == 1 ? 'dia selecionado' : 'dias selecionados'}',
                      style: const TextStyle(
                        color: Color(0xFF817B8A),
                        fontSize: 13,
                      ),
                    ),
                  ] else ...[
                    if (editando) _campoFuncionario(aplicativo.usuarios),
                    _resumoDatasSelecionadas(),
                    const SizedBox(height: 15),
                    _campoHorario(
                      'Início do turno',
                      _inicio,
                      (valor) => setState(() => _inicio = valor),
                      Icons.wb_sunny_outlined,
                    ),
                    _campoHorario(
                      'Início do intervalo',
                      _inicioIntervalo,
                      (valor) => setState(() => _inicioIntervalo = valor),
                      Icons.coffee_outlined,
                    ),
                    _campoHorario(
                      'Fim do intervalo',
                      _fimIntervalo,
                      (valor) => setState(() => _fimIntervalo = valor),
                      Icons.free_breakfast_outlined,
                    ),
                    _campoHorario(
                      'Fim do turno',
                      _fim,
                      (valor) => setState(() => _fim = valor),
                      Icons.nights_stay_outlined,
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 2),
                      title: const Text('Turno termina no dia seguinte'),
                      subtitle: const Text(
                        'Ative para turnos que atravessam a meia-noite.',
                      ),
                      value: _turnoNoturno,
                      activeThumbColor: _destaque,
                      onChanged: (valor) =>
                          setState(() => _turnoNoturno = valor),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _observacao,
                      maxLength: 255,
                      decoration: const InputDecoration(
                        labelText: 'Observação',
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                  ],
                  if (aplicativo.erro != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      aplicativo.erro!,
                      style: TextStyle(
                        color: Theme.of(contexto).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _salvando
                      ? null
                      : () => _etapa == 0 && !editando
                            ? _continuar()
                            : _salvar(controle),
                  child: _salvando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _etapa == 0 && !editando
                              ? 'Próximo'
                              : editando
                              ? 'Salvar alterações'
                              : 'Salvar ${_diasSelecionados.length} escalas',
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _campoFuncionario(List<Map<String, dynamic>> usuarios) =>
      DropdownButtonFormField<String>(
        initialValue: _usuarioId,
        decoration: const InputDecoration(
          labelText: 'Pessoa',
          prefixIcon: Icon(Icons.person_outline_rounded),
        ),
        items: usuarios
            .map(
              (usuario) => DropdownMenuItem<String>(
                value: '${usuario['id']}',
                child: Text(
                  '${usuario['nome']}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (valor) => setState(() => _usuarioId = valor),
      );

  Widget _resumoDatasSelecionadas() {
    final dates = _diasSelecionados.toList()..sort();
    final dados = dates.map((chave) => DateTime.parse(chave)).toList();
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF2ECFB),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available_rounded, color: Color(0xFF8055C8)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              dados.isEmpty
                  ? 'Selecione uma data'
                  : dados
                        .map((data) => DateFormat('dd/MM').format(data))
                        .join(', '),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF4D3B68),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendario() {
    final primeiroDia = DateTime(_mes.year, _mes.month, 1);
    final dias = DateTime(_mes.year, _mes.month + 1, 0).day;
    final deslocamento = primeiroDia.weekday - 1;
    final count = ((deslocamento + dias) / 7).ceil() * 7;
    const diasSemana = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF0EDF3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () =>
                    setState(() => _mes = DateTime(_mes.year, _mes.month - 1)),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  _nomeMes(_mes),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                onPressed: () =>
                    setState(() => _mes = DateTime(_mes.year, _mes.month + 1)),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Row(
            children: diasSemana
                .map(
                  (dia) => Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          dia,
                          style: const TextStyle(
                            color: Color(0xFF817B8A),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemBuilder: (contexto, indice) {
              final numeroDia = indice - deslocamento + 1;
              if (numeroDia < 1 || numeroDia > dias) {
                return const SizedBox.shrink();
              }
              final data = DateTime(_mes.year, _mes.month, numeroDia);
              final chave = DataHora.chaveDia(data);
              final selecionado = _diasSelecionados.contains(chave);
              return InkWell(
                customBorder: const CircleBorder(),
                onTap: () => setState(
                  () => selecionado
                      ? _diasSelecionados.remove(chave)
                      : _diasSelecionados.add(chave),
                ),
                child: CircleAvatar(
                  backgroundColor: selecionado ? _destaque : Colors.transparent,
                  child: Text(
                    '$numeroDia',
                    style: TextStyle(
                      color: selecionado
                          ? Colors.white
                          : const Color(0xFF393340),
                      fontWeight: selecionado
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _campoHorario(
    String rotulo,
    TimeOfDay horarioAtual,
    ValueChanged<TimeOfDay> aoAlterar,
    IconData icone,
  ) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: const Color(0xFFF0EDF3)),
    ),
    child: ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFF2ECFB),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icone, color: const Color(0xFF8055C8), size: 20),
      ),
      title: Text(
        rotulo,
        style: const TextStyle(fontSize: 13, color: Color(0xFF716A79)),
      ),
      trailing: Text(
        horarioAtual.format(contexto),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      onTap: () async {
        final selecionado = await showTimePicker(
          context: contexto,
          initialTime: horarioAtual,
        );
        if (selecionado != null) aoAlterar(selecionado);
      },
    ),
  );

  void _continuar() {
    if (_usuarioId == null) {
      _mensagem('Selecione a pessoa da escala.');
    } else if (_diasSelecionados.isEmpty) {
      _mensagem('Selecione pelo menos um dia.');
    } else {
      setState(() => _etapa = 1);
    }
  }

  DateTime _comporHorario(
    DateTime dia,
    TimeOfDay horario, [
    int diasAdicionais = 0,
  ]) => DateTime(
    dia.year,
    dia.month,
    dia.day + diasAdicionais,
    horario.hour,
    horario.minute,
  );

  String _nomeMes(DateTime data) {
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
    return '${meses[data.month - 1]} ${data.year}';
  }

  Map<String, dynamic> _escalaDoDia(DateTime dia) {
    final inicio = _comporHorario(dia, _inicio);
    final minutoInicio = _inicio.hour * 60 + _inicio.minute;
    final minutoInicioIntervalo =
        _inicioIntervalo.hour * 60 + _inicioIntervalo.minute;
    final minutoFimIntervalo = _fimIntervalo.hour * 60 + _fimIntervalo.minute;
    final inicioIntervalo = _comporHorario(
      dia,
      _inicioIntervalo,
      minutoInicioIntervalo < minutoInicio ? 1 : 0,
    );
    final fimIntervalo = _comporHorario(
      dia,
      _fimIntervalo,
      minutoFimIntervalo < minutoInicioIntervalo
          ? 1
          : (minutoInicioIntervalo < minutoInicio ? 1 : 0),
    );
    final fim = _comporHorario(dia, _fim, _turnoNoturno ? 1 : 0);
    if (!inicioIntervalo.isAfter(inicio) ||
        !fimIntervalo.isAfter(inicioIntervalo) ||
        !fim.isAfter(fimIntervalo)) {
      throw const FormatException(
        'Confira a ordem dos quatro horários e a opção de turno noturno.',
      );
    }
    return {
      'inicio': DataHora.paraBanco(inicio),
      'inicio_intervalo': DataHora.paraBanco(inicioIntervalo),
      'fim_intervalo': DataHora.paraBanco(fimIntervalo),
      'fim': DataHora.paraBanco(fim),
      'observacao': _observacao.text.trim(),
    };
  }

  Future<void> _salvar(ControleAplicativo controle) async {
    if (_usuarioId == null) {
      _mensagem('Selecione a pessoa da escala.');
      return;
    }
    final dias = _diasSelecionados.toList()..sort();
    if (dias.isEmpty) {
      _mensagem('Selecione pelo menos um dia.');
      return;
    }
    setState(() => _salvando = true);
    try {
      if (widget.escala != null) {
        final dia = DateTime.parse(dias.single);
        await controle.salvarEscala({
          'usuario_id': _usuarioId,
          ..._escalaDoDia(dia),
        }, id: '${widget.escala!['id']}');
      } else {
        await controle.salvarEscalasEmLote({
          'usuario_id': _usuarioId,
          'observacao': _observacao.text.trim(),
          'escalas': dias.map((chave) {
            final dia = DateTime.parse(chave);
            final escala = _escalaDoDia(dia);
            escala.remove('observacao');
            return escala;
          }).toList(),
        });
      }
      if (mounted) Navigator.of(contexto).pop(true);
    } catch (erro) {
      _mensagem(erro.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _mensagem(String mensagem) {
    ScaffoldMessenger.of(contexto)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }
}

class _CabecalhoEtapas extends StatelessWidget {
  const _CabecalhoEtapas({required this.etapa});
  final int etapa;

  @override
  Widget build(BuildContext contexto) => Row(
    children: [
      _etapa(1, 'Pessoa e dias', etapa >= 1),
      const Expanded(child: Divider(indent: 8, endIndent: 8)),
      _etapa(2, 'Horários', etapa >= 1),
    ],
  );

  Widget _etapa(int numero, String rotulo, bool ativo) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CircleAvatar(
        radius: 14,
        backgroundColor: ativo ? _destaque : const Color(0xFFE9E4EF),
        child: Text(
          '$numero',
          style: TextStyle(
            color: ativo ? Colors.white : const Color(0xFF817B8A),
            fontSize: 12,
          ),
        ),
      ),
      const SizedBox(width: 7),
      Text(
        rotulo,
        style: TextStyle(
          color: ativo ? const Color(0xFF4D3B68) : const Color(0xFF817B8A),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}
