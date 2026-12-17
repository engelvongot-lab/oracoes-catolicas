import 'package:material_ui/material_ui.dart';

import '../estado.dart';
import '../modelos.dart';
import 'lista.dart';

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
    );
  }
}
