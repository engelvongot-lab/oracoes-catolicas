import 'package:material_ui/material_ui.dart';

import '../estado.dart';
import 'lista.dart';

/// Busca por título ou trecho, em português ou Latim, ignorando acentos.
class BuscaOracoes extends SearchDelegate<void> {
  BuscaOracoes(this.estado) : super(searchFieldLabel: 'Buscar oração ou trecho');

  final EstadoApp estado;

  @override
  List<Widget> buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(tooltip: 'Limpar', icon: const Icon(Icons.clear), onPressed: () => query = ''),
      ];

  @override
  Widget buildLeading(BuildContext context) =>
      IconButton(tooltip: 'Voltar', icon: const BackButtonIcon(), onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => _resultado();

  @override
  Widget buildSuggestions(BuildContext context) => _resultado();

  Widget _resultado() {
    if (query.trim().isEmpty) {
      return const Center(child: Text('Digite uma palavra, como "Maria" ou "perdão".'));
    }
    return ListaOracoes(oracoes: estado.conteudo.buscar(query));
  }
}
