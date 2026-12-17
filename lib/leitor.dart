import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Idioma da leitura em voz alta.
enum IdiomaFala { portugues, latim }

/// Leitura em voz alta usando as vozes do próprio sistema (gratuitas e offline
/// no Android e no Windows; no iPhone, as vozes do Safari).
///
/// Não existe voz de Latim nos sistemas, então o Latim é lido pela voz
/// italiana, cuja pronúncia é muito próxima do Latim eclesiástico. Antes de
/// ler, o texto passa por [latimParaItaliano] para corrigir as diferenças.
class Leitor extends ChangeNotifier {
  final FlutterTts _tts = FlutterTts();
  bool _pronto = false;
  String? _lendoId;
  int _geracao = 0;
  double velocidade = 0.45;

  /// Id da oração que está sendo lida agora, ou null.
  String? get lendoId => _lendoId;

  Future<void> _preparar() async {
    if (_pronto) return;
    _pronto = true;
    _tts.setCompletionHandler(_terminou);
    _tts.setCancelHandler(_terminou);
    _tts.setErrorHandler((_) => _terminou());
    try {
      // speak() só termina quando a fala acabar (usado no Terço guiado).
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
  }

  void _terminou() {
    _lendoId = null;
    notifyListeners();
  }

  static String codigoIdioma(IdiomaFala idioma) =>
      idioma == IdiomaFala.portugues ? 'pt-BR' : 'it-IT';

  /// Diz se o sistema tem uma voz para o idioma (null se não souber dizer).
  Future<bool?> temVoz(IdiomaFala idioma) async {
    await _preparar();
    try {
      final r = await _tts.isLanguageAvailable(codigoIdioma(idioma));
      if (r is bool) return r;
    } catch (_) {}
    return null;
  }

  /// Lê o texto e só retorna quando a leitura termina. Devolve `true` se foi
  /// lido até o fim e `false` se foi interrompido por [parar] ou outra leitura.
  Future<bool> ler(String id, String texto, IdiomaFala idioma) async {
    await _preparar();
    await parar();
    final geracao = ++_geracao;
    final fala = idioma == IdiomaFala.latim
        ? latimParaItaliano(limparParaFala(texto))
        : limparParaFala(texto);
    await _tts.setLanguage(codigoIdioma(idioma));
    await _tts.setSpeechRate(velocidade);
    _lendoId = id;
    notifyListeners();
    try {
      await _tts.speak(fala);
    } catch (_) {}
    final completo = geracao == _geracao && _lendoId == id;
    if (completo) {
      _lendoId = null;
      notifyListeners();
    }
    return completo;
  }

  Future<void> parar() async {
    _geracao++;
    if (_lendoId != null) {
      _lendoId = null;
      notifyListeners();
    }
    try {
      await _tts.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    unawaited(_tts.stop());
    super.dispose();
  }
}

/// Remove marcações que não devem ser lidas (V., R., reticências de
/// "Ave Maria...") e troca listas numeradas por pausas.
String limparParaFala(String texto) {
  return texto
      .split('\n')
      .map((l) => l
          .replaceFirst(RegExp(r'^\s*[VR]\.\s*'), '')
          .replaceFirst(RegExp(r'^\s*\d+\.\s*'), '')
          .replaceAll('...', '.'))
      .join('\n');
}

/// Adapta a grafia latina para que a voz italiana leia com a pronúncia
/// eclesiástica (romana).
String latimParaItaliano(String texto) {
  var t = texto;
  const trocas = {
    'mihi': 'michi',
    'Mihi': 'Michi',
    'nihil': 'nichil',
    'Nihil': 'Nichil',
    'Michael': 'Micael',
    'Israel': 'Israel',
  };
  trocas.forEach((de, para) => t = t.replaceAll(RegExp('\\b$de\\b'), para));
  t = t
      .replaceAll('ae', 'e')
      .replaceAll('Ae', 'E')
      .replaceAll('oe', 'e')
      .replaceAll('Oe', 'E')
      .replaceAll('ph', 'f')
      .replaceAll('th', 't')
      .replaceAll('Th', 'T')
      .replaceAll('y', 'i')
      // "ti" antes de vogal soa "zi" (gratia → grazia), exceto depois de s, t ou x.
      .replaceAllMapped(RegExp(r'([^stx])ti([aeiou])'), (m) => '${m[1]}zi${m[2]}');
  return t;
}
