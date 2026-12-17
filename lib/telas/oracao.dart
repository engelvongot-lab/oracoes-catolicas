import 'package:material_ui/material_ui.dart';

import '../estado.dart';
import '../leitor.dart';
import '../modelos.dart';

void abrirOracao(BuildContext context, Oracao o) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TelaOracao(o)));
}

class TelaOracao extends StatefulWidget {
  const TelaOracao(this.oracao, {super.key});

  final Oracao oracao;

  @override
  State<TelaOracao> createState() => _TelaOracaoState();
}

class _TelaOracaoState extends State<TelaOracao> {
  late Leitor _leitor;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _leitor = EscopoApp.of(context).leitor;
  }

  @override
  void dispose() {
    // Ao sair da oração, para a leitura dela.
    if (_leitor.lendoId == widget.oracao.id) _leitor.parar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final estado = EscopoApp.of(context);
    final o = widget.oracao;
    final modo = o.temLatim ? estado.modoIdioma : ModoIdioma.portugues;
    final largo = MediaQuery.sizeOf(context).width >= 760;
    final tema = Theme.of(context);
    final estilo = tema.textTheme.bodyLarge!.copyWith(
      fontSize: 18 * estado.escalaTexto,
      height: 1.55,
    );

    Widget bloco(String rotulo, String texto, {bool latim = false}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (modo == ModoIdioma.ambos)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(rotulo,
                    style: tema.textTheme.labelLarge!.copyWith(color: tema.colorScheme.primary)),
              ),
            TextoOracao(texto, estilo: latim ? estilo.copyWith(fontStyle: FontStyle.italic) : estilo),
          ],
        );

    final pt = bloco('Português', o.textoPt);
    final la = bloco('Latim', o.textoLa, latim: true);
    final Widget textos = switch (modo) {
      ModoIdioma.portugues => pt,
      ModoIdioma.latim => la,
      ModoIdioma.ambos => largo
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: pt),
                const SizedBox(width: 24),
                Expanded(child: la),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [pt, const Divider(height: 40), la],
            ),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(o.tituloPt),
        actions: [
          IconButton(
            tooltip: 'Diminuir letra',
            icon: const Icon(Icons.text_decrease),
            onPressed: () => estado.definirEscalaTexto(estado.escalaTexto - 0.1),
          ),
          IconButton(
            tooltip: 'Aumentar letra',
            icon: const Icon(Icons.text_increase),
            onPressed: () => estado.definirEscalaTexto(estado.escalaTexto + 0.1),
          ),
          IconButton(
            tooltip: estado.ehFavorita(o.id) ? 'Remover das favoritas' : 'Adicionar às favoritas',
            icon: Icon(estado.ehFavorita(o.id) ? Icons.star : Icons.star_outline),
            onPressed: () => estado.alternarFavorita(o.id),
          ),
        ],
      ),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          children: [
            if (o.temLatim)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: SegmentedButton<ModoIdioma>(
                  segments: const [
                    ButtonSegment(value: ModoIdioma.portugues, label: Text('Português')),
                    ButtonSegment(value: ModoIdioma.latim, label: Text('Latim')),
                    ButtonSegment(value: ModoIdioma.ambos, label: Text('Ambos')),
                  ],
                  selected: {modo},
                  onSelectionChanged: (s) => estado.definirModoIdioma(s.first),
                ),
              ),
            if (modo == ModoIdioma.latim && o.tituloLa.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(o.tituloLa, style: tema.textTheme.titleLarge),
              ),
            textos,
            if (o.nota.isNotEmpty) ...[
              const SizedBox(height: 28),
              Text(o.nota, style: tema.textTheme.bodyMedium!.copyWith(color: tema.colorScheme.onSurfaceVariant)),
            ],
            if (o.fonte.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Fonte: ${o.fonte}',
                  style: tema.textTheme.bodySmall!.copyWith(color: tema.colorScheme.onSurfaceVariant)),
            ],
          ],
        ),
      ),
      floatingActionButton: _BotaoOuvir(oracao: o, modo: modo),
    );
  }
}

/// Botão de leitura em voz alta. Com "Ambos", pergunta qual idioma ler.
class _BotaoOuvir extends StatelessWidget {
  const _BotaoOuvir({required this.oracao, required this.modo});

  final Oracao oracao;
  final ModoIdioma modo;

  @override
  Widget build(BuildContext context) {
    final leitor = EscopoApp.of(context).leitor;
    return ListenableBuilder(
      listenable: leitor,
      builder: (context, _) {
        final lendo = leitor.lendoId == oracao.id;
        return FloatingActionButton.extended(
          icon: Icon(lendo ? Icons.stop : Icons.volume_up),
          label: Text(lendo ? 'Parar' : 'Ouvir'),
          onPressed: () async {
            if (lendo) {
              await leitor.parar();
              return;
            }
            final idioma = switch (modo) {
              ModoIdioma.portugues => IdiomaFala.portugues,
              ModoIdioma.latim => IdiomaFala.latim,
              ModoIdioma.ambos => await _escolherIdioma(context),
            };
            if (idioma == null) return;
            final texto = idioma == IdiomaFala.latim ? oracao.textoLa : oracao.textoPt;
            final tem = await leitor.temVoz(idioma);
            if (tem == false && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(idioma == IdiomaFala.latim
                    ? 'Não encontrei a voz italiana, usada para ler o Latim. Veja em Ajustes como instalá-la.'
                    : 'Não encontrei a voz em português. Veja em Ajustes como instalá-la.'),
              ));
            }
            await leitor.ler(oracao.id, texto, idioma);
          },
        );
      },
    );
  }

  Future<IdiomaFala?> _escolherIdioma(BuildContext context) => escolherIdiomaFala(context);
}

Future<IdiomaFala?> escolherIdiomaFala(BuildContext context) => showModalBottomSheet<IdiomaFala>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.record_voice_over_outlined),
                title: const Text('Ouvir em português'),
                onTap: () => Navigator.pop(context, IdiomaFala.portugues),
              ),
              ListTile(
                leading: const Icon(Icons.record_voice_over_outlined),
                title: const Text('Ouvir em Latim'),
                subtitle: const Text('Lido com voz italiana, na pronúncia eclesiástica'),
                onTap: () => Navigator.pop(context, IdiomaFala.latim),
              ),
            ],
          ),
        ),
      );

/// Mostra o texto destacando "V." e "R." e os títulos de seção dos guias.
class TextoOracao extends StatelessWidget {
  const TextoOracao(this.texto, {super.key, required this.estilo});

  final String texto;
  final TextStyle estilo;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme.primary;
    final linhas = texto.split('\n');
    final spans = <InlineSpan>[];
    for (var i = 0; i < linhas.length; i++) {
      final l = linhas[i];
      final anteriorVazia = i == 0 || linhas[i - 1].trim().isEmpty;
      final proximaTemTexto = i + 1 < linhas.length && linhas[i + 1].trim().isNotEmpty;
      final ehTitulo = anteriorVazia &&
          proximaTemTexto &&
          l.length < 60 &&
          !RegExp(r'[.,;:!?]$').hasMatch(l.trim()) &&
          !RegExp(r'^\d').hasMatch(l);
      final m = RegExp(r'^([VR]\.)(.*)$').firstMatch(l);
      if (m != null) {
        spans.add(TextSpan(text: m[1], style: TextStyle(color: cor, fontWeight: FontWeight.bold)));
        spans.add(TextSpan(text: m[2]));
      } else if (ehTitulo) {
        spans.add(TextSpan(text: l, style: TextStyle(fontWeight: FontWeight.bold, color: cor)));
      } else {
        spans.add(TextSpan(text: l));
      }
      if (i < linhas.length - 1) spans.add(const TextSpan(text: '\n'));
    }
    return Text.rich(TextSpan(style: estilo, children: spans));
  }
}
