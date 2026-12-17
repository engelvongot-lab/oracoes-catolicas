import 'package:material_ui/material_ui.dart';

import '../estado.dart';
import '../liturgia.dart';
import '../modelos.dart';
import 'ajustes.dart';
import 'busca.dart';
import 'categoria.dart';
import 'lista.dart';
import 'terco_guiado.dart';
import '../terco.dart';

/// Tela principal com a barra de navegação inferior (ou lateral, em telas largas).
class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  int _aba = 0;

  static const _destinos = [
    (Icons.home_outlined, Icons.home, 'Início'),
    (Icons.star_outline, Icons.star, 'Favoritas'),
    (Icons.sort_by_alpha, Icons.sort_by_alpha, 'Todas'),
    (Icons.settings_outlined, Icons.settings, 'Ajustes'),
  ];

  @override
  Widget build(BuildContext context) {
    final estado = EscopoApp.of(context);
    final corpo = switch (_aba) {
      0 => const _Inicio(),
      1 => ListaOracoes(
          oracoes: estado.favoritas,
          vazio: 'Toque na estrela de uma oração para guardá-la aqui.',
        ),
      2 => ListaOracoes(oracoes: estado.conteudo.emOrdemAlfabetica()),
      _ => const TelaAjustes(),
    };
    final titulo = _aba == 0 ? 'Orações Católicas' : _destinos[_aba].$3;
    final largo = MediaQuery.sizeOf(context).width >= 800;

    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(titulo),
        actions: [
          IconButton(
            tooltip: 'Buscar',
            icon: const Icon(Icons.search),
            onPressed: () => showSearch(context: context, delegate: BuscaOracoes(estado)),
          ),
        ],
      ),
      body: corpo,
      bottomNavigationBar: largo
          ? null
          : NavigationBar(
              selectedIndex: _aba,
              onDestinationSelected: (i) => setState(() => _aba = i),
              destinations: [
                for (final d in _destinos)
                  NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
              ],
            ),
    );
    if (!largo) return scaffold;
    return Row(
      children: [
        NavigationRail(
          selectedIndex: _aba,
          onDestinationSelected: (i) => setState(() => _aba = i),
          labelType: NavigationRailLabelType.all,
          destinations: [
            for (final d in _destinos)
              NavigationRailDestination(
                  icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
          ],
        ),
        Expanded(child: scaffold),
      ],
    );
  }
}

class _Inicio extends StatelessWidget {
  const _Inicio();

  @override
  Widget build(BuildContext context) {
    final estado = EscopoApp.of(context);
    final conteudo = estado.conteudo;
    final agora = DateTime.now();
    final sugeridas = conteudo.categorias.where((c) => c.sugeridaNaHora(agora.hour)).toList();
    final tempo = tempoLiturgico(agora);
    final doTempo = conteudo.doTempo(tempo == TempoLiturgico.pentecostes ? 'pentecostes' : tempo.id);
    final esquema = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final c in sugeridas)
          Card(
            color: esquema.primaryContainer,
            child: ListTile(
              leading: Icon(iconeDe(c), color: esquema.onPrimaryContainer),
              title: Text('Agora: ${c.nome}',
                  style: TextStyle(color: esquema.onPrimaryContainer, fontWeight: FontWeight.bold)),
              subtitle: Text(c.descricao, style: TextStyle(color: esquema.onPrimaryContainer)),
              trailing: Icon(Icons.chevron_right, color: esquema.onPrimaryContainer),
              onTap: () => abrirCategoria(context, c),
            ),
          ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.radio_button_checked),
            title: const Text('Rezar o Terço'),
            subtitle: Text('Hoje: ${misteriosDoDia(agora).nome}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => abrirTercoGuiado(context),
          ),
        ),
        if (doTempo.isNotEmpty)
          Card(
            child: ListTile(
              leading: const Icon(Icons.event_outlined),
              title: Text(tempo.nome),
              subtitle: Text(doTempo.map((o) => o.tituloPt).join(' · ')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: Text(tempo.nome)),
                  body: ListaOracoes(oracoes: doTempo),
                ),
              )),
            ),
          ),
        const SizedBox(height: 8),
        LayoutBuilder(builder: (context, restricoes) {
          final colunas = (restricoes.maxWidth / 220).floor().clamp(2, 5);
          return GridView.count(
            crossAxisCount: colunas,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.35,
            children: [for (final c in conteudo.categorias) _CartaoCategoria(c)],
          );
        }),
      ],
    );
  }
}

class _CartaoCategoria extends StatelessWidget {
  const _CartaoCategoria(this.categoria);

  final Categoria categoria;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => abrirCategoria(context, categoria),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(iconeDe(categoria), color: esquema.primary, size: 28),
              Text(
                categoria.nome,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
