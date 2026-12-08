import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'controle_aplicativo.dart';
import 'telas/tela_inicio.dart';
import 'telas/tela_entrada.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: AplicativoPonto()));
}

class AplicativoPonto extends ConsumerWidget {
  const AplicativoPonto({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aplicativo = ref.watch(provedorAplicativo);
    return MaterialApp(
      title: 'Ponto & Escala',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9B6AE8),
          primary: const Color(0xFF8C58D8),
          surface: const Color(0xFFFFFEFF),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F7FA),
        textTheme: GoogleFonts.interTextTheme().apply(
          bodyColor: const Color(0xFF211D29),
          displayColor: const Color(0xFF211D29),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF8F7FA),
          foregroundColor: Color(0xFF211D29),
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 17,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFE9E4EF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFE9E4EF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFF9B6AE8), width: 1.5),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF9B6AE8),
            foregroundColor: Colors.white,
            minimumSize: const Size(56, 54),
            shape: const StadiumBorder(),
            textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      home: aplicativo.carregando
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : aplicativo.sessao == null
          ? const TelaEntrada()
          : const TelaInicio(),
    );
  }
}
