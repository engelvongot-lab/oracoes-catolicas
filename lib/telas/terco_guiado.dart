import 'package:material_ui/material_ui.dart';

import '../estado.dart';
import '../leitor.dart';
import '../modelos.dart';
import '../terco.dart';
import 'oracao.dart';

void abrirTercoGuiado(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TelaTercoGuiado()));
}

/// Terço guiado: mostra uma oração por vez, conta as Ave-Marias e pode ler
/// tudo em voz alta, passando sozinho para a próxima oração.
class TelaTercoGuiado extends StatefulWidget {
  const TelaTercoGuiado({super.key});

  @override
  State<TelaTercoGuiado> createState() => _TelaTercoGuiadoState();
}

class _TelaTercoGuiadoState extends State<TelaTercoGuiado> {
  ConjuntoMisterios _conjunto = misteriosDoDia(DateTime.now());
  bool _comLadainha = false;
  late List<PassoTerco> _passos = passosDoTerco(_conjunto);
  int _i = 0;
  bool _automatico = false;
  IdiomaFala _idiomaFala = IdiomaFala.portugues;
  late Leitor _leitor;

  static const _idLeitura = 'terco-guiado';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _leitor = EscopoApp.of(context).leitor;
  }

  @override
  void dispose() {
    _automatico = false;
    _leitor.parar();
    super.dispose();
  }

  void _recomecar({ConjuntoMisterios? conjunto, bool? comLadainha}) {
    _pararLeitura();
    setState(() {
      _conjunto = conjunto ?? _conjunto;
      _comLadainha = comLadainha ?? _comLadainha;
      _passos = passosDoTerco(_conjunto, comLadainha: _comLadainha);
      _i = 0;
    });
  }

  void _ir(int delta) {
    final novo = (_i + delta).clamp(0, _passos.length - 1);
    if (novo != _i) setState(() => _i = novo);
  }

  void _pararLeitura() {
    if (_automatico) setState(() => _automatico = false);
    _leitor.parar();
  }

  String _textoParaLer(PassoTerco p, Conteudo c, IdiomaFala idioma) {
    if (p.textoFixo != null) return p.textoFixo!;
    final o = c.porId(p.oracaoId!);
    if (o == null) return '';
    return idioma == IdiomaFala.latim && o.temLatim ? o.textoLa : o.textoPt;
  }

  Future<void> _lerAutomatico() async {
    final estado = EscopoApp.of(context);
    var idioma = switch (estado.modoIdioma) {
      ModoIdioma.portugues => IdiomaFala.portugues,
      ModoIdioma.latim => IdiomaFala.latim,
      ModoIdioma.ambos => null,
    };
    idioma ??= await escolherIdiomaFala(context);
    if (idioma == null || !mounted) return;
    setState(() {
      _idiomaFala = idioma!;
      _automatico = true;
    });
    while (_automatico && mounted) {
      final p = _passos[_i];
      // O anúncio do mistério é sempre em português.
      final idiomaPasso = p.textoFixo != null ? IdiomaFala.portugues : _idiomaFala;
      final completo = await _leitor.ler(_idLeitura, _textoParaLer(p, estado.conteudo, idiomaPasso), idiomaPasso);
      if (!completo || !_automatico || !mounted) break;
      if (_i >= _passos.length - 1) break;
      setState(() => _i++);
    }
    if (mounted) setState(() => _automatico = false);
  }

  @override
  Widget build(BuildContext context) {
    final estado = EscopoApp.of(context);
    final tema = Theme.of(context);
    final passo = _passos[_i];
    final oracao = passo.oracaoId == null ? null : estado.conteudo.porId(passo.oracaoId!);
    final modo = oracao != null && oracao.temLatim ? estado.modoIdioma : ModoIdioma.portugues;
    final estilo = tema.textTheme.bodyLarge!.copyWith(fontSize: 19 * estado.escalaTexto, height: 1.55);

    Widget corpoTexto;
    if (passo.textoFixo != null) {
      corpoTexto = Text(passo.textoFixo!,
          style: estilo.copyWith(fontSize: 22 * estado.escalaTexto, fontWeight: FontWeight.w600));
    } else if (oracao == null) {
      corpoTexto = const SizedBox.shrink();
    } else {
      corpoTexto = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(modo == ModoIdioma.latim ? oracao.tituloLa : oracao.tituloPt,
              style: tema.textTheme.titleMedium!.copyWith(color: tema.colorScheme.primary)),
          const SizedBox(height: 12),
          if (modo != ModoIdioma.latim) TextoOracao(oracao.textoPt, estilo: estilo),
          if (modo == ModoIdioma.ambos) const Divider(height: 32),
          if (modo != ModoIdioma.portugues)
            TextoOracao(oracao.textoLa, estilo: estilo.copyWith(fontStyle: FontStyle.italic)),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Santo Terço'),
        actions: [
          PopupMenuButton<Object>(
            tooltip: 'Escolher mistérios',
            icon: const Icon(Icons.tune),
            onSelected: (v) {
              if (v is ConjuntoMisterios) _recomecar(conjunto: v);
              if (v == 'ladainha') _recomecar(comLadainha: !_comLadainha);
            },
            itemBuilder: (_) => [
              for (final c in todosMisterios)
                CheckedPopupMenuItem<Object>(
                  value: c,
                  checked: c == _conjunto,
                  child: Text('${c.nome} (${c.dias})'),
                ),
              const PopupMenuDivider(),
              CheckedPopupMenuItem<Object>(
                value: 'ladainha',
                checked: _comLadainha,
                child: const Text('Incluir a Ladainha no final'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: (_i + 1) / _passos.length),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(passo.rotulo,
                      style: tema.textTheme.titleSmall!.copyWith(color: tema.colorScheme.primary)),
                ),
                Text('${_i + 1}/${_passos.length}', style: tema.textTheme.bodySmall),
              ],
            ),
          ),
          if (passo.dezena != null) _Contas(dezena: passo.dezena!, ave: passo.contaAve),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _automatico ? null : () => _ir(1),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: SizedBox(width: double.infinity, child: corpoTexto),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Anterior',
                    onPressed: _i == 0 || _automatico ? null : () => _ir(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _automatico ? _pararLeitura : _lerAutomatico,
                      icon: Icon(_automatico ? Icons.stop : Icons.volume_up),
                      label: Text(_automatico ? 'Parar' : 'Rezar ouvindo'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Próxima',
                    onPressed: _i == _passos.length - 1 || _automatico ? null : () => _ir(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// As 10 contas da dezena, com a atual destacada.
class _Contas extends StatelessWidget {
  const _Contas({required this.dezena, required this.ave});

  final int dezena;
  final int? ave;

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Row(
        children: [
          Text('Dezena $dezena  ', style: Theme.of(context).textTheme.bodySmall),
          for (var a = 1; a <= 10; a++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: a == ave ? 16 : 11,
                height: a == ave ? 16 : 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ave != null && a <= ave! ? cor.primary : cor.surfaceContainerHighest,
                  border: Border.all(color: cor.primary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
