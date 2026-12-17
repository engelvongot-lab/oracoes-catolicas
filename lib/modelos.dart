import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Uma categoria (ocasião ou momento) em que as orações são agrupadas.
class Categoria {
  Categoria({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.icone,
    this.horaInicio,
    this.horaFim,
  });

  factory Categoria.fromJson(Map<String, dynamic> j) {
    final h = j['horario'] as List<dynamic>?;
    return Categoria(
      id: j['id'] as String,
      nome: j['nome'] as String,
      descricao: j['descricao'] as String? ?? '',
      icone: j['icone'] as String? ?? 'star',
      horaInicio: h == null ? null : h[0] as int,
      horaFim: h == null ? null : h[1] as int,
    );
  }

  final String id;
  final String nome;
  final String descricao;
  final String icone;

  /// Faixa de horário em que a categoria é sugerida na tela inicial.
  final int? horaInicio;
  final int? horaFim;

  bool sugeridaNaHora(int hora) {
    final ini = horaInicio, fim = horaFim;
    if (ini == null || fim == null) return false;
    if (ini <= fim) return hora >= ini && hora < fim;
    return hora >= ini || hora < fim; // faixa que passa da meia-noite
  }
}

/// Uma oração (ou um guia, como "Como se confessar").
class Oracao {
  Oracao({
    required this.id,
    required this.tituloPt,
    required this.tituloLa,
    required this.textoPt,
    required this.textoLa,
    required this.categorias,
    required this.tempos,
    required this.nota,
    required this.fonte,
    required this.tipo,
  });

  factory Oracao.fromJson(Map<String, dynamic> j) {
    final titulo = j['titulo'] as Map<String, dynamic>;
    final texto = j['texto'] as Map<String, dynamic>;
    return Oracao(
      id: j['id'] as String,
      tituloPt: titulo['pt'] as String,
      tituloLa: titulo['la'] as String? ?? '',
      textoPt: texto['pt'] as String,
      textoLa: texto['la'] as String? ?? '',
      categorias: (j['categorias'] as List<dynamic>).cast<String>(),
      tempos: (j['tempos'] as List<dynamic>? ?? const []).cast<String>(),
      nota: j['nota'] as String? ?? '',
      fonte: j['fonte'] as String? ?? '',
      tipo: j['tipo'] as String? ?? 'oracao',
    );
  }

  final String id;
  final String tituloPt;
  final String tituloLa;
  final String textoPt;
  final String textoLa;
  final List<String> categorias;
  final List<String> tempos;
  final String nota;
  final String fonte;
  final String tipo;

  bool get temLatim => textoLa.isNotEmpty;
  bool get ehGuia => tipo == 'guia';
}

/// Todo o conteúdo do app, carregado dos arquivos em assets/data.
class Conteudo {
  Conteudo(this.categorias, this.oracoes);

  final List<Categoria> categorias;
  final List<Oracao> oracoes;

  static Future<Conteudo> carregar() async {
    final c = jsonDecode(await rootBundle.loadString('assets/data/categorias.json'))
        as Map<String, dynamic>;
    final o = jsonDecode(await rootBundle.loadString('assets/data/oracoes.json'))
        as Map<String, dynamic>;
    return Conteudo(
      (c['categorias'] as List<dynamic>)
          .map((e) => Categoria.fromJson(e as Map<String, dynamic>))
          .toList(),
      (o['oracoes'] as List<dynamic>)
          .map((e) => Oracao.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  List<Oracao> daCategoria(String id) =>
      oracoes.where((o) => o.categorias.contains(id)).toList();

  List<Oracao> doTempo(String tempo) =>
      oracoes.where((o) => o.tempos.contains(tempo)).toList();

  Oracao? porId(String id) {
    for (final o in oracoes) {
      if (o.id == id) return o;
    }
    return null;
  }

  Categoria? categoria(String id) {
    for (final c in categorias) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Oracao> emOrdemAlfabetica() {
    final l = [...oracoes];
    l.sort((a, b) => normalizar(a.tituloPt).compareTo(normalizar(b.tituloPt)));
    return l;
  }

  List<Oracao> buscar(String consulta) {
    final q = normalizar(consulta.trim());
    if (q.isEmpty) return const [];
    final noTitulo = <Oracao>[];
    final noTexto = <Oracao>[];
    for (final o in oracoes) {
      if (normalizar('${o.tituloPt} ${o.tituloLa}').contains(q)) {
        noTitulo.add(o);
      } else if (normalizar('${o.textoPt} ${o.textoLa}').contains(q)) {
        noTexto.add(o);
      }
    }
    return [...noTitulo, ...noTexto];
  }
}

const _acentos = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
  'ç': 'c', 'ñ': 'n',
};

/// Minúsculas e sem acentos, para a busca encontrar "oracao" em "Oração".
String normalizar(String s) {
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    b.write(_acentos[ch] ?? ch);
  }
  return b.toString();
}
