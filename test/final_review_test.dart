import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:buscapet_flutter/app_store.dart';
import 'package:buscapet_flutter/animated_search_paw.dart';
import 'package:buscapet_flutter/models.dart';
import 'package:buscapet_flutter/community_profiles.dart';
import 'package:buscapet_flutter/demo_content.dart';
import 'package:buscapet_flutter/community_categories.dart';
import 'package:buscapet_flutter/main.dart';

void main() {
  testWidgets('marca usa lockup consistente e mídia respeita o quadro', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              BuscaPetBrand(),
              SizedBox(
                width: 360,
                child: ResponsivePhotoFrame(path: 'assets/demo/pets/mel.png'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final wordmark = find.byWidgetPredicate(
      (widget) => widget is RichText && widget.text.toPlainText() == 'buscaPET',
    );
    expect(wordmark, findsOneWidget);
    expect(tester.widget<RichText>(wordmark).text.toPlainText(), 'buscaPET');
    expect(
      tester.getSize(find.byType(ResponsivePhotoFrame)),
      const Size(360, 202.5),
    );
    expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
  });

  testWidgets('modo local deixa claro que a apresentação não publica dados', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LocalModeNotice())),
    );

    expect(find.text('Modo local'), findsOneWidget);
    expect(
      find.text('Demonstração no dispositivo. Os dados não são publicados.'),
      findsOneWidget,
    );
  });

  testWidgets('comentários usam painel branco e permitem excluir o próprio', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final store = AppStore()
      ..users.add(
        PetUser(
          id: 'comment-owner',
          name: 'Pessoa comentarista',
          email: 'comentario@example.invalid',
          password: '',
          city: '',
        ),
      )
      ..currentUserId = 'comment-owner';
    final post = PetPost(
      id: 'comment-post',
      authorId: 'comment-owner',
      text: 'Publicação com comentário',
      time: 1,
      comments: [
        PetComment(
          id: 'comment-1',
          authorId: 'comment-owner',
          text: 'Comentário removível',
          time: 1,
        ),
        PetComment(
          id: 'comment-2',
          authorId: 'comment-owner',
          text: 'Segundo comentário',
          time: 2,
        ),
      ],
    );
    store.posts.add(post);
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PostCard(store: store, post: post),
        ),
      ),
    );
    await tester.tap(find.text('2 comentários'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Excluir comentário'), findsNWidgets(2));
    expect(find.byKey(const ValueKey('comment-divider')), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Material &&
            widget.color == Colors.white &&
            widget.elevation == 10,
      ),
      findsOneWidget,
    );
  });

  testWidgets('fotos na busca ficam centralizadas e em tamanho uniforme', (
    tester,
  ) async {
    final pet = Pet(
      id: 'photo-test',
      ownerId: 'owner',
      name: 'Mel',
      species: 'Gato',
      breed: '',
      description: '',
      city: '',
      lastSeen: '',
      phone: '',
      status: PetStatus.lost,
      time: 1,
      photo: 'assets/demo/pets/mel.png',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: PetCard(
              pet: pet,
              isFavorite: false,
              photoHeight: 260,
              onFavorite: () {},
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(PetPhoto)), const Size(260, 260));
    expect(tester.widget<PetPhoto>(find.byType(PetPhoto)).fit, BoxFit.cover);
    expect(tester.widget<Image>(find.byType(Image).first).fit, BoxFit.cover);
  });

  testWidgets('adicionar foto dos pets aparece na seção Meus animais', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final store = AppStore()
      ..users.add(
        PetUser(
          id: 'profile-user',
          name: 'Pessoa',
          email: 'pessoa@example.invalid',
          password: '',
          city: '',
        ),
      )
      ..currentUserId = 'profile-user';
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(store: store, onOpenPet: (_) {}),
        ),
      ),
    );

    expect(find.text('Favoritos'), findsNothing);
    expect(find.text('Adicionar foto do pet'), findsOneWidget);
    expect(find.text('Fotos dos meus pets'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Adicionar foto do pet')).dy,
      greaterThan(tester.getBottomLeft(find.text('Meus animais')).dy),
    );

    await tester.tap(find.text('Adicionar foto do pet'));
    await tester.pumpAndSettle();
    expect(find.text('Escolher da galeria'), findsOneWidget);
  });

  test('seguir pessoas é individual por conta e persiste', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);

    final store = AppStore();
    addTearDown(store.dispose);
    store.users.addAll([
      PetUser(
        id: 'viewer',
        name: 'Pessoa A',
        email: 'a@example.invalid',
        password: '',
        city: '',
      ),
      PetUser(
        id: 'creator',
        name: 'Pessoa B',
        email: 'b@example.invalid',
        password: '',
        city: '',
      ),
    ]);
    expect(await store.login('a@example.invalid', ''), isNull);

    await store.toggleFollow('viewer');
    await store.toggleFollow('creator');

    expect(store.isFollowing('viewer'), isFalse);
    expect(store.isFollowing('creator'), isTrue);
    expect(store.followingCount('viewer'), 1);
    expect(store.followersCount('creator'), 1);

    final restored = AppStore();
    addTearDown(restored.dispose);
    await restored.init();
    expect(restored.isFollowing('creator'), isTrue);
    expect(restored.followingByUser['viewer'], contains('creator'));
    expect(restored.followersCount('creator'), 1);
  });

  test('todos os usuários seguem entre si, inclusive novas contas', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'users': jsonEncode([
            PetUser(
              id: 'existing-one',
              name: 'Pessoa A',
              email: 'a@example.invalid',
              password: '',
              city: '',
            ).toJson(),
            PetUser(
              id: 'existing-two',
              name: 'Pessoa B',
              email: 'b@example.invalid',
              password: '',
              city: '',
            ).toJson(),
          ]),
          'pets': '[]',
          'posts': '[]',
          'reports': '[]',
          'demo_content_version': DemoContent.version,
          'bento_photo_migration': 3,
          'carlos_profile_version': 3,
          'carlos_photo_version': 1,
          'marina_photo_version': 1,
          'rafael_photo_version': 1,
          'passeio_seguro_photo_version': 1,
          'sphynx_pet_version': 1,
          'ana_clara_profile_version': 1,
          'juliana_rafael_photo_version': 1,
          'professional_profiles_version': 1,
          'pet_gallery_migration': 1,
        });
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);

    final store = AppStore();
    addTearDown(store.dispose);
    await store.init();

    void expectEveryoneFollowsEveryone() {
      final ids = store.users.map((user) => user.id).toSet();
      for (final userId in ids) {
        final following = store.followingByUser[userId] ?? <String>{};
        expect(following, containsAll(ids.where((id) => id != userId)));
        expect(following, isNot(contains(userId)));
      }
    }

    expectEveryoneFollowsEveryone();
    expect(
      await store.register('Nova pessoa', 'nova@example.com', '1234', ''),
      isNull,
    );
    expectEveryoneFollowsEveryone();
  });

  testWidgets('perfil reúne publicações, fotos e anúncios e permite seguir', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final store = AppStore();
    addTearDown(store.dispose);
    store.users.addAll([
      PetUser(
        id: 'viewer',
        name: 'Pessoa A',
        email: 'a@example.invalid',
        password: '',
        city: '',
      ),
      PetUser(
        id: 'creator',
        name: 'Pessoa B',
        email: 'b@example.invalid',
        password: '',
        city: '',
      ),
      PetUser(
        id: 'friend',
        name: 'Pessoa C',
        email: 'c@example.invalid',
        password: '',
        city: '',
      ),
    ]);
    store.currentUserId = 'viewer';
    store.followingByUser['creator'] = {'friend'};
    store.posts.addAll([
      PetPost(
        id: 'creator-post',
        authorId: 'creator',
        text: 'Publicação de teste',
        time: 3,
      ),
      PetPost(
        id: 'creator-photo',
        authorId: 'creator',
        text: 'Foto do pet',
        time: 2,
        isPetGallery: true,
      ),
    ]);
    store.pets.add(
      Pet(
        id: 'creator-pet',
        ownerId: 'creator',
        name: 'Pet anunciado',
        species: 'Gato',
        breed: 'Sphynx',
        description: '',
        city: '',
        lastSeen: '',
        phone: '',
        status: PetStatus.found,
        time: 1,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(store: store, userId: 'creator', onOpenPet: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Publicação de teste'), findsOneWidget);
    await tester.tap(find.text('Seguir').first);
    await tester.pumpAndSettle();
    expect(store.isFollowing('creator'), isTrue);
    expect(find.text('Seguindo'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('profile-stat-Seguidores')));
    await tester.pumpAndSettle();
    expect(find.text('Pessoa A'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-stat-Seguindo')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-stat-Seguindo')));
    await tester.pumpAndSettle();
    expect(find.text('Pessoa C'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('profile-stat-Pets')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-stat-Pets')));
    await tester.pumpAndSettle();
    expect(find.text('Foto do pet'), findsWidgets);
    await tester.tap(find.text('Anúncios'));
    await tester.pumpAndSettle();
    expect(find.text('Pet anunciado'), findsWidgets);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-stat-Publicações')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-stat-Publicações')));
    await tester.pumpAndSettle();
    expect(find.text('1 publicação'), findsOneWidget);
    expect(find.text('Publicação de teste'), findsWidgets);
    expect(find.text('Foto do pet'), findsNothing);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Foto do pet'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Pet anunciado'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pet anunciado'), findsOneWidget);
  });

  testWidgets('editar perfil valida e salva as informações atualizadas', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final user = PetUser(
      id: 'profile-user',
      name: 'Pessoa',
      email: 'pessoa@example.invalid',
      password: '',
      city: 'João Pessoa',
    );
    final store = AppStore()
      ..users.add(user)
      ..currentUserId = user.id;
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(store: store, onOpenPet: (_) {}),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Editar perfil'));
    await tester.tap(find.text('Editar perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Foto do perfil'), findsOneWidget);
    expect(find.text('Salvar alterações'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '');
    await tester.ensureVisible(find.text('Salvar alterações'));
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();
    expect(find.text('Informe seu nome para salvar o perfil.'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Nova Pessoa');
    await tester.enterText(fields.at(1), 'Recife');
    await tester.enterText(fields.at(2), 'Tutora de pets');
    await tester.ensureVisible(find.text('Salvar alterações'));
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();

    expect(store.currentUser?.name, 'Nova Pessoa');
    expect(store.currentUser?.city, 'Recife');
    expect(store.currentUser?.bio, 'Tutora de pets');
  });

  test('atualiza Bento e cria o perfil do Tobby sem alterar a Mel', () async {
    final users = DemoContent.initialUsers();
    users.singleWhere((user) => user.id == 'u-demo').name = 'Ana Demo';
    users.singleWhere((user) => user.id == 'u-demo').photo =
        'assets/demo/pets/thor.png';
    users.singleWhere((user) => user.id == 'u-carlos').name = 'Dr. Vini Junior';
    users.singleWhere((user) => user.id == 'u-carlos').photo =
        'assets/demo/pets/piu.png';
    users.singleWhere((user) => user.id == 'u-marina').photo =
        'assets/demo/pets/mel.png';
    final rafael = DemoContent.additionalUsers().singleWhere(
      (user) => user.id == 'u-educador',
    )..photo = 'assets/demo/community/protetores.png';
    users.add(rafael);
    final juliana = DemoContent.additionalUsers().singleWhere(
      (user) => user.id == 'u-juliana',
    )..photo = 'assets/demo/pets/siames-encontrado.png';
    final rafaelMendes = DemoContent.additionalUsers().singleWhere(
      (user) => user.id == 'u-rafael',
    )..photo = 'assets/demo/pets/mel.png';
    users.addAll([juliana, rafaelMendes]);
    final bento =
        DemoContent.additionalPets(1000000)
            .singleWhere((pet) => pet.id == 'demo-p6')
          ..name = 'Bento'
          ..description = 'Descrição antiga'
          ..photo = 'assets/demo/pets/thor.png';
    final mel = DemoContent.initialPets(
      1000000,
    ).singleWhere((pet) => pet.id == 'p3')..photo = 'assets/demo/pets/mel.png';
    final sphynx =
        DemoContent.initialPets(1000000).singleWhere((pet) => pet.id == 'p2')
          ..photo = 'assets/demo/pets/siames-encontrado.png'
          ..breed = 'Siamês'
          ..description = 'Descrição antiga'
          ..color = 'Creme com marrom';
    final passeio = DemoContent.additionalPosts(1000000)
        .singleWhere((post) => post.id == 'demo-cuidados-2');
    final savedPasseio = PetPost(
      id: passeio.id,
      authorId: passeio.authorId,
      text: passeio.text,
      time: passeio.time,
    );
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'users': jsonEncode(users.map((user) => user.toJson()).toList()),
          'pets': jsonEncode([bento.toJson(), mel.toJson(), sphynx.toJson()]),
          'posts': jsonEncode([savedPasseio.toJson()]),
          'demo_content_version': DemoContent.version,
          'bento_photo_migration': 2,
          'carlos_profile_version': 2,
          'carlos_photo_version': 0,
          'marina_photo_version': 0,
          'rafael_photo_version': 0,
          'passeio_seguro_photo_version': 0,
          'professional_profiles_version': 1,
          'pet_gallery_migration': 1,
        });
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);

    final store = AppStore();
    await store.init();

    expect(store.userById('u-carlos')?.name, 'Dr. Dolittle');
    expect(store.userById('u-demo')?.name, 'Ana Clara');
    expect(
      store.userById('u-demo')?.photo,
      'assets/demo/community/anca_clara.jpg',
    );
    expect(
      store.userById('u-carlos')?.photo,
      'assets/demo/community/dr_dolittle.png',
    );
    expect(
      store.userById('u-marina')?.photo,
      'assets/demo/community/marina.png',
    );
    expect(
      store.userById('u-educador')?.photo,
      'assets/demo/community/rafael_monteiro.png',
    );
    expect(
      store.userById('u-vet-camila')?.photo,
      'assets/demo/community/veterinaria.png',
    );
    expect(
      store.userById('u-projeto')?.photo,
      'assets/demo/community/protetores.png',
    );
    expect(store.userById('u-juliana')?.name, 'Juliana Rocha');
    expect(
      store.userById('u-juliana')?.photo,
      'assets/demo/community/juliana_rocha.jpg',
    );
    expect(store.userById('u-rafael')?.name, 'Rafael Mendes');
    expect(
      store.userById('u-rafael')?.photo,
      'assets/demo/community/rafael_mendes.jpg',
    );
    expect(
      store.posts.singleWhere((post) => post.id == 'demo-cuidados-2').photo,
      'assets/demo/community/passeio_seguro.png',
    );
    expect(
      store.pets.singleWhere((pet) => pet.id == 'demo-p6').photo,
      'assets/demo/pets/bento.jpg',
    );
    final preta = store.pets.singleWhere((pet) => pet.id == 'demo-p6');
    expect(preta.name, 'PRETA');
    expect(
      preta.description,
      'Cachorra preta desaparecida durante passeio,usava coleira vermelha.',
    );
    final tobby = store.pets.singleWhere((pet) => pet.id == 'demo-p7');
    expect(tobby.name, 'Tobby');
    expect(tobby.photo, 'assets/demo/pets/tobby.jpg');
    expect(tobby.status, PetStatus.lost);
    expect(store.pets.singleWhere((pet) => pet.id == 'p3').photo, mel.photo);
    final migratedSphynx = store.pets.singleWhere((pet) => pet.id == 'p2');
    expect(migratedSphynx.photo, 'assets/demo/pets/gato_sphynx.png');
    expect(migratedSphynx.breed, 'Sphynx');
    expect(migratedSphynx.color, 'Rosa claro, sem pelos');
    expect(migratedSphynx.description, contains('pele rosada e enrugada'));
  });

  test(
    'mural da comunidade mantém somente a publicação mais recente por autor',
    () {
      final posts = latestPostsByAuthor([
        PetPost(id: 'old', authorId: 'u1', text: 'Antiga', time: 1),
        PetPost(id: 'other', authorId: 'u2', text: 'Outra', time: 3),
        PetPost(id: 'new', authorId: 'u1', text: 'Recente', time: 2),
      ]);

      expect(posts.map((post) => post.id), ['other', 'new']);
    },
  );

  test(
    'exemplos preservam autores de anúncios, comentários e avistamentos',
    () {
      final ids = [
        ...DemoContent.initialUsers(),
        ...DemoContent.additionalUsers(),
      ].map((user) => user.id).toSet();
      for (final pet in [
        ...DemoContent.initialPets(1000000),
        ...DemoContent.additionalPets(1000000),
      ]) {
        expect(ids.contains(pet.ownerId), isTrue, reason: pet.id);
      }
      for (final post in [
        ...DemoContent.initialPosts(1000000),
        ...DemoContent.additionalPosts(1000000),
      ]) {
        expect(ids.contains(post.authorId), isTrue, reason: post.id);
        for (final comment in post.comments) {
          expect(ids.contains(comment.authorId), isTrue);
        }
        for (final id in post.likes) {
          expect(ids.contains(id), isTrue);
        }
      }
      for (final entry in DemoContent.sightings(1000000)) {
        expect(ids.contains(entry.sighting.authorId), isTrue);
      }
    },
  );
  testWidgets('perfil e campanha cabem em tela estreita com texto ampliado', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final user = PetUser(
      id: 'responsive-profile',
      name: 'Pessoa',
      email: 'pessoa@example.invalid',
      password: '',
      city: 'João Pessoa',
    );
    final store = AppStore()
      ..users.add(user)
      ..currentUserId = user.id;
    addTearDown(store.dispose);
    for (final page in <Widget>[
      CommunityProfilePage(profile: communityProfiles.values.first),
      const CampaignDetailsPage(),
      ProfilePage(store: store, onOpenPet: (_) {}),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: page,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.ensureVisible(find.text('Editar perfil'));
    await tester.tap(find.text('Editar perfil'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
  });
  testWidgets('lupa permanece durante hover e desaparece ao sair', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: AnimatedSearchPaw())),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(AnimatedSearchPaw)));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.search_rounded), findsNothing);
    await mouse.removePointer();
  });

  testWidgets('toque funciona com redução de movimento', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: Center(child: AnimatedSearchPaw())),
        ),
      ),
    );
    await tester.tap(find.byType(AnimatedSearchPaw));
    await tester.pump();
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
    await tester.tap(find.byType(AnimatedSearchPaw));
    await tester.pump();
    expect(find.byIcon(Icons.search_rounded), findsNothing);
  });

  test('anúncio preserva imagem e avistamento na serialização', () {
    final pet = Pet(
      id: 'test',
      ownerId: 'owner',
      name: 'Teste',
      species: 'Gato',
      breed: '',
      description: 'Teste',
      city: 'João Pessoa',
      lastSeen: 'Praça da Paz',
      phone: '',
      status: PetStatus.lost,
      time: 1,
      photo: 'data:image/jpeg;base64,AA==',
      latitude: -7.147,
      longitude: -34.843,
      sightings: [
        PetSighting(
          id: 's',
          authorId: 'u',
          location: 'Bancários',
          note: 'Visto',
          time: 2,
        ),
      ],
    );
    final restored = Pet.fromJson(pet.toJson());
    expect(restored.photo, pet.photo);
    expect(restored.latitude, pet.latitude);
    expect(restored.sightings.single.note, 'Visto');
    expect(restored.status, PetStatus.lost);
  });

  test(
    'conteúdo demonstrativo distribui publicações e identifica Ana Clara',
    () {
      final users = DemoContent.initialUsers();
      expect(
        users.singleWhere((user) => user.id == 'u-demo').name,
        'Ana Clara',
      );

      final posts = [
        ...DemoContent.initialPosts(1000000),
        ...DemoContent.additionalPosts(1000000),
      ].where((post) => !post.isPetGallery);
      final counts = <String, int>{};
      for (final post in posts) {
        counts.update(post.authorId, (count) => count + 1, ifAbsent: () => 1);
      }

      expect(counts['u-demo'], 1);
      expect(counts['u-vet-camila'], 3);
      expect(counts['u-educador'], 2);
      expect(counts['u-projeto'], 2);
      expect(counts['u-juliana'], 2);
      expect(counts['u-carlos'], 2);
    },
  );

  test('Patas de Jampa mantém a foto do perfil demonstrativo', () {
    final users = {
      for (final user in DemoContent.additionalUsers()) user.id: user,
    };
    expect(users['u-projeto']?.photo, 'assets/demo/community/protetores.png');
    expect(
      users['u-vet-camila']?.photo,
      'assets/demo/community/veterinaria.png',
    );
  });
}
