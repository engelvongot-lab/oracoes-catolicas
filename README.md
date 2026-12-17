# Orações Católicas

App gratuito, sem anúncios e que funciona sem internet, com orações católicas
em português e Latim, organizadas por ocasião (ao acordar, refeições, antes de
dormir, confissão, Missa etc.). Feito em Flutter para Android, Windows e web
(a versão web é a usada no iPhone).

## Baixar

**Página de downloads (Android, Windows e iPhone):**
https://engelvongot-lab.github.io/oracoes-catolicas/instalar.html

- **Android e Windows:** https://github.com/engelvongot-lab/oracoes-catolicas/releases/latest
- **iPhone (e qualquer navegador):** https://engelvongot-lab.github.io/oracoes-catolicas/
  — no Safari, toque em Compartilhar e em **Adicionar à Tela de Início**.

## Rodar no computador

```
flutter pub get
flutter run -d windows      # app do Windows
flutter run -d chrome       # versão web
flutter run                 # celular Android conectado por cabo
flutter test                # testes
```

## Gerar os instaladores manualmente

```
flutter build apk --release        # build/app/outputs/flutter-apk/app-release.apk
flutter build windows --release    # pasta build/windows/x64/runner/Release
flutter build web --release --base-href /NOME-DO-REPOSITORIO/
```

## Distribuir pelo GitHub

O arquivo `.github/workflows/publicar.yml` faz tudo sozinho:

- A cada envio para a branch `main`, a versão web é publicada no GitHub Pages.
- Quando uma versão é marcada, é criada uma Release com o `.apk` (Android), o
  instalador `.exe` (Inno Setup, `windows/installer.iss`) e o `.zip` portátil (Windows):

```
git tag v1.0.0
git push origin v1.0.0
```
 Antes da primeira vez, em **Settings > Pages** do
repositório, escolha **Source: GitHub Actions**. O GitHub Pages em repositório
privado só funciona em planos pagos; em repositório público é gratuito.

No iPhone: abrir o endereço do GitHub Pages no Safari, tocar em Compartilhar e
em **Adicionar à Tela de Início**.

## Chave de assinatura do Android

O APK é assinado com uma chave fixa, para que cada versão nova possa ser
instalada por cima da anterior. A chave fica só no computador do responsável
(guarde uma cópia de segurança dela e da senha: sem elas não é possível
publicar atualizações) e chega ao GitHub Actions por dois segredos do
repositório: `KEYSTORE_BASE64` (o arquivo .jks em base64) e
`KEYSTORE_PASSWORD`. O apelido (alias) da chave é `oracoes`.

## Onde ficam as orações

- `assets/data/oracoes.json`: cada oração tem `id`, `titulo` e `texto` (com
  `pt` e `la`; `la` vazio quando não há versão latina), `categorias`,
  `tempos` (advento, natal, quaresma, pascoa, pentecostes, comum), `nota`,
  `fonte` e `tipo` (`oracao` ou `guia`).
- `assets/data/categorias.json`: nome, descrição, ícone e horário em que a
  categoria aparece como sugestão na tela inicial.

Para incluir uma oração, basta acrescentar um item no JSON. Use apenas textos
tradicionais (domínio público) ou com autorização, e registre a origem em
`fonte`.

## Terço guiado e lembretes

- **Terço guiado** (`lib/terco.dart`, `lib/telas/terco_guiado.dart`): mostra uma
  oração por vez, conta as Ave-Marias, escolhe os mistérios do dia e pode ler
  tudo em voz alta passando sozinho de uma oração para a outra.
- **Lembretes** (`lib/lembretes.dart`): notificações diárias nos horários
  escolhidos em Ajustes. Funcionam no Android e no Windows; navegadores não
  permitem notificações agendadas. No Windows, os lembretes são agendados para
  os próximos 14 dias e renovados sempre que o app é aberto.

## Ícone

As imagens ficam em `assets/icone/`. Depois de alterá-las, rode
`dart run flutter_launcher_icons`.

## Leitura em voz alta

Usa as vozes do próprio sistema (pacote `flutter_tts`). O Latim é lido com a
voz italiana, depois de uma adaptação da grafia para a pronúncia eclesiástica
(`lib/leitor.dart`). Se a voz não funcionar no Windows, instale as vozes em
Configurações > Hora e idioma > Fala.

## Organização do código

- `lib/main.dart`: início do app e tema
- `lib/modelos.dart`: leitura do JSON e busca
- `lib/estado.dart`: favoritos e preferências
- `lib/leitor.dart`: leitura em voz alta
- `lib/liturgia.dart`: cálculo do tempo litúrgico
- `lib/telas/`: telas do app
