import 'package:material_ui/material_ui.dart';

import '../estado.dart';
import '../modelos.dart';
import 'lista.dart';
import 'terco_guiado.dart';

void abrirCategoria(BuildContext context, Categoria c) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TelaCategoria(c)));
}

class TelaCategoria extends StatelessWidget {
  const TelaCategoria(this.categoria, {super.key});

  final Categoria categoria;

  @override
  Widget build(BuildContext context) {
    final oracoes = EscopoApp.of(context).conteudo.daCategoria(categoria.id);
    return Scaffold(
      appBar: AppBar(title: Text(categoria.nome)),
      body: ListaOracoes(oracoes: oracoes, cabecalho: categoria.descricao),
      floatingActionButton: categoria.id == 'terco-devocoes'
          ? FloatingActionButton.extended(
              onPressed: () => abrirTercoGuiado(context),
              icon: const Icon(Icons.radio_button_checked),
              label: const Text('Terço guiado'),
            )
          : null,
    );
  }
}
