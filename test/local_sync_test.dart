import 'dart:convert';

import 'package:buscapet_flutter/app_store.dart';
import 'package:buscapet_flutter/local_sync_records.dart';
import 'package:buscapet_flutter/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'uma instalação nova traz o perfil de demonstração com os três pets',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
      final store = AppStore();
      addTearDown(store.dispose);
      await store.init();
      final gallery = store.posts.where(
        (post) => post.id.startsWith('demo-galeria-'),
      );
      expect(gallery, hasLength(3));
      expect(
        gallery.every((post) => post.authorId == 'u-demo' && post.isPetGallery),
        isTrue,
      );
      expect(gallery.map((post) => post.photo).toSet(), hasLength(3));
      final pingo = store.pets.singleWhere(
        (pet) => pet.id == 'demo-pingo-rua-da-areia',
      );
      expect(pingo.status, PetStatus.lost);
      expect(pingo.lastSeen, 'Rua da Areia');
      expect(pingo.phone, isEmpty);
    },
  );

  test('refuses to overwrite a newer server edit with an older edit', () {
    final original = {'profile:name': 'Original'};
    final changes = {'profile:name': 'Edit A'};
    final changed = applyLocalSyncChanges(
      original,
      syncFingerprints(original),
      changes,
    );
    expect(
      () => applyLocalSyncChanges(changed, syncFingerprints(original), {
        'profile:name': 'Edit B',
      }),
      throwsA(isA<LocalSyncConflict>()),
    );
    expect(changed['profile:name'], 'Edit A');
    expect(original['profile:name'], 'Original');
  });

  test(
    'two local accounts converge without exchanging passwords or session',
    () async {
      Map<String, Object> server = {};
      const email = 'pessoa@example.invalid';
      const key = 'a1234567890123456789012345678901';
      const photo = 'data:image/png;base64,AA==';
      MockClient client() => MockClient((request) async {
        final input = jsonDecode(request.body) as Map<String, dynamic>;
        expect(request.headers['x-buscapet-code'], key);
        expect(input['account'], email);
        expect(request.body, isNot(contains('password')));
        expect(request.body, isNot(contains('senha-teste')));
        expect(request.body, isNot(contains('session')));
        server = applyLocalSyncChanges(
          server,
          (input['baseline'] as Map).cast<String, String>(),
          (input['changes'] as Map).cast<String, Object?>(),
        );
        final revision = syncFingerprint(server);
        if (input['revision'] == revision) return http.Response('', 204);
        return http.Response.bytes(
          utf8.encode(jsonEncode({'revision': revision, 'records': server})),
          200,
        );
      });

      Future<AppStore> device(String name) async {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final store = AppStore(syncClient: client());
        addTearDown(store.dispose);
        await store.init();
        await store.register(name, email, 'senha-teste', 'João Pessoa');
        return store;
      }

      addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
      final web = await device('Perfil da Web');
      final mobile = await device('Perfil do celular');
      expect(web.currentUserId, isNot(mobile.currentUserId));
      await web.addPost('Foto enviada pela Web', photo, isPetGallery: true);
      await mobile.addPost('Foto salva no Android', photo, isPetGallery: true);
      expect(await web.localSync.connect(key), isTrue);
      expect(await mobile.localSync.connect(key), isTrue);
      await web.localSync.sync();
      expect(mobile.currentUser?.name, 'Perfil da Web');
      expect(mobile.currentUser?.email, email);
      final syncPosts = mobile.posts
          .where((p) => p.authorId == mobile.currentUserId)
          .toList();
      expect(
        syncPosts.map((p) => p.text),
        containsAll(['Foto enviada pela Web', 'Foto salva no Android']),
      );
      expect(syncPosts.every((p) => p.photo == photo), isTrue);
      expect(
        web.posts.where((p) => p.authorId == web.currentUserId),
        hasLength(2),
      );

      await mobile.updateProfile(
        'Nome alterado',
        'João Pessoa',
        'Perfil atualizado',
        null,
      );
      await mobile.addPet(
        Pet(
          id: 'pet-sincronizado',
          ownerId: mobile.currentUserId!,
          name: 'Animal fictício',
          species: 'Outro',
          breed: '',
          description: 'Anúncio fictício',
          city: 'João Pessoa',
          lastSeen: 'Local fictício',
          phone: '',
          photo: photo,
          status: PetStatus.lost,
          time: 10,
        ),
      );
      await mobile.toggleFavorite('pet-sincronizado');
      await mobile.localSync.sync();
      await web.localSync.sync();
      expect(web.currentUser?.name, 'Nome alterado');
      expect(
        web.pets.singleWhere((p) => p.id == 'pet-sincronizado').ownerId,
        web.currentUserId,
      );
      expect(web.isFavorite('pet-sincronizado'), isTrue);

      final firstPost = web.posts.singleWhere(
        (p) => p.text == 'Foto enviada pela Web',
      );
      await web.deletePost(firstPost.id);
      await web.localSync.sync();
      await mobile.localSync.sync();
      expect(mobile.posts.where((p) => p.id == firstPost.id), isEmpty);
    },
  );
}
