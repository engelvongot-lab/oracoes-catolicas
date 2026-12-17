/// Dados do Santo Rosário usados pelo Terço guiado.
class ConjuntoMisterios {
  const ConjuntoMisterios(this.nome, this.dias, this.misterios);

  final String nome;
  final String dias;
  final List<String> misterios;
}

const misteriosGozosos = ConjuntoMisterios('Mistérios Gozosos', 'segunda-feira e sábado', [
  'A Anunciação do Anjo a Maria',
  'A visita de Maria a Isabel',
  'O nascimento de Jesus em Belém',
  'A apresentação de Jesus no Templo',
  'Jesus perdido e encontrado no Templo',
]);

const misteriosLuminosos = ConjuntoMisterios('Mistérios Luminosos', 'quinta-feira', [
  'O Batismo de Jesus no Jordão',
  'As bodas de Caná',
  'O anúncio do Reino de Deus e o convite à conversão',
  'A Transfiguração',
  'A instituição da Eucaristia',
]);

const misteriosDolorosos = ConjuntoMisterios('Mistérios Dolorosos', 'terça-feira e sexta-feira', [
  'A agonia de Jesus no Horto',
  'A flagelação',
  'A coroação de espinhos',
  'Jesus carrega a cruz',
  'A crucificação e morte de Jesus',
]);

const misteriosGloriosos = ConjuntoMisterios('Mistérios Gloriosos', 'quarta-feira e domingo', [
  'A Ressurreição de Jesus',
  'A Ascensão de Jesus ao céu',
  'A vinda do Espírito Santo',
  'A Assunção de Maria',
  'A coroação de Maria, Rainha do céu e da terra',
]);

const todosMisterios = [misteriosGozosos, misteriosLuminosos, misteriosDolorosos, misteriosGloriosos];

/// Mistérios do dia (weekday: 1 = segunda ... 7 = domingo).
ConjuntoMisterios misteriosDoDia(DateTime dia) => switch (dia.weekday) {
      DateTime.monday || DateTime.saturday => misteriosGozosos,
      DateTime.tuesday || DateTime.friday => misteriosDolorosos,
      DateTime.thursday => misteriosLuminosos,
      _ => misteriosGloriosos,
    };

/// Um passo do Terço guiado.
class PassoTerco {
  const PassoTerco({
    required this.rotulo,
    this.oracaoId,
    this.textoFixo,
    this.dezena,
    this.contaAve,
  });

  /// O que aparece no topo (ex.: "1º Mistério: A Anunciação").
  final String rotulo;

  /// Oração do conteúdo a mostrar (ex.: "ave-maria").
  final String? oracaoId;

  /// Texto próprio do passo, quando não é uma oração do conteúdo.
  final String? textoFixo;

  /// Dezena (1 a 5) a que o passo pertence.
  final int? dezena;

  /// Número da Ave-Maria na dezena (1 a 10).
  final int? contaAve;
}

List<PassoTerco> passosDoTerco(ConjuntoMisterios c, {bool comLadainha = false}) {
  final p = <PassoTerco>[
    const PassoTerco(rotulo: 'Início', oracaoId: 'sinal-da-cruz'),
    const PassoTerco(rotulo: 'Início', oracaoId: 'credo-apostolos'),
    const PassoTerco(rotulo: 'Início', oracaoId: 'pai-nosso'),
    const PassoTerco(rotulo: 'Ave-Maria pela fé', oracaoId: 'ave-maria'),
    const PassoTerco(rotulo: 'Ave-Maria pela esperança', oracaoId: 'ave-maria'),
    const PassoTerco(rotulo: 'Ave-Maria pela caridade', oracaoId: 'ave-maria'),
    const PassoTerco(rotulo: 'Início', oracaoId: 'gloria'),
  ];
  for (var d = 0; d < 5; d++) {
    final titulo = '${d + 1}º Mistério: ${c.misterios[d]}';
    p.add(PassoTerco(
      rotulo: c.nome,
      textoFixo: 'No ${d + 1}º mistério, contemplamos:\n${c.misterios[d]}.',
      dezena: d + 1,
    ));
    p.add(PassoTerco(rotulo: titulo, oracaoId: 'pai-nosso', dezena: d + 1));
    for (var a = 1; a <= 10; a++) {
      p.add(PassoTerco(rotulo: titulo, oracaoId: 'ave-maria', dezena: d + 1, contaAve: a));
    }
    p.add(PassoTerco(rotulo: titulo, oracaoId: 'gloria', dezena: d + 1));
    p.add(PassoTerco(rotulo: titulo, oracaoId: 'oracao-fatima', dezena: d + 1));
  }
  p.add(const PassoTerco(rotulo: 'Final', oracaoId: 'salve-rainha'));
  if (comLadainha) {
    p.add(const PassoTerco(rotulo: 'Final', oracaoId: 'ladainha-nossa-senhora'));
  }
  p.add(const PassoTerco(rotulo: 'Final', oracaoId: 'sinal-da-cruz'));
  return p;
}
