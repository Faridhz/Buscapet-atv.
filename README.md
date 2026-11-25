# buscaPET

Projeto da disciplina de **Programação Mobile**, desenvolvido em **Flutter e Dart** para Android e Web.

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

A interface usa a patinha branca em fundo laranja como marca. Fundos claros, cartões e ícones ajudam a separar as ações. O vermelho sinaliza **Desaparecido** e o verde indica **Encontrado**. O layout se adapta ao celular e ao navegador.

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
- **Validação:** 25 testes automatizados aprovados, análise do Flutter sem apontamentos e compilações Web e Android concluídas. O APK atualizado foi aberto no emulador.

## Perfil atualizado

No perfil de Farid, em **Meus animais**, foram salvas três fotos com os seguintes nomes e características:

| Pet | Características |
| --- | --- |
| **Pingo** | Jabuti de casco escuro, com manchas claras e marcas alaranjadas na cabeça e nas patas. |
| **Nuvem** | Cão pequeno, de pelo branco curto e orelhas grandes e eretas. |
| **Damasco** | Gato branco e laranja, de olhos dourados e coleira rosa com guizo. |

Na área **Buscas**, **Pingo** foi anunciado como **Desaparecido**, com foto e último local visto na **Rua da Areia, em João Pessoa/PB**.

O perfil pessoal fica no armazenamento local e pode ser sincronizado. Em instalações novas, a conta fictícia de demonstração também inclui as três fotos e um exemplo do anúncio de Pingo. O anúncio demonstrativo tem identificação própria e dispensa dados pessoais de contato.

## Escopo acadêmico

A adoção responsável aparece como tema de conteúdo na Comunidade. Perfis profissionais e campanhas integram a demonstração. Um fluxo formal de adoção, a contratação de clínicas por convênio e o envio oficial de denúncias de maus-tratos são propostas do esboço inicial para evoluções futuras.

## Como executar

Abra no VS Code ou no Android Studio a pasta que contém `pubspec.yaml`. Use um SDK Flutter com Dart compatível com o requisito `^3.13.7` do projeto. A versão verificada neste ambiente é Flutter 3.47.9 com Dart 3.13.7.

```bash
flutter pub get
```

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

## Equipe e entrega

- Wallace Paiva Sobral
- Farid Hassan

**Formato do relatório da disciplina:** Google Docs.
