import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oracoes_catolicas/atualizacao.dart';
import 'package:oracoes_catolicas/estado.dart';
import 'package:oracoes_catolicas/leitor.dart';
import 'package:oracoes_catolicas/liturgia.dart';
import 'package:oracoes_catolicas/main.dart';
import 'package:oracoes_catolicas/modelos.dart';
import 'package:oracoes_catolicas/sobre.dart';
import 'package:oracoes_catolicas/terco.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('conteúdo', () {
    late Conteudo c;
    setUpAll(() async => c = await Conteudo.carregar());

    test('carrega orações e categorias', () {
      expect(c.oracoes.length, greaterThan(40));
      expect(c.categorias.length, 18);
      for (final cat in c.categorias) {
        expect(c.daCategoria(cat.id), isNotEmpty, reason: cat.id);
      }
    });

    test('busca ignora acentos e acha Latim', () {
      expect(c.buscar('oracao da manha').first.id, 'oracao-da-manha');
      expect(c.buscar('Pater noster').first.id, 'pai-nosso');
      expect(c.buscar('perdao'), isNotEmpty);
    });
  });

  group('aviso de atualização', () {
    test('compara versões', () {
      expect(versaoMaisNova('1.1.4', '1.1.3'), isTrue);
      expect(versaoMaisNova('1.2', '1.1.9'), isTrue);
      expect(versaoMaisNova('1.10.0', '1.9.0'), isTrue);
      expect(versaoMaisNova('1.1.3', '1.1.3'), isFalse);
      expect(versaoMaisNova('1.1.2', '1.1.3'), isFalse);
    });

    VerificadorAtualizacao verificador(String tag, List<String> arquivos, {int status = 200}) =>
        VerificadorAtualizacao(
          versaoInstalada: '1.1.3',
          cliente: MockClient((req) async {
            expect(req.url.path, '/repos/engelvongot-lab/oracoes-catolicas/releases/latest');
            return http.Response(
              jsonEncode({
                'tag_name': tag,
                'assets': [
                  for (final a in arquivos)
                    {'name': a, 'browser_download_url': 'https://github.com/x/releases/download/$tag/$a'},
                ],
              }),
              status,
            );
          }),
        );

    test('avisa quando há versão nova com o arquivo da plataforma', () async {
      final nova = await verificador('v1.2.0', ['oracoes-catolicas.apk'])
          .verificar(arquivo: 'oracoes-catolicas.apk');
      expect(nova?.versao, '1.2.0');
      expect(nova?.linkDownload.toString(), endsWith('/v1.2.0/oracoes-catolicas.apk'));
    });

    test('não avisa sem versão nova, sem o arquivo ou com erro', () async {
      const apk = 'oracoes-catolicas.apk';
      expect(await verificador('v1.1.3', [apk]).verificar(arquivo: apk), isNull);
      expect(await verificador('v1.2.0', ['outro.zip']).verificar(arquivo: apk), isNull);
      expect(await verificador('v1.2.0', [apk], status: 404).verificar(arquivo: apk), isNull);
      final semInternet = VerificadorAtualizacao(
        cliente: MockClient((_) => throw http.ClientException('sem rede')),
      );
      expect(await semInternet.verificar(arquivo: apk), isNull);
    });
  });

  test('versão do Sobre igual à do pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final versao = RegExp(r'^version:\s*([^+\s]+)', multiLine: true).firstMatch(pubspec)!.group(1);
    expect(SobreApp.versao, versao);
  });

  test('Latim adaptado para a voz italiana', () {
    expect(latimParaItaliano('gratia plena'), 'grazia plena');
    expect(latimParaItaliano('in caelis'), 'in celis');
    expect(latimParaItaliano('ostium'), 'ostium');
    expect(latimParaItaliano('mihi'), 'michi');
    expect(limparParaFala('V. Ecce ancilla Domini.\nAve Maria...'), 'Ecce ancilla Domini.\nAve Maria.');
  });

  test('tempo litúrgico', () {
    expect(domingoDePascoa(2026), DateTime(2026, 4, 5));
    expect(domingoDePascoa(2027), DateTime(2027, 3, 28));
    expect(inicioDoAdvento(2026), DateTime(2026, 11, 29));
    expect(tempoLiturgico(DateTime(2026, 12, 17)), TempoLiturgico.advento);
    expect(tempoLiturgico(DateTime(2026, 12, 31)), TempoLiturgico.natal);
    expect(tempoLiturgico(DateTime(2027, 3, 1)), TempoLiturgico.quaresma);
    expect(tempoLiturgico(DateTime(2027, 4, 10)), TempoLiturgico.pascoa);
    expect(tempoLiturgico(DateTime(2027, 5, 16)), TempoLiturgico.pentecostes);
    expect(tempoLiturgico(DateTime(2027, 7, 1)), TempoLiturgico.comum);
  });

  test('passos do Terço', () {
    final p = passosDoTerco(misteriosGozosos);
    expect(p.length, 7 + 5 * 14 + 2);
    expect(p.where((x) => x.oracaoId == 'ave-maria').length, 53);
    expect(passosDoTerco(misteriosGozosos, comLadainha: true).length, p.length + 1);
    expect(misteriosDoDia(DateTime(2026, 12, 17)), misteriosLuminosos); // quinta-feira
  });

  test('todas as orações do Terço existem no conteúdo', () async {
    final c = await Conteudo.carregar();
    for (final x in passosDoTerco(misteriosGozosos, comLadainha: true)) {
      if (x.oracaoId != null) expect(c.porId(x.oracaoId!), isNotNull, reason: x.oracaoId);
    }
  });

  testWidgets('Terço guiado avança', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final estado = await tester.runAsync(EstadoApp.iniciar);
    await tester.pumpWidget(AppOracoes(estado: estado!));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rezar o Terço'));
    await tester.pumpAndSettle();
    expect(find.text('1/79'), findsOneWidget);
    await tester.tap(find.byTooltip('Próxima'));
    await tester.pumpAndSettle();
    expect(find.text('2/79'), findsOneWidget);
    expect(find.textContaining('Creio em Deus Pai'), findsOneWidget);
  });

  testWidgets('abre categoria e oração', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final estado = await tester.runAsync(EstadoApp.iniciar);
    await tester.pumpWidget(AppOracoes(estado: estado!));
    await tester.pumpAndSettle();

    expect(find.text('Orações Católicas'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Antes das refeições'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Antes das refeições'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bênção da mesa'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Abençoai-nos, Senhor'), findsOneWidget);
    await tester.tap(find.text('Latim'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Benedic, Domine, nos'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.star_outline));
    await tester.pumpAndSettle();
    expect(estado.ehFavorita('benedic-domine'), isTrue);
  });

  testWidgets('mostra o aviso de nova versão sobre a tela inicial', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final estado = await tester.runAsync(EstadoApp.iniciar);
    await tester.pumpWidget(AppOracoes(estado: estado!));
    await tester.pumpAndSettle();

    mostrarAvisoAtualizacao(
      chaveNavegador.currentContext!,
      NovaVersao('9.9.9', Uri.parse('https://example.com/a.apk')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nova versão disponível'), findsOneWidget);
    expect(find.textContaining('9.9.9'), findsOneWidget);
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();
    expect(find.text('Nova versão disponível'), findsNothing);
  });
}
