import 'package:material_ui/material_ui.dart';

import '../estado.dart';
import '../modelos.dart';
import 'oracao.dart';

/// Lista de orações; toque abre a oração.
class ListaOracoes extends StatelessWidget {
  const ListaOracoes({super.key, required this.oracoes, this.cabecalho, this.vazio});

  final List<Oracao> oracoes;
  final String? cabecalho;
  final String? vazio;

  @override
  Widget build(BuildContext context) {
    if (oracoes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(vazio ?? 'Nenhuma oração encontrada.', textAlign: TextAlign.center),
        ),
      );
    }
    final estado = EscopoApp.of(context);
    return ListView.separated(
      itemCount: oracoes.length + (cabecalho == null ? 0 : 1),
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        if (cabecalho != null && i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(cabecalho!, style: Theme.of(context).textTheme.bodyMedium),
          );
        }
        final o = oracoes[i - (cabecalho == null ? 0 : 1)];
        return ListTile(
          leading: Icon(o.ehGuia ? Icons.menu_book_outlined : Icons.auto_awesome_outlined),
          title: Text(o.tituloPt),
          subtitle: o.tituloLa.isEmpty || o.tituloLa == o.tituloPt
              ? null
              : Text(o.tituloLa, style: const TextStyle(fontStyle: FontStyle.italic)),
          trailing: estado.ehFavorita(o.id) ? const Icon(Icons.star, size: 20) : null,
          onTap: () => abrirOracao(context, o),
        );
      },
    );
  }
}
