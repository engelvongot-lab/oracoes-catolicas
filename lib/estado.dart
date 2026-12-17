import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'leitor.dart';
import 'lembretes.dart';
import 'modelos.dart';

/// Como mostrar as orações que têm versão em Latim.
enum ModoIdioma { portugues, latim, ambos }

/// Estado global do app: conteúdo, preferências e leitor de voz.
class EstadoApp extends ChangeNotifier {
  EstadoApp(this.conteudo, this._prefs) : lembretes = ServicoLembretes(_prefs) {
    _favoritos = (_prefs.getStringList('favoritos') ?? const []).toSet();
    modoIdioma = ModoIdioma.values[_prefs.getInt('modoIdioma') ?? 0];
    tema = ThemeMode.values[_prefs.getInt('tema') ?? 0];
    escalaTexto = _prefs.getDouble('escalaTexto') ?? 1.0;
    leitor.velocidade = _prefs.getDouble('velocidadeVoz') ?? 0.45;
  }

  static Future<EstadoApp> iniciar() async {
    final conteudo = await Conteudo.carregar();
    final prefs = await SharedPreferences.getInstance();
    return EstadoApp(conteudo, prefs);
  }

  final Conteudo conteudo;
  final SharedPreferences _prefs;
  final Leitor leitor = Leitor();
  final ServicoLembretes lembretes;

  Future<void> alterarLembrete(Lembrete l, {bool? ativo, int? hora, int? minuto}) async {
    if (ativo == true && !l.ativo) await lembretes.pedirPermissao();
    l
      ..ativo = ativo ?? l.ativo
      ..hora = hora ?? l.hora
      ..minuto = minuto ?? l.minuto;
    notifyListeners();
    await lembretes.salvarEAgendar();
  }

  late Set<String> _favoritos;
  late ModoIdioma modoIdioma;
  late ThemeMode tema;
  late double escalaTexto;

  bool ehFavorita(String id) => _favoritos.contains(id);

  List<Oracao> get favoritas =>
      conteudo.emOrdemAlfabetica().where((o) => _favoritos.contains(o.id)).toList();

  void alternarFavorita(String id) {
    if (!_favoritos.remove(id)) _favoritos.add(id);
    _prefs.setStringList('favoritos', _favoritos.toList());
    notifyListeners();
  }

  void definirModoIdioma(ModoIdioma m) {
    modoIdioma = m;
    _prefs.setInt('modoIdioma', m.index);
    notifyListeners();
  }

  void definirTema(ThemeMode t) {
    tema = t;
    _prefs.setInt('tema', t.index);
    notifyListeners();
  }

  void definirEscalaTexto(double e) {
    escalaTexto = e.clamp(0.8, 2.0);
    _prefs.setDouble('escalaTexto', escalaTexto);
    notifyListeners();
  }

  void definirVelocidadeVoz(double v) {
    leitor.velocidade = v;
    _prefs.setDouble('velocidadeVoz', v);
    notifyListeners();
  }

  @override
  void dispose() {
    leitor.dispose();
    super.dispose();
  }
}

/// Dá acesso ao [EstadoApp] em qualquer tela: `EscopoApp.of(context)`.
class EscopoApp extends InheritedNotifier<EstadoApp> {
  const EscopoApp({super.key, required EstadoApp estado, required super.child})
      : super(notifier: estado);

  static EstadoApp of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EscopoApp>()!.notifier!;
}

/// Ícones das categorias (nomes usados em categorias.json).
const iconesCategorias = <String, IconData>{
  'wb_sunny': Icons.wb_sunny_outlined,
  'restaurant': Icons.restaurant,
  'emoji_food_beverage': Icons.emoji_food_beverage_outlined,
  'schedule': Icons.schedule,
  'bedtime': Icons.bedtime_outlined,
  'healing': Icons.healing_outlined,
  'church': Icons.church_outlined,
  'celebration': Icons.celebration_outlined,
  'volunteer_activism': Icons.volunteer_activism_outlined,
  'local_florist': Icons.local_florist_outlined,
  'radio_button_checked': Icons.radio_button_checked,
  'family_restroom': Icons.family_restroom,
  'shield': Icons.shield_outlined,
  'public': Icons.public,
  'local_fire_department': Icons.local_fire_department_outlined,
  'event': Icons.event_outlined,
  'star': Icons.star_outline,
  'menu_book': Icons.menu_book_outlined,
};

IconData iconeDe(Categoria c) => iconesCategorias[c.icone] ?? Icons.star_outline;
