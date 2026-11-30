import 'package:buscapet_flutter/app_store.dart';
import 'package:buscapet_flutter/demo_content.dart';
import 'package:buscapet_flutter/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => SharedPreferencesAsyncPlatform.instance = null);

  test(
    'cadastro e login sobrevivem a nova instância no mesmo armazenamento',
    () async {
      final first = AppStore();
      await first.init();
      expect(
        await first.register(
          'Tutor teste',
          'tutor@example.invalid',
          'senha123',
          'João Pessoa',
        ),
        isNull,
      );
      await first.logout();
      final reopened = AppStore();
      await reopened.init();
      expect(
        await reopened.login(' TUTOR@example.invalid ', 'senha123'),
        isNull,
      );
      expect(reopened.currentUser?.name, 'Tutor teste');
      await reopened.addPost(
        'Meu gato',
        'data:image/png;base64,AA==',
        isPetGallery: true,
      );
      final galleryReload = AppStore();
      await galleryReload.init();
      final savedPetPhoto = galleryReload.posts.firstWhere(
        (post) => post.text == 'Meu gato',
      );
      expect(savedPetPhoto.isPetGallery, isTrue);
      expect(savedPetPhoto.photo, 'data:image/png;base64,AA==');
      expect(savedPetPhoto.authorId, reopened.currentUserId);
      final demoPhotos = galleryReload.posts
          .where((post) => post.id.startsWith('gallery-'))
          .map((post) => post.photo)
          .toList();
      expect(demoPhotos.toSet().length, demoPhotos.length);
      galleryReload.dispose();
      expect(
        await reopened.login('tutor@example.invalid', 'errada'),
        'Senha incorreta.',
      );
      first.dispose();
      reopened.dispose();
    },
  );

  test(
    'sessão, perfil, anúncios e mudanças sociais persistem ao reabrir',
    () async {
      final first = AppStore();
      addTearDown(first.dispose);
      await first.init();
      expect(
        await first.register(
          'Pessoa teste',
          'pessoa@example.invalid',
          '1234',
          'João Pessoa',
        ),
        isNull,
      );
      final tutor = first.currentUserId!;
      const photo = 'data:image/png;base64,AA==';
      await first.updateProfile(
        'Pessoa atualizada',
        'João Pessoa',
        'Meu perfil',
        photo,
      );
      await first.addPet(
        Pet(
          id: 'anuncio-persistencia',
          ownerId: tutor,
          name: 'Filó',
          species: 'Gato',
          breed: '',
          description: 'Anúncio de teste',
          city: 'João Pessoa',
          lastSeen: 'Centro',
          phone: '',
          photo: photo,
          status: PetStatus.lost,
          time: 1,
        ),
      );
      await first.setPetStatus('anuncio-persistencia', PetStatus.found);
      await first.toggleFavorite('anuncio-persistencia');
      await first.addPost('Foto da Filó', photo, isPetGallery: true);
      final photoPost = first.posts.firstWhere(
        (post) => post.authorId == tutor,
      );
      await first.addComment(photoPost.id, 'Tudo guardado');
      await first.toggleLike(photoPost.id);
      expect(first.isFollowing('u-demo'), isTrue);
      await first.toggleFollow('u-demo');

      final reopened = AppStore();
      addTearDown(reopened.dispose);
      await reopened.init();
      expect(reopened.currentUserId, tutor);
      expect(reopened.currentUser?.name, 'Pessoa atualizada');
      expect(reopened.currentUser?.photo, photo);
      expect(reopened.isFavorite('anuncio-persistencia'), isTrue);
      expect(
        reopened.pets
            .singleWhere((pet) => pet.id == 'anuncio-persistencia')
            .status,
        PetStatus.found,
      );
      expect(reopened.isFollowing('u-demo'), isFalse);
      final restored = reopened.posts.singleWhere(
        (post) => post.id == photoPost.id,
      );
      expect(restored.photo, photo);
      expect(restored.comments.single.text, 'Tudo guardado');
      expect(restored.likes, contains(tutor));

      await reopened.logout();
      final signedOut = AppStore();
      addTearDown(signedOut.dispose);
      await signedOut.init();
      expect(signedOut.currentUser, isNull);
      expect(signedOut.posts.any((post) => post.id == photoPost.id), isTrue);
      expect(
        await signedOut.register(
          'Outra pessoa',
          'outra@example.invalid',
          '1234',
          'João Pessoa',
        ),
        isNull,
      );
      expect(signedOut.followingByUser[tutor], isNot(contains('u-demo')));
      expect(await signedOut.login('pessoa@example.invalid', '1234'), isNull);
      expect(signedOut.currentUser?.name, 'Pessoa atualizada');
    },
  );

  test('usuário remove somente o próprio comentário', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.init();
    expect(await store.login('demo@buscapet.com', '123456'), isNull);

    final post = store.posts.first;
    await store.addComment(post.id, 'Comentário temporário');
    final commentId = post.comments.single.id;

    final ownerId = store.currentUserId;
    store.currentUserId = 'outro-usuario';
    await store.deleteComment(post.id, commentId);
    expect(post.comments.single.text, 'Comentário temporário');

    store.currentUserId = ownerId;
    await store.deleteComment(post.id, commentId);
    expect(post.comments, isEmpty);
  });

  test('conteúdo demonstrativo excluído continua excluído', () async {
    final first = AppStore();
    addTearDown(first.dispose);
    await first.init();
    final postId = first.posts
        .firstWhere((post) => post.id.startsWith('demo-'))
        .id;
    final petId = first.pets.firstWhere((pet) => pet.id.startsWith('demo-')).id;
    await first.deletePost(postId);
    await first.deletePet(petId);

    final reopened = AppStore();
    addTearDown(reopened.dispose);
    await reopened.init();
    expect(reopened.posts.any((post) => post.id == postId), isFalse);
    expect(reopened.pets.any((pet) => pet.id == petId), isFalse);
  });

  test('migração restaura os animais demo da conta Ana Clara', () async {
    final first = AppStore();
    addTearDown(first.dispose);
    await first.init();

    final anaPetIds = first.pets
        .where((pet) => pet.ownerId == 'u-demo')
        .map((pet) => pet.id)
        .toSet();
    for (final petId in anaPetIds) {
      await first.deletePet(petId);
    }
    final prefs = SharedPreferencesAsync();
    await prefs.setInt('ana_clara_pets_restore_version', 0);

    final reopened = AppStore();
    addTearDown(reopened.dispose);
    await reopened.init();

    final restoredIds = reopened.pets
        .where((pet) => pet.ownerId == 'u-demo')
        .map((pet) => pet.id)
        .toSet();
    expect(restoredIds, containsAll(anaPetIds));
    expect(
      restoredIds,
      containsAll(
        DemoContent.initialPets(0)
            .where((pet) => pet.ownerId == 'u-demo')
            .map((pet) => pet.id),
      ),
    );
    expect(restoredIds, contains('demo-pingo-rua-da-areia'));
  });

  test('falha na gravação não marca migrações como concluídas', () async {
    final backend = _FailingPreferences();
    SharedPreferencesAsyncPlatform.instance = backend;
    final first = AppStore();
    addTearDown(first.dispose);
    await expectLater(first.init(), throwsStateError);
    final prefs = SharedPreferencesAsync();
    expect(await prefs.getInt('demo_content_version'), isNull);
    expect(await prefs.getInt('bento_photo_migration'), isNull);

    backend.rejectWrites = false;
    final retry = AppStore();
    addTearDown(retry.dispose);
    await retry.init();
    expect(retry.pets.any((pet) => pet.id == 'demo-p6'), isTrue);
    expect(await prefs.getInt('bento_photo_migration'), 3);
  });

  test('dados locais ilegíveis não são substituídos pelos exemplos', () async {
    final prefs = SharedPreferencesAsync();
    await prefs.setString('users', '[registro ilegível');
    await prefs.setString('posts', '[]');
    final store = AppStore();
    addTearDown(store.dispose);
    await expectLater(store.init(), throwsFormatException);
    expect(await prefs.getString('users'), '[registro ilegível');
    expect(await prefs.getString('posts'), '[]');
  });

  test('falha ao publicar permite tentar de novo sem duplicar', () async {
    final backend = _FailingPreferences()..rejectWrites = false;
    SharedPreferencesAsyncPlatform.instance = backend;
    final store = AppStore();
    addTearDown(store.dispose);
    await store.init();
    expect(await store.login('demo@buscapet.com', '123456'), isNull);

    backend.rejectWrites = true;
    await expectLater(
      store.addPost('Publicação de teste', null),
      throwsStateError,
    );
    expect(
      store.posts.where((post) => post.text == 'Publicação de teste'),
      isEmpty,
    );

    backend.rejectWrites = false;
    await store.addPost('Publicação de teste', null);
    final reopened = AppStore();
    addTearDown(reopened.dispose);
    await reopened.init();
    expect(
      reopened.posts.where((post) => post.text == 'Publicação de teste'),
      hasLength(1),
    );
  });
}

final class _FailingPreferences extends InMemorySharedPreferencesAsync {
  _FailingPreferences() : super.empty();

  bool rejectWrites = true;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (rejectWrites && (key == 'pets' || key == 'posts')) {
      throw StateError('Sem espaço para gravar');
    }
    return super.setString(key, value, options);
  }
}
