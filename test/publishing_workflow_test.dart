import 'dart:convert';

import 'package:buscapet_flutter/app_store.dart';
import 'package:buscapet_flutter/community_categories.dart';
import 'package:buscapet_flutter/main.dart';
import 'package:buscapet_flutter/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('classifica publicações antigas e preserva a categoria explícita', () {
    PetPost legacy(String id, String text) => PetPost.fromJson({
      'id': id,
      'authorId': 'autor',
      'text': text,
      'time': 1,
    });

    expect(
      postCategory(legacy('antiga', 'Hoje passeamos na praça.')),
      'Novidades',
    );
    expect(
      postCategory(legacy('cuidados', 'Dica: use uma guia no passeio.')),
      'Cuidados',
    );
    expect(
      postCategory(legacy('s4', 'Seguimos procurando o Thor.')),
      'Desaparecidos',
    );
    expect(postCategory(legacy('s3', 'Animal achado na orla.')), 'Encontrados');
    expect(
      postCategory(legacy('avistei', 'Avistamento: vi um pet na praça.')),
      'Avistamentos',
    );

    final original = PetPost(
      id: 'nova',
      authorId: 'autor',
      text: 'Encontrei uma dica de passeio interessante.',
      time: 2,
      communityCategory: CommunityPostCategory.care,
    );
    final reopened = PetPost.fromJson(original.toJson());
    expect(reopened.communityCategory, CommunityPostCategory.care);
    expect(postCategory(reopened), 'Cuidados');
  });

  testWidgets(
    'rascunho da comunidade sobrevive a falha e fica no feed ao salvar',
    (tester) async {
      final (store, backend) = await _openTestStore();
      addTearDown(store.dispose);
      _configureViewport(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: CommunityPage(store: store)),
        ),
      );
      await tester.pumpAndSettle();

      final care = find.widgetWithText(FilterChip, 'Cuidados');
      await tester.tap(care);
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(care).selected, isTrue);

      const draft = 'Hoje fizemos um passeio pela praça.';
      final composer = find.byType(TextField);
      await tester.enterText(composer, draft);
      final publish = find.text('Publicar');
      final publishButton = find.ancestor(
        of: publish,
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      );

      backend.rejectedKey = 'posts';
      await tester.tap(publish);
      await tester.pumpAndSettle();
      expect(
        find.text('Não foi possível publicar. Tente novamente.'),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(composer).controller!.text, draft);
      expect(tester.widget<FilledButton>(publishButton).onPressed, isNotNull);
      expect(store.posts.where((post) => post.text == draft), isEmpty);

      backend.rejectedKey = null;
      await tester.tap(publish);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(composer).controller!.text, isEmpty);
      expect(find.text(draft), findsOneWidget);
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'Novidades'))
            .selected,
        isTrue,
      );
      final saved = store.posts.singleWhere((post) => post.text == draft);
      expect(saved.communityCategory, CommunityPostCategory.news);

      final reopened = AppStore();
      addTearDown(reopened.dispose);
      await reopened.init();
      expect(reopened.posts.where((post) => post.text == draft), hasLength(1));
      expect(
        reopened.posts
            .singleWhere((post) => post.id == saved.id)
            .communityCategory,
        CommunityPostCategory.news,
      );
    },
  );

  testWidgets('anúncio conserva seus campos e pode ser salvo após falha', (
    tester,
  ) async {
    final (store, backend) = await _openTestStore();
    addTearDown(store.dispose);
    _configureViewport(tester);
    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PublishPage(store: store, onDone: () => completions++),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Finder field(String label) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
    );
    final name = field('Nome do pet');
    final description = field(
      'Descrição (características, coleira, comportamento)',
    );
    final phone = field('Telefone / WhatsApp para contato');
    const petName = 'Animal fictício';
    const petDescription = 'Tem uma mancha clara nas costas.';
    await tester.enterText(name, petName);
    await tester.enterText(description, petDescription);
    await tester.enterText(phone, '00000000');
    final publish = find.widgetWithText(FilledButton, 'Publicar anúncio');

    backend.rejectedKey = 'pets';
    await tester.tap(publish);
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível salvar o anúncio. Tente novamente.'),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(name).controller!.text, petName);
    expect(
      tester.widget<TextField>(description).controller!.text,
      petDescription,
    );
    expect(tester.widget<TextField>(phone).controller!.text, '00000000');
    expect(tester.widget<FilledButton>(publish).onPressed, isNotNull);
    expect(store.pets.where((pet) => pet.name == petName), isEmpty);
    expect(completions, 0);

    backend.rejectedKey = null;
    await tester.tap(publish);
    await tester.pumpAndSettle();
    expect(store.pets.where((pet) => pet.name == petName), hasLength(1));
    expect(completions, 1);
    final reopened = AppStore();
    addTearDown(reopened.dispose);
    await reopened.init();
    expect(reopened.pets.where((pet) => pet.name == petName), hasLength(1));
  });
}

Future<(AppStore, _FailingPreferences)> _openTestStore() async {
  final backend = _FailingPreferences();
  SharedPreferencesAsyncPlatform.instance = backend;
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  final store = AppStore();
  await store.init();
  expect(await store.login('pessoa@example.invalid', '1234'), isNull);
  return (store, backend);
}

void _configureViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 1500);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

final class _FailingPreferences extends InMemorySharedPreferencesAsync {
  _FailingPreferences()
    : super.withData({
        'users': jsonEncode([
          PetUser(
            id: 'pessoa',
            name: 'Pessoa de teste',
            email: 'pessoa@example.invalid',
            password: '1234',
            city: 'João Pessoa',
          ).toJson(),
        ]),
      });

  String? rejectedKey;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (key == rejectedKey) {
      throw StateError('Armazenamento de teste indisponível');
    }
    return super.setString(key, value, options);
  }
}
