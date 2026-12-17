import 'package:material_ui/material_ui.dart';

import 'estado.dart';
import 'telas/inicio.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final estado = await EstadoApp.iniciar();
  runApp(AppOracoes(estado: estado));
}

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
