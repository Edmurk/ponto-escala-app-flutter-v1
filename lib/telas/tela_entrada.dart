import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../controle_aplicativo.dart';

const _corTexto = Color(0xFF211D29);

class TelaEntrada extends ConsumerStatefulWidget {
  const TelaEntrada({super.key});

  @override
  ConsumerState<TelaEntrada> createState() => _EstadoTelaEntrada();
}

class _EstadoTelaEntrada extends ConsumerState<TelaEntrada> {
  BuildContext get contexto => context;
  final _chaveFormulario = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _ocultarSenha = true;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext contexto) {
    final aplicativo = ref.watch(provedorAplicativo);
    final size = MediaQuery.sizeOf(contexto);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FA),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _CabecalhoEntrada(altura: size.height < 700 ? 270 : 330),
            Transform.translate(
              offset: const Offset(0, -30),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x140E0719),
                          blurRadius: 30,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _chaveFormulario,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Entrar',
                            style: Theme.of(contexto).textTheme.headlineMedium
                                ?.copyWith(
                                  color: _corTexto,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -1.1,
                                ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Acesse sua conta para acompanhar sua jornada.',
                            style: Theme.of(contexto).textTheme.bodyMedium
                                ?.copyWith(
                                  color: const Color(0xFF817B8A),
                                  height: 1.45,
                                ),
                          ),
                          const SizedBox(height: 25),
                          TextFormField(
                            controller: _email,
                            decoration: const InputDecoration(
                              labelText: 'E-mail',
                              prefixIcon: Icon(Icons.alternate_email_rounded),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [
                              AutofillHints.username,
                              AutofillHints.email,
                            ],
                            validator: (valor) =>
                                valor == null || !valor.contains('@')
                                ? 'Informe um e-mail válido'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _senha,
                            decoration: InputDecoration(
                              labelText: 'Senha',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _ocultarSenha
                                    ? 'Mostrar senha'
                                    : 'Ocultar senha',
                                onPressed: () => setState(
                                  () => _ocultarSenha = !_ocultarSenha,
                                ),
                                icon: Icon(
                                  _ocultarSenha
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            obscureText: _ocultarSenha,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _enviar(),
                            validator: (valor) => valor == null || valor.isEmpty
                                ? 'Informe sua senha'
                                : null,
                          ),
                          if (aplicativo.erro != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF0F1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                aplicativo.erro!,
                                style: const TextStyle(
                                  color: Color(0xFFB4233A),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          FilledButton(
                            onPressed: aplicativo.ocupado ? null : _enviar,
                            child: aplicativo.ocupado
                                ? const SizedBox(
                                    width: 21,
                                    height: 21,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('Entrar'),
                                      SizedBox(width: 9),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 19,
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  void _enviar() {
    if (_chaveFormulario.currentState!.validate()) {
      FocusScope.of(contexto).unfocus();
      ref.read(provedorAplicativo.notifier).entrar(_email.text, _senha.text);
    }
  }
}

class _CabecalhoEntrada extends StatelessWidget {
  const _CabecalhoEntrada({required this.altura});

  final double altura;

  @override
  Widget build(BuildContext contexto) => SizedBox(
    height: altura,
    width: double.infinity,
    child: ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(48)),
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFB993F4),
                  Color(0xFF8B58D8),
                  Color(0xFF7145C3),
                ],
              ),
            ),
          ),
          Positioned(
            top: -altura * .52,
            right: -100,
            child: Container(
              width: altura * 1.2,
              height: altura * 1.2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .12),
              ),
            ),
          ),
          Positioned(
            top: -40,
            left: -75,
            child: Container(
              width: altura * .68,
              height: altura * .68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFD7C0FF).withValues(alpha: .23),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      'assets/imagens/logotipo_branco.svg',
                      width: 52,
                      height: 70,
                      fit: BoxFit.contain,
                      semanticsLabel: 'Logo Ponto & Escala',
                    ),
                    const SizedBox(height: 11),
                    Text(
                      'Ponto & Escala',
                      style: Theme.of(contexto).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.35,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Seu dia, no seu ritmo.',
                      style: Theme.of(contexto).textTheme.bodyMedium
                          ?.copyWith(color: Colors.white.withValues(alpha: .9)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
