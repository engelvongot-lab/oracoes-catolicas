import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'atualizacao.dart';
import 'estado.dart';
import 'telas/categoria.dart';
import 'telas/inicio.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final estado = await EstadoApp.iniciar();
  runApp(AppOracoes(estado: estado));
  void abrir(String id) {
    final c = estado.conteudo.categoria(id);
    final nav = chaveNavegador.currentContext;
    if (c != null && nav != null) abrirCategoria(nav, c);
  }

  estado.lembretes.aoTocar = abrir;
  // Consulta de versão nova em paralelo, sem esperar os lembretes.
  unawaited(_avisarSeHouverVersaoNova());
  final inicial = await estado.lembretes.iniciar();
  if (inicial != null) WidgetsBinding.instance.addPostFrameCallback((_) => abrir(inicial));
}

/// Android e Windows: avisa se há versão nova publicada no GitHub.
Future<void> _avisarSeHouverVersaoNova() async {
  final nova = await VerificadorAtualizacao().verificar();
  final contexto = chaveNavegador.currentContext;
  debugPrint('Atualização: ${nova == null ? 'sem aviso' : 'mostrando aviso'} (tela pronta: ${contexto != null})');
  if (nova != null && contexto != null && contexto.mounted) {
    await mostrarAvisoAtualizacao(contexto, nova);
  }
}

/// Usada para abrir a categoria quando o usuário toca num lembrete.
final chaveNavegador = GlobalKey<NavigatorState>();

class AppOracoes extends StatelessWidget {
  const AppOracoes({super.key, required this.estado});

  final EstadoApp estado;

  @override
  Widget build(BuildContext context) {
    return EscopoApp(
      estado: estado,
      child: ListenableBuilder(
        listenable: estado,
        builder: (context, _) => MaterialApp(
          title: 'Orações Católicas',
          debugShowCheckedModeBanner: false,
          navigatorKey: chaveNavegador,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: estado.tema,
          theme: _tema(Brightness.light),
          darkTheme: _tema(Brightness.dark),
          home: const TelaPrincipal(),
        ),
      ),
    );
  }

  ThemeData _tema(Brightness brilho) => ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7A1F2B), // vinho
          brightness: brilho,
        ),
        useMaterial3: true,
      );
}
