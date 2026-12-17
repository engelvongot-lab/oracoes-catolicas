/// Cálculo simplificado do tempo litúrgico (rito romano, calendário do Brasil).
enum TempoLiturgico { advento, natal, quaresma, pascoa, pentecostes, comum }

extension NomeTempo on TempoLiturgico {
  String get id => name;
  String get nome => switch (this) {
        TempoLiturgico.advento => 'Advento',
        TempoLiturgico.natal => 'Tempo do Natal',
        TempoLiturgico.quaresma => 'Quaresma',
        TempoLiturgico.pascoa => 'Tempo Pascal',
        TempoLiturgico.pentecostes => 'Pentecostes',
        TempoLiturgico.comum => 'Tempo Comum',
      };
}

/// Domingo de Páscoa (algoritmo de Meeus/Jones/Butcher, calendário gregoriano).
DateTime domingoDePascoa(int ano) {
  final a = ano % 19;
  final b = ano ~/ 100;
  final c = ano % 100;
  final d = b ~/ 4;
  final e = b % 4;
  final f = (b + 8) ~/ 25;
  final g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4;
  final k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final mes = (h + l - 7 * m + 114) ~/ 31;
  final dia = ((h + l - 7 * m + 114) % 31) + 1;
  return DateTime(ano, mes, dia);
}

/// Primeiro domingo do Advento: o quarto domingo antes do Natal.
DateTime inicioDoAdvento(int ano) {
  final natal = DateTime(ano, 12, 25);
  // Domingo imediatamente anterior ao Natal (weekday: 7 = domingo).
  final diasAteDomingo = natal.weekday % 7;
  final quartoDomingo = natal.subtract(Duration(days: diasAteDomingo == 0 ? 7 : diasAteDomingo));
  return quartoDomingo.subtract(const Duration(days: 21));
}

/// Batismo do Senhor: domingo depois de 6 de janeiro (fim do Tempo do Natal).
DateTime batismoDoSenhor(int ano) {
  var d = DateTime(ano, 1, 7);
  while (d.weekday != DateTime.sunday) {
    d = d.add(const Duration(days: 1));
  }
  return d;
}

TempoLiturgico tempoLiturgico(DateTime agora) {
  final hoje = DateTime(agora.year, agora.month, agora.day);
  final ano = hoje.year;
  final pascoa = domingoDePascoa(ano);
  final cinzas = pascoa.subtract(const Duration(days: 46));
  final pentecostes = pascoa.add(const Duration(days: 49));
  final advento = inicioDoAdvento(ano);

  if (!hoje.isBefore(DateTime(ano, 12, 25))) return TempoLiturgico.natal;
  if (!hoje.isBefore(advento)) return TempoLiturgico.advento;
  if (!hoje.isAfter(batismoDoSenhor(ano))) return TempoLiturgico.natal;
  if (hoje == pentecostes) return TempoLiturgico.pentecostes;
  if (!hoje.isBefore(pascoa) && hoje.isBefore(pentecostes)) return TempoLiturgico.pascoa;
  if (!hoje.isBefore(cinzas) && hoje.isBefore(pascoa)) return TempoLiturgico.quaresma;
  return TempoLiturgico.comum;
}
