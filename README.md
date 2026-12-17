# BuscaPET

Protótipo acadêmico em **Flutter e Dart** para ajudar pessoas a divulgar e localizar pets desaparecidos ou encontrados. A demonstração permite navegar pelo mural, filtrar anúncios, abrir o mapa e experimentar o formulário de publicação.

**Projeto em dupla:** Farid Hassan Zareh e Wallace Paiva Sobral · Disciplina de Programação Mobile.

## Minha contribuição

**Farid Hassan Zareh:** participei do desenvolvimento do código em Flutter e Dart e fiz ajustes e melhorias no app. O BuscaPET foi desenvolvido em dupla com Wallace Paiva Sobral.

## Telas da demonstração

| Login | Buscas | Anunciar pet | Mapa |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/login.png" alt="Tela inicial de login do BuscaPET em modo local, com os campos vazios" width="180"> | <img src="docs/screenshots/buscas.png" alt="Mural de buscas com filtros e um anúncio de demonstração" width="180"> | <img src="docs/screenshots/anunciar.png" alt="Formulário Anunciar pet, com opções para animais perdidos e encontrados" width="180"> | <img src="docs/screenshots/mapa.png" alt="Mapa de João Pessoa com marcadores de anúncios fictícios" width="180"> |

Capturas da interface Flutter em modo local, com dados demonstrativos. Mapa: © [colaboradores do OpenStreetMap](https://www.openstreetmap.org/copyright).

## Experimente a demonstração local

1. Instale o Flutter. O projeto documenta o uso do Flutter **3.47.9** com Dart **3.13.7**.
2. Na raiz deste repositório (onde fica `pubspec.yaml`), rode:

   ```bash
   flutter pub get
   flutter run -d web-server --web-hostname localhost --web-port 8080
   ```

3. Abra [localhost:8080](http://localhost:8080/), clique em **Explorar demonstração** e use **Buscas**, **Anunciar** ou **Ver no mapa**.

O modo local usa dados de demonstração e guarda alterações no próprio navegador ou aparelho. Ele **não publica anúncios na internet**; apenas o carregamento do mapa requer conexão. A edição online com Firebase é experimental e não é necessária para a demonstração.

- **Android:** inicie um emulador ou conecte um aparelho, confira o ID em `flutter devices` e execute `flutter run -d <id-do-dispositivo>`.
- **Testes do app:** execute os testes de interface, sincronização, sessão e publicação sem rodar o gerador de ícones:

  ```bash
  flutter test test/final_review_test.dart test/local_sync_test.dart test/login_session_test.dart test/publishing_workflow_test.dart
  ```

## Tema e objetivo

O buscaPET é um aplicativo de **rede social e comunicação** voltado à busca de animais desaparecidos e à identificação de tutores de animais encontrados. A ideia é reunir fotos, descrições, locais e avistamentos em um mesmo espaço para facilitar a busca e o contato entre as pessoas.

O público-alvo são tutores de animais e moradores que encontram um pet ou podem ajudar compartilhando informações.

## Cinco funcionalidades

1. **Anunciar um animal desaparecido ou encontrado.** O formulário reúne foto, características, cidade, último local visto e telefone ou WhatsApp. O ponto no mapa, a data e o horário podem ser adicionados quando conhecidos.
2. **Buscar e acompanhar anúncios.** A área Buscas permite pesquisar, filtrar por **Desaparecido** ou **Encontrado**, favoritar e consultar o mapa. Nos detalhes, é possível registrar avistamentos, acompanhar a linha do tempo e compartilhar o anúncio. O tutor pode marcar seu anúncio de desaparecimento como encontrado.
3. **Denunciar um anúncio.** A denúncia fica registrada localmente e pode indicar conteúdo inadequado ou informações que precisam ser revistas.
4. **Interagir na Comunidade.** Os usuários podem publicar textos e fotos, seguir perfis, curtir e comentar. O feed tem categorias de cuidados, adoção responsável, campanhas e novidades.
5. **Gerenciar o perfil e mostrar os pets.** O usuário pode editar seu perfil e adicionar fotos, nomes ou legendas em **Meus animais**. A galeria do perfil serve para compartilhar momentos sem criar um anúncio de busca.

## Telas

| Tela | O que o usuário encontra |
| --- | --- |
| Login e cadastro | Entrada em uma conta local, cadastro e acesso à demonstração. |
| Buscas | Tela inicial com pesquisa, filtros, favoritos e acesso ao mapa. |
| Anunciar | Formulário para publicar um animal desaparecido ou encontrado. |
| Detalhes do anúncio | Foto, localização, contato, avistamentos, linha do tempo e opção de denúncia. |
| Comunidade | Feed por categoria, formulário de publicação e interações entre usuários. |
| Perfil | Informações do tutor, publicações, seguidores e galeria **Meus animais**. |

## Layout e experiência de uso

A interface usa a patinha branca em fundo laranja como marca. Fundos claros,
cartões e ícones ajudam a separar as ações. Os estados **Desaparecido** e
**Encontrado** usam o vermelho definido para a apresentação. O layout se adapta
ao celular e ao navegador, com imagens enquadradas sem deformação ou overflow.

Os blocos de informações textuais usam fundo branco com sombra leve para manter
a leitura sobre o fundo creme. Comentários aparecem em um painel branco, com
linhas divisórias e opção de o autor excluir o próprio comentário.

## Tecnologias e dados

- **Flutter e Dart** para Android e Web.
- **SharedPreferences** para contas, sessão, anúncios e publicações no armazenamento local.
- **flutter_map e OpenStreetMap** para o mapa, com geolocalização quando autorizada.
- **image_picker** para selecionar fotos do dispositivo.

Os dados ficam no dispositivo ou no perfil do navegador em que foram salvos. Na Web, use sempre o mesmo endereço e perfil do navegador para acessar a mesma conta e os mesmos dados. O carregamento do mapa depende de acesso à internet.

## Últimas alterações

- **Comunidade:** escolha de categoria ao publicar. Textos comuns aparecem em **Novidades** por padrão, inclusive publicações antigas sem categoria explícita.
- **Recuperação ao salvar:** se um anúncio ou uma publicação falhar ao gravar, o formulário mantém o rascunho e libera uma nova tentativa. Os testes verificam que a segunda tentativa salva um único registro.
- **Persistência:** sair encerra a sessão. Perfil, fotos, anúncios e publicações continuam no armazenamento local.
- **Sincronização local:** a Web e o emulador podem trocar perfil, fotos, anúncios, publicações e favoritos da mesma conta após o pareamento com o serviço no computador.
- **Perfis demonstrativos:** as publicações são distribuídas entre os usuários, o nome **Ana Clara** foi corrigido e as fotos de Camila Nogueira e Patas de Jampa foram restauradas.
- **Dados da Ana Clara:** uma migração restaura os pets demonstrativos da conta sem duplicá-los e preserva as alterações feitas depois da restauração.
- **Anúncio do Pingo:** o anúncio informa espécie **Jabuti**, raça **Jabuti-piranga**, características do casco e localização aproximada na Rua da Areia, Centro de João Pessoa.
- **Validação:** 35 testes automatizados aprovados na última execução. O app atualizado foi compilado e aberto no emulador Android com versão `1.0.1+2`. A apresentação usa o modo local, sem publicação de dados.

## Perfil demonstrativo atualizado

Na conta fictícia de **Ana Clara**, em **Meus animais**, estão disponíveis três
fotos com os seguintes nomes e características:

| Pet | Características |
| --- | --- |
| **Pingo** | Jabuti de casco escuro, com manchas claras e marcas alaranjadas na cabeça e nas patas. |
| **Nuvem** | Cão pequeno, de pelo branco curto e orelhas grandes e eretas. |
| **Damasco** | Gato branco e laranja, de olhos dourados e coleira rosa com guizo. |

Na área **Buscas**, **Pingo** foi anunciado como **Desaparecido**, com foto,
detalhes da espécie e último local visto na **Rua da Areia, Centro de João
Pessoa/PB**. O ponto exibido no mapa é aproximado para fins de demonstração.

O perfil pessoal fica no armazenamento local e pode ser sincronizado. Em instalações novas, a conta fictícia de demonstração também inclui as três fotos e um exemplo do anúncio de Pingo. O anúncio demonstrativo tem identificação própria e dispensa dados pessoais de contato.

## Escopo acadêmico

A adoção responsável aparece como tema de conteúdo na Comunidade. Perfis profissionais e campanhas integram a demonstração. Um fluxo formal de adoção, a contratação de clínicas por convênio e o envio oficial de denúncias de maus-tratos são propostas do esboço inicial para evoluções futuras.

## Como executar

Abra no VS Code ou no Android Studio a pasta que contém `pubspec.yaml`. Use um SDK Flutter com Dart compatível com o requisito `^3.13.7` do projeto. A versão verificada neste ambiente é Flutter 3.47.9 com Dart 3.13.7.

```bash
flutter pub get
```

Para conferir a qualidade da cópia local antes de apresentar:

```bash
flutter test --no-pub
flutter build apk --debug --no-pub
```

## Executar a demonstração local

Para a apresentação, o fluxo recomendado é o modo local no emulador. Ele não
depende do Firebase e mantém os dados somente no dispositivo usado na
demonstração:

```bash
flutter pub get
flutter run -d emulator-5554
```

Na tela inicial, use **Explorar demonstração** ou a conta fictícia
`demo@buscapet.com` com senha `123456`. O aviso **Modo local** aparece na tela
de entrada e no mural para deixar claro que os dados não são publicados.

## Gerar uma versão de release (opcional)

A versão oficial fica somente em `pubspec.yaml`. O número após `+` é o
`versionCode` do Android e deve aumentar a cada atualização distribuída.
Para evitar APK com metadado antigo e bundle Web servido pelo service worker,
execute:

```powershell
.\tool\build_release.ps1
```

O script limpa os artefatos anteriores, usa a versão do `pubspec.yaml` no APK
e gera o conteúdo Web sem service worker persistente. Publique todo o conteúdo
de `build/web` a cada release.

Para Android, inicie um emulador ou conecte um aparelho e execute `flutter run`. Para Web, use a configuração **buscaPET Web (localhost:8080)** no VS Code ou execute:

```bash
flutter run -d web-server --web-hostname localhost --web-port 8080
```

Abra o [buscaPET local](http://localhost:8080/) no seu navegador.

### Sincronizar a Web e o emulador

1. Execute `INICIAR_SINCRONIZACAO.ps1` no Windows e mantenha o serviço aberto.
2. Com o emulador conectado, execute `adb reverse tcp:8091 tcp:8091`.
3. Use o mesmo e-mail local na Web e no Android. No perfil da Web, abra **Sincronização local** e use o código em `%LOCALAPPDATA%\BuscaPET\Sincronizacao\codigo.txt`. Repita no Android.

A conexão envia as informações do perfil, os anúncios, as publicações, as fotos e os favoritos da conta. As senhas e a sessão ficam no armazenamento de cada plataforma. O serviço usa apenas a conexão local do computador. Quando ele estiver desligado, o app continua usando os seus dados locais e tenta sincronizar quando a conexão voltar.

**Conta fictícia de demonstração:** `demo@buscapet.com` · senha `123456`. Também é possível cadastrar uma conta local pela tela inicial.

O projeto não publica dados automaticamente. O APK de apresentação e o
conteúdo Web devem ser gerados localmente; só envie uma versão ao GitHub ou a
outro serviço quando isso fizer parte da entrega.

## Equipe e entrega

- Wallace Paiva Sobral
- Farid Hassan

**Formato do relatório da disciplina:** Google Docs.

### Edição online

A edição online experimental permanece no código com Firebase Authentication e
Cloud Firestore, mas não é necessária para a apresentação. O modo padrão e
recomendado para a demonstração continua sendo o local.