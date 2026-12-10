import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controle_aplicativo.dart';

class DialogoAlteracaoSenha extends ConsumerStatefulWidget {
  const DialogoAlteracaoSenha({super.key, required this.usuario});
  final Map<String, dynamic> usuario;

  @override
  ConsumerState<DialogoAlteracaoSenha> createState() => _EstadoAlteracaoSenha();
}

class _EstadoAlteracaoSenha extends ConsumerState<DialogoAlteracaoSenha> {
  final _formulario = GlobalKey<FormState>();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  bool _ocultar = true;
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext contexto) => PopScope(
    canPop: !_salvando,
    child: AlertDialog(
      title: const Text('Alterar senha'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${widget.usuario['nome']}'),
                Text(
                  '${widget.usuario['email']}',
                  style: const TextStyle(color: Color(0xFF817B8A)),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _senha,
                  autofocus: true,
                  enabled: !_salvando,
                  obscureText: _ocultar,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Nova senha',
                    suffixIcon: IconButton(
                      tooltip: _ocultar ? 'Mostrar senhas' : 'Ocultar senhas',
                      onPressed: _salvando
                          ? null
                          : () => setState(() => _ocultar = !_ocultar),
                      icon: Icon(
                        _ocultar
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (valor) {
                    if (valor == null || valor.isEmpty) {
                      return 'Informe a nova senha';
                    }
                    if (utf8.encode(valor).length > 72) {
                      return 'Use uma senha de até 72 bytes em UTF-8';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmacao,
                  enabled: !_salvando,
                  obscureText: _ocultar,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Confirmar nova senha',
                  ),
                  validator: (valor) => valor == null || valor.isEmpty
                      ? 'Confirme a nova senha'
                      : valor != _senha.text
                      ? 'As senhas não coincidem'
                      : null,
                  onFieldSubmitted: (_) {
                    if (!_salvando) _salvar();
                  },
                ),
                if (_erro != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _erro!,
                    style: TextStyle(
                      color: Theme.of(contexto).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.of(contexto).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _salvando ? null : _salvar,
          child: _salvando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Salvar senha'),
        ),
      ],
    ),
  );

  Future<void> _salvar() async {
    if (_salvando || !_formulario.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await ref
          .read(provedorAplicativo.notifier)
          .alterarSenhaUsuario('${widget.usuario['id']}', _senha.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (erro) {
      if (mounted) {
        setState(
          () => _erro = erro is FormatException
              ? erro.message
              : erro.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }
}
