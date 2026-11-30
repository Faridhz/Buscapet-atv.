import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_content.dart';
import 'community_profiles.dart';
import 'local_sync_records.dart';
import 'models.dart';

part 'cloud_app_store.dart';
part 'local_profile_sync.dart';

class AppStore extends ChangeNotifier {
  AppStore({this.syncClient});

  static const _legacyChannel = MethodChannel('buscapet/legacy');
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  final List<PetUser> users = [];
  final List<Pet> pets = [];
  final List<PetPost> posts = [];
  final List<PetReport> reports = [];
  final Map<String, Set<String>> favoritesByUser = {};
  final Map<String, Set<String>> followingByUser = {};
  String? currentUserId;
  final Map<String, String> _lastSaved = {};
  Future<void> _pendingWrites = Future<void>.value();
  final http.Client? syncClient;
  late final localSync = LocalProfileSync._(this, syncClient);
  bool get online => false;
  String? get onlineNotice => null;

  Future<String?> resetOnlinePassword(String email) async =>
      'A recuperação de senha está disponível na edição online.';

  void _syncChanged() => notifyListeners();

  @override
  void dispose() {
    localSync._dispose();
    super.dispose();
  }

  Future<void> _enqueueWrite(Future<void> Function() write) {
    final result = _pendingWrites.then((_) => write());
    _pendingWrites = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<void> _writeChanged(String key, String value) async {
    if (_lastSaved[key] == value) return;
    await _prefs.setString(key, value);
    _lastSaved[key] = value;
  }

  PetUser? get currentUser => userById(currentUserId);
  PetUser? userById(String? id) =>
      id == null ? null : _firstOrNull(users, (u) => u.id == id);

  bool isFollowing(String userId) =>
      followingByUser[currentUserId]?.contains(userId) ?? false;

  int followingCount(String userId) => followingByUser[userId]?.length ?? 0;

  int followersCount(String userId) => followingByUser.values
      .where((following) => following.contains(userId))
      .length;

  Future<void> init() async {
    for (final key in [
      'users',
      'pets',
      'posts',
      'reports',
      'favorites',
      'following',
      'session',
    ]) {
      final value = await _prefs.getString(key);
      if (value != null) _lastSaved[key] = value;
    }
    final savedUsers = _lastSaved['users'];
    final savedFollowing = _lastSaved['following'];
    final savedDemoVersion = await _prefs.getInt('demo_content_version') ?? 0;
    if (savedUsers == null && !kIsWeb) await _importLegacyData();
    if (savedUsers != null) {
      _readList(savedUsers, (json) => users.add(PetUser.fromJson(json)));
    }
    final savedPets = _lastSaved['pets'];
    if (savedPets != null) {
      pets.clear();
      _readList(savedPets, (json) => pets.add(Pet.fromJson(json)));
    }
    final savedPosts = _lastSaved['posts'];
    if (savedPosts != null) {
      posts.clear();
      _readList(savedPosts, (json) => posts.add(PetPost.fromJson(json)));
    }
    final savedSession = _lastSaved['session'];
    if (savedSession != null) currentUserId = savedSession;
    _readList(
      _lastSaved['reports'] ?? '[]',
      (json) => reports.add(PetReport.fromJson(json)),
    );
    _readUserRelations(_lastSaved['favorites'], favoritesByUser);
    _readUserRelations(savedFollowing, followingByUser);
    if (users.isEmpty && savedUsers == null) _seed();
    final completedMigrations = <String, int>{};
    final needsBentoUpgrade = await _prefs.getInt('bento_photo_migration') != 3;
    // Older versions also need the additional examples shipped with this upgrade.
    // Running it every time would restore examples the user deleted.
    if (savedDemoVersion < DemoContent.version || needsBentoUpgrade) {
      _upgradePrototypeData();
    }
    if (savedDemoVersion < DemoContent.version) {
      _migrateDemoContent();
      completedMigrations['demo_content_version'] = DemoContent.version;
    }
    if (needsBentoUpgrade) {
      final bento = _firstOrNull(pets, (pet) => pet.id == 'demo-p6');
      if (bento != null) {
        if ({
          'assets/demo/pets/mel.png',
          'assets/demo/pets/thor.png',
        }.contains(bento.photo)) {
          bento.photo = 'assets/demo/pets/bento.jpg';
        }
        bento.name = 'PRETA';
        bento.description = 'Cachorra preta desaparecida durante passeio,usava coleira vermelha.';
      }
      completedMigrations['bento_photo_migration'] = 3;
    }
    if (await _prefs.getInt('carlos_profile_version') != 3) {
      final carlos = userById('u-carlos');
      if (carlos != null) {
        carlos.name = 'Dr. Dolittle';
      }
      completedMigrations['carlos_profile_version'] = 3;
    }
    if (await _prefs.getInt('carlos_photo_version') != 1) {
      final carlos = userById('u-carlos');
      final photo = DemoContent.userPhotos['u-carlos'];
      if (carlos != null && photo != null) {
        carlos.photo = photo;
      }
      completedMigrations['carlos_photo_version'] = 1;
    }
    if (await _prefs.getInt('marina_photo_version') != 1) {
      final marina = userById('u-marina');
      final photo = DemoContent.userPhotos['u-marina'];
      if (marina != null && photo != null) {
        marina.photo = photo;
      }
      completedMigrations['marina_photo_version'] = 1;
    }
    if (await _prefs.getInt('rafael_photo_version') != 1) {
      final rafael = userById('u-educador');
      final photo = DemoContent.userPhotos['u-educador'];
      if (rafael != null && photo != null) {
        rafael.photo = photo;
      }
      completedMigrations['rafael_photo_version'] = 1;
    }
    if (await _prefs.getInt('passeio_seguro_photo_version') != 1) {
      final postIndex = posts.indexWhere(
        (post) => post.id == 'demo-cuidados-2',
      );
      if (postIndex >= 0) {
        final post = posts[postIndex];
        posts[postIndex] = PetPost(
          id: post.id,
          authorId: post.authorId,
          text: post.text,
          photo: 'assets/demo/community/passeio_seguro.png',
          time: post.time,
          likes: post.likes,
          comments: post.comments,
          isPetGallery: post.isPetGallery,
          communityCategory: post.communityCategory,
        );
      }
      completedMigrations['passeio_seguro_photo_version'] = 1;
    }
    if (await _prefs.getInt('sphynx_pet_version') != 1) {
      final sphynx = _firstOrNull(pets, (pet) => pet.id == 'p2');
      if (sphynx != null) {
        sphynx.breed = 'Sphynx';
        sphynx.description = 'Gato sem pelos, com pele rosada e enrugada, orelhas grandes e olhos claros. Encontrado próximo à orla, muito manso e aparenta estar bem cuidado.';
        sphynx.color = 'Rosa claro, sem pelos';
        sphynx.photo = 'assets/demo/pets/gato_sphynx.png';
      }
      completedMigrations['sphynx_pet_version'] = 1;
    }
    if (await _prefs.getInt('ana_clara_profile_version') != 2) {
      final ana = userById('u-demo');
      if (ana != null) {
        ana.name = 'Ana Clara';
        ana.photo = 'assets/demo/community/anca_clara.jpg';
      }
      completedMigrations['ana_clara_profile_version'] = 2;
    }
    if (await _prefs.getInt('pingo_location_species_version') != 1) {
      final pingo = _firstOrNull(
        pets,
        (pet) => pet.id == 'demo-pingo-rua-da-areia',
      );
      if (pingo != null) {
        pingo.species = 'Jabuti';
        pingo.breed = 'Jabuti-piranga';
        pingo.description =
            'Anúncio demonstrativo. Pingo é um jabuti de casco escuro, '
            'com manchas claras e marcas alaranjadas na cabeça e nas patas. '
            'Último local visto: Rua da Areia, no Centro de João Pessoa.';
        pingo.city = 'João Pessoa/PB — Centro';
        pingo.lastSeen = 'Rua da Areia, Centro';
        pingo.color = 'Casco escuro, manchas claras e marcas alaranjadas';
        pingo.size = 'Médio';
        pingo.sex = 'Não informado';
        pingo.age = 'Não informada';
        pingo.collar = 'Sem identificação';
        pingo.latitude = -7.1154511;
        pingo.longitude = -34.8871166;
      }
      completedMigrations['pingo_location_species_version'] = 1;
    }
    if (await _prefs.getInt('juliana_rafael_photo_version') != 1) {
      for (final entry in <String, String>{
        'u-juliana': 'assets/demo/community/juliana_rocha.jpg',
        'u-rafael': 'assets/demo/community/rafael_mendes.jpg',
      }.entries) {
        final user = userById(entry.key);
        if (user != null) {
          user.photo = entry.value;
        }
      }
      completedMigrations['juliana_rafael_photo_version'] = 1;
    }
    if (await _prefs.getInt('professional_profiles_version') != 1) {
      for (final entry in communityProfiles.entries) {
        final user = userById(entry.key);
        if (user == null) continue;
        user.name = entry.value.name;
        user.bio =
            '${entry.value.role}. ${entry.value.description} Perfil demonstrativo.';
        user.photo = entry.value.image;
      }
      for (var index = 0; index < posts.length; index++) {
        final post = posts[index];
        if (!post.id.startsWith('demo-')) continue;
        final profile = communityProfiles[post.authorId];
        if (profile == null) continue;
        posts[index] = PetPost(
          id: post.id,
          authorId: post.authorId,
          text: post.id == 'demo-campanha'
              ? 'CAMPANHA DEMONSTRATIVA\nCuidar começa com planejamento: Juliana Rocha e o grupo Patas de Jampa organizam uma ação fictícia de castração em Mangabeira e Valentina. Conheça as etapas de mobilização, triagem e acompanhamento. Não há inscrições ou atendimentos reais.'
              : post.text,
          photo: post.photo ?? profile.image,
          time: post.time,
          likes: post.likes,
          comments: post.comments,
          isPetGallery: post.isPetGallery,
          communityCategory: post.communityCategory,
        );
      }
      completedMigrations['professional_profiles_version'] = 1;
    }
    if (await _prefs.getInt('community_profile_photos_version') != 1) {
      for (final entry in communityProfiles.entries) {
        final user = userById(entry.key);
        if (user == null) continue;
        if (user.photo == null || user.photo!.startsWith('assets/demo/pets/')) {
          user.photo = entry.value.image;
        }
      }
      completedMigrations['community_profile_photos_version'] = 1;
    }
    if (await _prefs.getInt('ana_clara_pets_restore_version') != 1) {
      _restoreAnaClaraPets();
      completedMigrations['ana_clara_pets_restore_version'] = 1;
    }
    if (userById(currentUserId) == null) currentUserId = null;
    if (await _prefs.getInt('pet_gallery_migration') != 1) {
      for (var index = 0; index < posts.length; index++) {
        final post = posts[index];
        if (post.id == 'demo-encontro') {
          posts[index] = PetPost(
            id: post.id,
            authorId: post.authorId,
            text:
                'ENCONTRADO • História fictícia\nPiu foi encontrado no Bessa.',
            photo: post.photo,
            time: post.time,
            likes: post.likes,
            comments: post.comments,
            isPetGallery: post.isPetGallery,
            communityCategory: post.communityCategory,
          );
        }
      }
      for (final pet in pets) {
        if (pet.status == PetStatus.reunited) pet.status = PetStatus.found;
      }
      final demoIds = {
        ...DemoContent.initialUsers().map((u) => u.id),
        ...DemoContent.additionalUsers().map((u) => u.id),
      };
      for (final user in users) {
        if (demoIds.contains(user.id) &&
            (user.photo == null ||
                user.photo!.startsWith('assets/demo/pets/'))) {
          user.photo = 'assets/demo/community/protetores.png';
        }
      }
      for (final entry in <String, String>{
        'u-demo': 'thor.png',
        'u-carlos': 'piu.png',
        'u-marina': 'mel.png',
      }.entries) {
        if (posts.any((post) => post.id == 'gallery-${entry.key}')) continue;
        posts.add(
          PetPost(
            id: 'gallery-${entry.key}',
            authorId: entry.key,
            text: 'Um pouco da nossa rotina em João Pessoa 🐾',
            photo: 'assets/demo/pets/${entry.value}',
            time: DateTime.now().millisecondsSinceEpoch,
            isPetGallery: true,
          ),
        );
      }
      completedMigrations['pet_gallery_migration'] = 1;
    }
    if (savedFollowing == null) _initializeFollowing();
    await _save(includeSession: true);
    for (final migration in completedMigrations.entries) {
      await _prefs.setInt(migration.key, migration.value);
    }
    await localSync._restore();
    notifyListeners();
  }

  bool _upgradePrototypeData() {
    var changed = false;

    void ensureUser(PetUser user) {
      if (userById(user.id) == null) {
        users.add(user);
        changed = true;
      }
    }

    for (final user in DemoContent.additionalUsers()) {
      ensureUser(user);
    }

    for (final entry in DemoContent.userPhotos.entries) {
      final user = userById(entry.key);
      if (user != null && user.photo == null) {
        user.photo = entry.value;
        changed = true;
      }
    }

    for (final entry in DemoContent.petPhotos.entries) {
      final pet = _firstOrNull(pets, (item) => item.id == entry.key);
      if (pet != null && pet.photo == null) {
        pet.photo = entry.value;
        changed = true;
      }
    }

    final now = DateTime.now().millisecondsSinceEpoch;

    for (final pet in DemoContent.additionalPets(now)) {
      if (pets.every((existing) => existing.id != pet.id)) {
        pets.add(pet);
        changed = true;
      }
    }

    void completeDemoPet(DemoPetCompletion data) {
      final pet = _firstOrNull(pets, (item) => item.id == data.id);
      if (pet == null) return;
      if (pet.color.isEmpty) {
        pet.color = data.color;
        changed = true;
      }
      if (pet.size.isEmpty) {
        pet.size = data.size;
        changed = true;
      }
      if (pet.sex.isEmpty) {
        pet.sex = data.sex;
        changed = true;
      }
      if (pet.age.isEmpty) {
        pet.age = data.age;
        changed = true;
      }
      if (pet.collar.isEmpty) {
        pet.collar = data.collar;
        changed = true;
      }
      if (pet.eventTime == null) {
        pet.eventTime = now - data.eventHoursAgo * demoHour;
        changed = true;
      }
      if (pet.latitude == null || pet.longitude == null) {
        pet.latitude = data.latitude;
        pet.longitude = data.longitude;
        changed = true;
      }
    }

    for (final data in DemoContent.petCompletions) {
      completeDemoPet(data);
    }

    void ensureSighting(DemoSightingEntry entry) {
      final pet = _firstOrNull(pets, (item) => item.id == entry.petId);
      if (pet == null) return;
      final existing = _firstOrNull(
        pet.sightings,
        (item) => item.id == entry.sighting.id,
      );
      if (existing != null) {
        if ((existing.latitude == null || existing.longitude == null) &&
            entry.sighting.latitude != null &&
            entry.sighting.longitude != null) {
          existing.latitude = entry.sighting.latitude;
          existing.longitude = entry.sighting.longitude;
          changed = true;
        }
        return;
      }
      pet.sightings.add(entry.sighting);
      changed = true;
    }

    for (final entry in DemoContent.sightings(now)) {
      ensureSighting(entry);
    }

    for (final post in DemoContent.additionalPosts(now)) {
      if (posts.every((item) => item.id != post.id)) {
        posts.insert(0, post);
        changed = true;
      }
    }

    return changed;
  }

  bool _restoreAnaClaraPets() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final demoPets = [
      DemoContent.presentationPet(now),
      ...DemoContent.initialPets(now),
      ...DemoContent.additionalPets(now),
    ].where((pet) => pet.ownerId == 'u-demo');
    var changed = false;
    for (final pet in demoPets) {
      if (pets.any((existing) => existing.id == pet.id)) continue;
      pets.add(pet);
      changed = true;
    }
    return changed;
  }

  bool _migrateDemoContent() {
    final now = DateTime.now().millisecondsSinceEpoch;
    var changed = false;

    for (final source in [
      ...DemoContent.initialUsers(),
      ...DemoContent.additionalUsers(),
    ]) {
      final target = userById(source.id);
      if (target == null) continue;
      target.name = source.name;
      target.city = source.city;
      target.bio = source.bio;
      target.photo = source.photo ?? DemoContent.userPhotos[source.id];
      changed = true;
    }

    for (final source in DemoContent.initialPets(now)) {
      final target = _firstOrNull(pets, (pet) => pet.id == source.id);
      if (target == null) continue;
      target.name = source.name;
      target.species = source.species;
      target.breed = source.breed;
      target.description = source.description;
      target.city = source.city;
      target.lastSeen = source.lastSeen;
      target.phone = source.phone;
      target.status = source.status;
      target.photo = DemoContent.petPhotos[source.id];
      changed = true;
    }

    for (final data in DemoContent.petCompletions) {
      final pet = _firstOrNull(pets, (item) => item.id == data.id);
      if (pet == null) continue;
      pet.color = data.color;
      pet.size = data.size;
      pet.sex = data.sex;
      pet.age = data.age;
      pet.collar = data.collar;
      pet.eventTime = now - data.eventHoursAgo * demoHour;
      pet.latitude = data.latitude;
      pet.longitude = data.longitude;
      changed = true;
    }

    final demoSightings = DemoContent.sightings(now);
    final demoSightingIds = demoSightings
        .map((entry) => entry.sighting.id)
        .toSet();
    for (final pet in pets) {
      pet.sightings.removeWhere(
        (sighting) => demoSightingIds.contains(sighting.id),
      );
    }
    for (final entry in demoSightings) {
      final pet = _firstOrNull(pets, (item) => item.id == entry.petId);
      if (pet != null) pet.sightings.add(entry.sighting);
    }

    final demoPosts = [
      ...DemoContent.additionalPosts(now),
      ...DemoContent.initialPosts(now),
    ];
    final demoPostIds = demoPosts.map((post) => post.id).toSet();
    posts.removeWhere((post) => demoPostIds.contains(post.id));
    posts.insertAll(0, demoPosts);
    return changed || demoPosts.isNotEmpty || demoSightings.isNotEmpty;
  }

  Future<void> _importLegacyData() async {
    final Map<String, dynamic>? data;
    try {
      data = await _legacyChannel.invokeMapMethod<String, dynamic>(
        'readLegacyData',
      );
    } on MissingPluginException {
      return;
    }
    if (data == null || data['users'] == null) return;
    _readList(
      data['users'] as String,
      (json) => users.add(PetUser.fromJson(json)),
    );
    _readList(
      data['pets'] as String? ?? '[]',
      (json) => pets.add(Pet.fromJson(json)),
    );
    _readList(
      data['posts'] as String? ?? '[]',
      (json) => posts.add(PetPost.fromJson(json)),
    );
    final session = data['session'] as String?;
    currentUserId = session?.isNotEmpty == true ? session : null;
  }

  void _readList(String value, void Function(Map<String, dynamic>) add) {
    final decoded = jsonDecode(value) as List;
    for (final item in decoded) {
      add(Map<String, dynamic>.from(item as Map));
    }
  }

  void _readUserRelations(String? value, Map<String, Set<String>> relations) {
    if (value == null || value.isEmpty) return;
    final decoded = Map<String, dynamic>.from(jsonDecode(value) as Map);
    for (final entry in decoded.entries) {
      relations[entry.key] = (entry.value as List)
          .map((item) => item.toString())
          .toSet();
    }
  }

  void _initializeFollowing() {
    for (final user in users) {
      final following = followingByUser.putIfAbsent(user.id, () => <String>{});
      following.addAll(
        users.where((other) => user.id != other.id).map((other) => other.id),
      );
    }
  }

  void _followNewUser(String newUserId) {
    final following = followingByUser.putIfAbsent(newUserId, () => <String>{});
    for (final other in users) {
      if (other.id == newUserId) continue;
      following.add(other.id);
      followingByUser.putIfAbsent(other.id, () => <String>{}).add(newUserId);
    }
  }

  Future<void> _save({bool includeSession = false}) => _enqueueWrite(() async {
    final snapshot = <String, String>{
      'users': jsonEncode(users.map((user) => user.toJson()).toList()),
      'pets': jsonEncode(pets.map((pet) => pet.toJson()).toList()),
      'posts': jsonEncode(posts.map((post) => post.toJson()).toList()),
      'reports': jsonEncode(reports.map((report) => report.toJson()).toList()),
      'favorites': jsonEncode(
        favoritesByUser.map(
          (userId, petIds) => MapEntry(userId, petIds.toList()),
        ),
      ),
      'following': jsonEncode(
        followingByUser.map(
          (userId, userIds) => MapEntry(userId, userIds.toList()),
        ),
      ),
      if (includeSession) 'session': currentUserId ?? '',
    };
    for (final entry in snapshot.entries) {
      await _writeChanged(entry.key, entry.value);
    }
  });

  String _id() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(0x3fffffff)}';
  T? _firstOrNull<T>(Iterable<T> values, bool Function(T) test) {
    for (final value in values) {
      if (test(value)) return value;
    }
    return null;
  }

  Future<String?> register(
    String name,
    String email,
    String password,
    String city,
  ) async {
    final cleanEmail = email.trim().toLowerCase();
    if (name.trim().isEmpty) return 'Informe seu nome.';
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return 'Informe um e-mail válido.';
    }
    if (password.length < 4) {
      return 'A senha precisa ter pelo menos 4 caracteres.';
    }
    if (users.any((u) => u.email == cleanEmail)) {
      return 'Este e-mail já está cadastrado.';
    }
    final user = PetUser(
      id: _id(),
      name: name.trim(),
      email: cleanEmail,
      password: password,
      city: city.trim(),
    );
    final previousSession = currentUserId;
    users.add(user);
    currentUserId = user.id;
    _followNewUser(user.id);
    try {
      await _save(includeSession: true);
    } catch (_) {
      users.remove(user);
      currentUserId = previousSession;
      followingByUser.remove(user.id);
      for (final following in followingByUser.values) {
        following.remove(user.id);
      }
      rethrow;
    }
    notifyListeners();
    unawaited(localSync._restoreAndroidDebugPairing());
    return null;
  }

  Future<String?> login(String email, String password) async {
    final user = _firstOrNull(
      users,
      (u) => u.email.trim().toLowerCase() == email.trim().toLowerCase(),
    );
    if (user == null) return 'Nenhuma conta encontrada com este e-mail.';
    if (user.password != password) return 'Senha incorreta.';
    try {
      await _enqueueWrite(() => _writeChanged('session', user.id));
    } catch (_) {
      return 'Não foi possível abrir a sessão local. Tente novamente.';
    }
    currentUserId = user.id;
    notifyListeners();
    unawaited(localSync._restoreAndroidDebugPairing());
    return null;
  }

  Future<void> logout() async {
    await _enqueueWrite(() => _writeChanged('session', ''));
    currentUserId = null;
    notifyListeners();
  }

  Future<void> updateProfile(
    String name,
    String city,
    String bio,
    String? photo,
  ) async {
    final user = currentUser;
    if (user == null) return;
    if (name.trim().isNotEmpty) user.name = name.trim();
    user.city = city.trim();
    user.bio = bio.trim();
    user.photo = photo;
    await _save();
    notifyListeners();
  }

  Future<String> savePhoto(String sourcePath) async {
    final directory = await getApplicationDocumentsDirectory();
    final photos = Directory(
      '${directory.path}${Platform.pathSeparator}photos',
    );
    await photos.create(recursive: true);
    final destination = '${photos.path}${Platform.pathSeparator}${_id()}.jpg';
    await File(sourcePath).copy(destination);
    return destination;
  }

  Future<void> addPet(Pet pet) async {
    await _enqueueWrite(() async {
      await _writeChanged(
        'pets',
        jsonEncode([pet.toJson(), ...pets.map((saved) => saved.toJson())]),
      );
      pets.insert(0, pet);
    });
    notifyListeners();
  }

  Future<void> addSighting({
    required String petId,
    required String location,
    required String note,
    required int time,
    double? latitude,
    double? longitude,
  }) async {
    final pet = _firstOrNull(pets, (item) => item.id == petId);
    final authorId = currentUserId;
    if (pet == null || authorId == null || location.trim().isEmpty) return;
    pet.sightings.add(
      PetSighting(
        id: _id(),
        authorId: authorId,
        location: location.trim(),
        note: note.trim(),
        time: time,
        latitude: latitude,
        longitude: longitude,
      ),
    );
    await _save();
    notifyListeners();
  }

  Future<void> setPetStatus(String id, PetStatus status) async {
    final pet = _firstOrNull(pets, (p) => p.id == id);
    if (pet == null) return;
    pet.status = status;
    await _save();
    notifyListeners();
  }

  Future<void> deletePet(String id) async {
    pets.removeWhere((p) => p.id == id);
    reports.removeWhere((report) => report.petId == id);
    for (final favorites in favoritesByUser.values) {
      favorites.remove(id);
    }
    await _save();
    notifyListeners();
  }

  bool isFavorite(String petId) {
    final userId = currentUserId;
    return userId != null &&
        (favoritesByUser[userId]?.contains(petId) ?? false);
  }

  Future<void> toggleFollow(String userId) async {
    final me = currentUserId;
    if (me == null || me == userId || userById(userId) == null) return;
    final following = followingByUser.putIfAbsent(me, () => <String>{});
    if (!following.add(userId)) following.remove(userId);
    await _save();
    notifyListeners();
  }

  Future<void> toggleFavorite(String petId) async {
    final userId = currentUserId;
    if (userId == null || pets.every((pet) => pet.id != petId)) return;
    final favorites = favoritesByUser.putIfAbsent(userId, () => <String>{});
    if (!favorites.remove(petId)) {
      favorites.add(petId);
    }
    await _save();
    notifyListeners();
  }

  bool hasReported(String petId) {
    final userId = currentUserId;
    return userId != null &&
        reports.any(
          (report) => report.petId == petId && report.reporterId == userId,
        );
  }

  Future<bool> reportPet({
    required String petId,
    required String reason,
    required String details,
  }) async {
    final reporterId = currentUserId;
    final pet = _firstOrNull(pets, (item) => item.id == petId);
    if (reporterId == null ||
        pet == null ||
        pet.ownerId == reporterId ||
        reason.trim().isEmpty ||
        hasReported(petId)) {
      return false;
    }
    reports.add(
      PetReport(
        id: _id(),
        petId: petId,
        reporterId: reporterId,
        reason: reason.trim(),
        details: details.trim(),
        time: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await _save();
    notifyListeners();
    return true;
  }

  Future<bool> addPost(
    String text,
    String? photo, {
    bool isPetGallery = false,
    CommunityPostCategory communityCategory = CommunityPostCategory.news,
  }) async {
    final user = currentUser;
    if (user == null || text.trim().isEmpty) return false;
    final post = PetPost(
      isPetGallery: isPetGallery,
      communityCategory: isPetGallery ? null : communityCategory,
      id: _id(),
      authorId: user.id,
      text: text.trim(),
      photo: photo,
      time: DateTime.now().millisecondsSinceEpoch,
    );
    await _enqueueWrite(() async {
      await _writeChanged(
        'posts',
        jsonEncode([post.toJson(), ...posts.map((saved) => saved.toJson())]),
      );
      posts.insert(0, post);
    });
    notifyListeners();
    return true;
  }

  Future<void> deletePost(String id) async {
    posts.removeWhere((p) => p.id == id);
    await _save();
    notifyListeners();
  }

  Future<void> toggleLike(String postId) async {
    final post = _firstOrNull(posts, (p) => p.id == postId);
    final me = currentUserId;
    if (post == null || me == null) return;
    post.likes.contains(me) ? post.likes.remove(me) : post.likes.add(me);
    await _save();
    notifyListeners();
  }

  Future<void> addComment(String postId, String text) async {
    final post = _firstOrNull(posts, (p) => p.id == postId);
    final me = currentUserId;
    if (post == null || me == null || text.trim().isEmpty) return;
    post.comments.add(
      PetComment(
        id: _id(),
        authorId: me,
        text: text.trim(),
        time: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await _save();
    notifyListeners();
  }

  Future<void> deleteComment(String postId, String commentId) async {
    final post = _firstOrNull(posts, (p) => p.id == postId);
    final me = currentUserId;
    if (post == null || me == null) return;
    final index = post.comments.indexWhere(
      (comment) => comment.id == commentId && comment.authorId == me,
    );
    if (index < 0) return;
    post.comments.removeAt(index);
    await _save();
    notifyListeners();
  }

  void _seed() {
    final now = DateTime.now().millisecondsSinceEpoch;
    users.addAll(DemoContent.initialUsers());
    pets.addAll(
      [
        DemoContent.presentationPet(now),
        ...DemoContent.initialPets(now),
      ].where((pet) => pets.every((saved) => saved.id != pet.id)),
    );
    posts.addAll(
      [
        ...DemoContent.presentationGallery(now),
        ...DemoContent.initialPosts(now),
      ].where((post) => posts.every((saved) => saved.id != post.id)),
    );
  }
}
