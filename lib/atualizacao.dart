import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'sobre.dart';

/// Uma versão publicada no GitHub que é mais nova que a instalada.
class NovaVersao {
  const NovaVersao(this.versao, this.linkDownload);

  final String versao;
  final Uri linkDownload;
}

/// Consulta a última Release publicada no GitHub e diz se há versão nova
/// para esta plataforma.
///
/// Só vale para Android e Windows: a versão web (iPhone) já se atualiza sozinha.
class VerificadorAtualizacao {
  VerificadorAtualizacao({http.Client? cliente, this.versaoInstalada = versaoParaComparar})
      : _cliente = cliente ?? http.Client();

  /// Versão usada na comparação. Para testar o aviso, rode o app fingindo ser
  /// uma versão antiga: `flutter run --dart-define=VERSAO_TESTE=1.0.0`.
  static const versaoParaComparar =
      String.fromEnvironment('VERSAO_TESTE', defaultValue: SobreApp.versao);

  static const repositorio = 'engelvongot-lab/oracoes-catolicas';

  final http.Client _cliente;
  final String versaoInstalada;

  /// Arquivo da Release que esta plataforma baixa, ou null se a plataforma
  /// não recebe aviso de atualização.
  static String? arquivoDaPlataforma() {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'oracoes-catolicas.apk',
      TargetPlatform.windows => 'oracoes-catolicas-instalador.exe',
      _ => null,
    };
  }

  /// Devolve a versão nova, ou null se não houver, se a plataforma não
  /// recebe aviso ou se não houver internet.
  Future<NovaVersao?> verificar({String? arquivo}) async {
    arquivo ??= arquivoDaPlataforma();
    if (arquivo == null) return null;
    try {
      final resposta = await _cliente.get(
        Uri.https('api.github.com', '/repos/$repositorio/releases/latest'),
        headers: const {'Accept': 'application/vnd.github+json'},
      ).timeout(const Duration(seconds: 10));
      if (resposta.statusCode != 200) {
        debugPrint('Atualização: GitHub respondeu ${resposta.statusCode}');
        return null;
      }
      final dados = jsonDecode(resposta.body) as Map<String, dynamic>;
      final versao = (dados['tag_name'] as String? ?? '').replaceFirst(RegExp('^v'), '');
      if (!versaoMaisNova(versao, versaoInstalada)) return null;
      // A Release aparece antes de o arquivo terminar de ser gerado: só avisa
      // quando o arquivo desta plataforma já estiver lá.
      final assets = (dados['assets'] as List? ?? const []).cast<Map<String, dynamic>>();
      final asset = assets.where((a) => a['name'] == arquivo).firstOrNull;
      final link = asset?['browser_download_url'] as String?;
      debugPrint('Atualização: última versão $versao, instalada $versaoInstalada, arquivo ${link ?? 'ausente'}');
      if (link == null) return null;
      return NovaVersao(versao, Uri.parse(link));
    } catch (e) {
      debugPrint('Atualização: não foi possível consultar ($e)');
      return null; // sem internet ou resposta inesperada: não avisa
    }
  }
}

/// true se [a] (ex.: "1.2.0") for mais nova que [b] (ex.: "1.1.3").
bool versaoMaisNova(String a, String b) {
  List<int> partes(String v) =>
      v.split(RegExp(r'[+-]')).first.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final pa = partes(a), pb = partes(b);
  for (var i = 0; i < 3; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// Mostra o aviso de nova versão, com o botão para baixar.
Future<void> mostrarAvisoAtualizacao(BuildContext context, NovaVersao nova) {
  final android = defaultTargetPlatform == TargetPlatform.android;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.system_update),
      title: const Text('Nova versão disponível'),
      content: Text(
        'A versão ${nova.versao} do Orações Católicas já pode ser baixada. '
        'Você está com a versão ${VerificadorAtualizacao.versaoParaComparar}.\n\n'
        '${android ? 'Depois de baixar, abra o arquivo oracoes-catolicas.apk e toque em Atualizar.' : 'Depois de baixar, abra o instalador e siga os passos.'} '
        'Seus favoritos e lembretes continuam salvos.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Agora não'),
        ),
        FilledButton.icon(
          icon: const Icon(Icons.download),
          label: const Text('Baixar'),
          onPressed: () {
            Navigator.pop(context);
            launchUrl(nova.linkDownload, mode: LaunchMode.externalApplication);
          },
        ),
      ],
    ),
  );
}
