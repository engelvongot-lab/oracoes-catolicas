import 'package:material_ui/material_ui.dart';

import '../estado.dart';
import '../leitor.dart';
import '../lembretes.dart';
import '../atualizacao.dart';
import '../sobre.dart';

class TelaAjustes extends StatelessWidget {
  const TelaAjustes({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = EscopoApp.of(context);
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _titulo(context, 'Idioma das orações'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<ModoIdioma>(
            segments: const [
              ButtonSegment(value: ModoIdioma.portugues, label: Text('Português')),
              ButtonSegment(value: ModoIdioma.latim, label: Text('Latim')),
              ButtonSegment(value: ModoIdioma.ambos, label: Text('Ambos')),
            ],
            selected: {estado.modoIdioma},
            onSelectionChanged: (s) => estado.definirModoIdioma(s.first),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text('Orações sem versão latina tradicional aparecem sempre em português.'),
        ),
        _titulo(context, 'Tamanho da letra'),
        Slider(
          value: estado.escalaTexto,
          min: 0.8,
          max: 2.0,
          divisions: 12,
          label: '${(estado.escalaTexto * 100).round()}%',
          onChanged: estado.definirEscalaTexto,
        ),
        _titulo(context, 'Aparência'),
        RadioGroup<ThemeMode>(
          groupValue: estado.tema,
          onChanged: (t) => estado.definirTema(t!),
          child: const Column(
            children: [
              RadioListTile(value: ThemeMode.system, title: Text('Igual ao sistema')),
              RadioListTile(value: ThemeMode.light, title: Text('Claro')),
              RadioListTile(value: ThemeMode.dark, title: Text('Escuro')),
            ],
          ),
        ),
        _titulo(context, 'Leitura em voz alta'),
        ListTile(
          title: const Text('Velocidade'),
          subtitle: Slider(
            value: estado.leitor.velocidade,
            min: 0.2,
            max: 0.8,
            divisions: 12,
            onChanged: estado.definirVelocidadeVoz,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.volume_up),
                label: const Text('Testar português'),
                onPressed: () => estado.leitor
                    .ler('teste', 'Glória ao Pai e ao Filho e ao Espírito Santo.', IdiomaFala.portugues),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.volume_up),
                label: const Text('Testar Latim'),
                onPressed: () => estado.leitor
                    .ler('teste', 'Gloria Patri, et Filio, et Spiritui Sancto.', IdiomaFala.latim),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'A leitura usa as vozes do próprio aparelho. O Latim é lido com a voz italiana, '
            'cuja pronúncia é a mais próxima do Latim eclesiástico.\n\n'
            'Se uma voz não funcionar:\n'
            '• Windows: Configurações > Hora e idioma > Fala > Adicionar vozes (Português do Brasil e Italiano).\n'
            '• Android: Configurações > Acessibilidade > Saída de conversão de texto em voz > instale os idiomas.\n'
            '• iPhone: Ajustes > Acessibilidade > Conteúdo Falado > Vozes.',
            style: tema.textTheme.bodySmall,
          ),
        ),
        _titulo(context, 'Lembretes de oração'),
        if (!ServicoLembretes.disponivel)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Os lembretes funcionam no app de Android e de Windows. '
                'Navegadores não permitem notificações agendadas.'),
          )
        else
          for (final l in estado.lembretes.lembretes)
            SwitchListTile(
              value: l.ativo,
              onChanged: (v) => estado.alterarLembrete(l, ativo: v),
              title: Text(l.titulo),
              subtitle: Text(l.horario),
              secondary: IconButton(
                tooltip: 'Mudar horário',
                icon: const Icon(Icons.schedule),
                onPressed: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(hour: l.hora, minute: l.minuto),
                  );
                  if (t != null) await estado.alterarLembrete(l, hora: t.hour, minuto: t.minute, ativo: true);
                },
              ),
            ),
        _titulo(context, 'Sobre'),
        const ListTile(
          title: Text(SobreApp.nome),
          subtitle: Text(
            'App gratuito e sem anúncios. As orações são textos tradicionais da Igreja; '
            'cada oração indica a sua fonte.',
          ),
        ),
        const ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('Versão'),
          subtitle: Text(SobreApp.versao),
        ),
        if (VerificadorAtualizacao.arquivoDaPlataforma() != null)
          ListTile(
            leading: const Icon(Icons.system_update),
            title: const Text('Procurar atualização'),
            onTap: () => _procurarAtualizacao(context),
          ),
        const ListTile(
          leading: Icon(Icons.event),
          title: Text('Data de criação'),
          subtitle: Text(SobreApp.dataCriacao),
        ),
        const ListTile(
          leading: Icon(Icons.update),
          title: Text('Última revisão'),
          subtitle: Text(SobreApp.dataUltimaRevisao),
        ),
        const ListTile(
          leading: Icon(Icons.person_outline),
          title: Text('Desenvolvedor'),
          subtitle: Text(SobreApp.desenvolvedor),
        ),
      ],
    );
  }

  Future<void> _procurarAtualizacao(BuildContext context) async {
    final mensagens = ScaffoldMessenger.of(context);
    mensagens.showSnackBar(const SnackBar(content: Text('Procurando atualização...')));
    final nova = await VerificadorAtualizacao().verificar();
    if (!context.mounted) return;
    mensagens.hideCurrentSnackBar();
    if (nova != null) {
      await mostrarAvisoAtualizacao(context, nova);
    } else {
      mensagens.showSnackBar(const SnackBar(
        content: Text('Nenhuma versão nova encontrada (ou sem conexão com a internet).'),
      ));
    }
  }

  Widget _titulo(BuildContext context, String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Text(t,
            style: Theme.of(context).textTheme.titleSmall!.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                )),
      );
}
