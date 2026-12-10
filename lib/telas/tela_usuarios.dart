import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controle_aplicativo.dart';
import 'dialogo_alteracao_senha.dart';

class TelaUsuarios extends ConsumerWidget {
  const TelaUsuarios({super.key});

  @override
  Widget build(BuildContext contexto, WidgetRef ref) {
    final aplicativo = ref.watch(provedorAplicativo);
    if (aplicativo.sessao?['perfil'] != 'administrador') {
      return const Center(
        child: Text('Acesso permitido somente ao administrador.'),
      );
    }
    final controle = ref.read(provedorAplicativo.notifier);
    final quantidadeAtivos = aplicativo.usuarios
        .where((usuario) => _estaAtivo(usuario['ativo']))
        .length;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editarUsuario(contexto, ref),
        backgroundColor: const Color(0xFF9B6AE8),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Novo usuário'),
      ),
      body: RefreshIndicator(
        onRefresh: controle.atualizarUsuarios,
        color: const Color(0xFF9B6AE8),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
          children: [
            Text(
              'Acessos e perfis da organização.',
              style: Theme.of(contexto).textTheme.bodyMedium
                  ?.copyWith(color: const Color(0xFF817B8A)),
            ),
            const SizedBox(height: 17),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: const Color(0xFFF0E8FC),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.groups_rounded,
                    color: Color(0xFF8055C8),
                    size: 25,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${aplicativo.usuarios.length} usuários cadastrados',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4D3B68),
                      ),
                    ),
                  ),
                  Text(
                    '$quantidadeAtivos ativos',
                    style: const TextStyle(
                      color: Color(0xFF716A79),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 19),
            if (aplicativo.usuarios.isEmpty)
              const _UsuariosVazios()
            else
              ...aplicativo.usuarios.map(
                (usuario) => _ItemUsuario(
                  usuario: usuario,
                  aoAlterarSenha: () => _alterarSenha(contexto, usuario),
                  aoTocar: () =>
                      _editarUsuario(contexto, ref, usuario: usuario),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _alterarSenha(
    BuildContext contexto,
    Map<String, dynamic> usuario,
  ) async {
    final alterada = await showDialog<bool>(
      context: contexto,
      barrierDismissible: false,
      builder: (_) => DialogoAlteracaoSenha(usuario: usuario),
    );
    if (alterada == true && contexto.mounted) {
      ScaffoldMessenger.of(contexto).showSnackBar(
        SnackBar(content: Text('Senha de ${usuario['nome']} alterada.')),
      );
    }
  }

  Future<void> _editarUsuario(
    BuildContext contexto,
    WidgetRef ref, {
    Map<String, dynamic>? usuario,
  }) async {
    await showDialog<void>(
      context: contexto,
      builder: (_) => _DialogoEdicaoUsuario(usuario: usuario),
    );
  }

  static bool _estaAtivo(Object? valor) =>
      valor == true || valor == 1 || valor == '1' || valor == 'true';
}

class _ItemUsuario extends StatelessWidget {
  const _ItemUsuario({
    required this.usuario,
    required this.aoTocar,
    required this.aoAlterarSenha,
  });
  final Map<String, dynamic> usuario;
  final VoidCallback aoTocar;
  final VoidCallback aoAlterarSenha;

  @override
  Widget build(BuildContext contexto) {
    final nome = '${usuario['nome'] ?? 'Usuário'}';
    final administrador = usuario['perfil'] == 'administrador';
    final ativo = TelaUsuarios._estaAtivo(usuario['ativo']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFF0EDF3)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: aoTocar,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 5,
          ),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFE9DDFB),
            child: Text(
              nome.trim().isEmpty ? '?' : nome.trim()[0].toUpperCase(),
              style: const TextStyle(
                color: Color(0xFF7145C3),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          title: Text(
            nome,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${usuario['email'] ?? ''}\n${administrador ? 'Administrador' : 'Funcionário'} · ${ativo ? 'Ativo' : 'Inativo'}',
            style: const TextStyle(
              color: Color(0xFF817B8A),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          isThreeLine: true,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Alterar senha de $nome',
                onPressed: aoAlterarSenha,
                icon: const Icon(
                  Icons.lock_reset_rounded,
                  color: Color(0xFF7145C3),
                ),
              ),
              IconButton(
                tooltip: 'Editar perfil de $nome',
                onPressed: aoTocar,
                icon: const Icon(Icons.edit_outlined, color: Color(0xFF817B8A)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogoEdicaoUsuario extends ConsumerStatefulWidget {
  const _DialogoEdicaoUsuario({this.usuario});
  final Map<String, dynamic>? usuario;

  @override
  ConsumerState<_DialogoEdicaoUsuario> createState() => _EstadoDialogoUsuario();
}

class _EstadoDialogoUsuario extends ConsumerState<_DialogoEdicaoUsuario> {
  BuildContext get contexto => context;
  final _chaveFormulario = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _email;
  final _senha = TextEditingController();
  late String _perfil;
  late bool _ativo;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _nome = TextEditingController(text: '${widget.usuario?['nome'] ?? ''}');
    _email = TextEditingController(text: '${widget.usuario?['email'] ?? ''}');
    _perfil = '${widget.usuario?['perfil'] ?? 'funcionario'}';
    _ativo = TelaUsuarios._estaAtivo(widget.usuario?['ativo'] ?? true);
  }

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext contexto) {
    final editando = widget.usuario != null;
    return AlertDialog(
      title: Text(editando ? 'Editar usuário' : 'Novo usuário'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _chaveFormulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nome,
                  decoration: const InputDecoration(labelText: 'Nome'),
                  validator: (valor) => valor == null || valor.trim().isEmpty
                      ? 'Informe o nome'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'E-mail'),
                  keyboardType: TextInputType.emailAddress,
                  validator: (valor) => valor == null || !valor.contains('@')
                      ? 'Informe um e-mail válido'
                      : null,
                ),
                if (!editando) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _senha,
                    decoration: const InputDecoration(
                      labelText: 'Senha inicial',
                    ),
                    obscureText: true,
                    validator: (valor) => valor == null || valor.isEmpty
                        ? 'Informe uma senha'
                        : null,
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _perfil,
                  decoration: const InputDecoration(labelText: 'Perfil'),
                  items: const [
                    DropdownMenuItem(
                      value: 'funcionario',
                      child: Text('Funcionário'),
                    ),
                    DropdownMenuItem(
                      value: 'administrador',
                      child: Text('Administrador'),
                    ),
                  ],
                  onChanged: (valor) =>
                      setState(() => _perfil = valor ?? 'funcionario'),
                ),
                if (editando)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Acesso ativo'),
                    value: _ativo,
                    activeThumbColor: const Color(0xFF9B6AE8),
                    onChanged: (valor) => setState(() => _ativo = valor),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.of(contexto).pop(),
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
              : const Text('Salvar'),
        ),
      ],
    );
  }

  Future<void> _salvar() async {
    if (!_chaveFormulario.currentState!.validate()) return;
    setState(() => _salvando = true);
    final dados = <String, dynamic>{
      'nome': _nome.text.trim(),
      'email': _email.text.trim(),
      'perfil': _perfil,
      if (widget.usuario == null) 'senha': _senha.text,
      if (widget.usuario != null) 'ativo': _ativo,
    };
    try {
      await ref
          .read(provedorAplicativo.notifier)
          .salvarUsuario(dados, id: widget.usuario?['id'] as String?);
      if (mounted) Navigator.of(contexto).pop();
    } catch (erro) {
      if (mounted) {
        ScaffoldMessenger.of(contexto).showSnackBar(
          SnackBar(
            content: Text(erro.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }
}

class _UsuariosVazios extends StatelessWidget {
  const _UsuariosVazios();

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
        Icon(Icons.group_outlined, size: 30, color: Color(0xFF9B6AE8)),
        SizedBox(height: 9),
        Text('Nenhum usuário cadastrado'),
        SizedBox(height: 4),
        Text(
          'Cadastre a equipe para criar suas escalas.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF817B8A), fontSize: 13),
        ),
      ],
    ),
  );
}
