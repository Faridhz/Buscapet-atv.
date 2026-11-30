part of 'app_store.dart';

class LocalProfileSync {
  LocalProfileSync._(this._store, this._client);

  static final _endpoint = Uri.parse('http://127.0.0.1:8091/v1/sync');
  static const _owner = '@buscapet:owner';
  final AppStore _store;
  http.Client? _client;
  final Map<String, String> _portablePhotos = {};
  Timer? _timer;
  String? _code;
  String? _pairedAccount;
  bool _busy = false;
  bool _disposed = false;
  String _status = 'Desconectada';

  bool get available =>
      !_store.online &&
      (kIsWeb || defaultTargetPlatform == TargetPlatform.android);
  bool get configured =>
      _code != null &&
      _pairedAccount != null &&
      _pairedAccount == _store.currentUserId;
  String get status => configured ? _status : 'Desconectada';

  Future<void> _restore() async {
    if (!available) return;
    _code = await _store._prefs.getString('local_sync_code');
    _pairedAccount = await _store._prefs.getString('local_sync_account');
    if (await _restoreAndroidDebugPairing()) return;
    if (_code != null) {
      _start();
      unawaited(sync());
    }
  }

  // A developer can provision an Android emulator over ADB. The local
  // session must already match the nominated account. Release ignores this.
  Future<bool> _restoreAndroidDebugPairing() async {
    if (kIsWeb ||
        !kDebugMode ||
        !Platform.isAndroid ||
        _disposed ||
        _store.currentUser == null) {
      return false;
    }
    try {
      final support = await getApplicationSupportDirectory();
      final file = File.fromUri(
        support.uri.resolve('buscapet-emulator-pair.json'),
      );
      if (!await file.exists() || await file.length() > 2048) return false;
      final config =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final current = _store.currentUser?.email.trim().toLowerCase();
      if (current == null || current != config['account']) return false;
      final code = config['code'] as String;
      if (!await connect(code)) return false;
      await file.delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> connect(String code) async {
    final cleanCode = code.trim();
    final account = _store.currentUserId;
    if (account == null ||
        !RegExp(r'^[A-Za-z0-9_-]{32}$').hasMatch(cleanCode)) {
      return false;
    }
    await _store._prefs.setString('local_sync_account', account);
    await _store._prefs.setString('local_sync_code', cleanCode);
    _pairedAccount = account;
    _code = cleanCode;
    _start();
    await sync();
    return true;
  }

  Future<void> disconnect() async {
    await _store._prefs.remove('local_sync_code');
    await _store._prefs.remove('local_sync_account');
    _timer?.cancel();
    _code = null;
    _pairedAccount = null;
    _setStatus('Desconectada');
  }

  void _start() {
    _timer?.cancel();
    _setStatus('Conectando ao computador…');
    _timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(sync()),
    );
  }

  void _dispose() {
    _disposed = true;
    _timer?.cancel();
    _client?.close();
  }

  void _setStatus(String value) {
    if (_disposed || value == _status) return;
    _status = value;
    _store._syncChanged();
  }

  Future<void> sync() async {
    final user = _store.currentUser;
    final code = _code;
    if (_disposed ||
        _busy ||
        code == null ||
        user == null ||
        _pairedAccount != user.id) {
      return;
    }
    _busy = true;
    try {
      final email = user.email.trim().toLowerCase();
      final cacheKey = 'local_sync_${syncFingerprint([email, code])}';
      final cache = jsonDecode(
        await _store._prefs.getString(cacheKey) ?? '{}',
      ) as Map<String, dynamic>;
      final baseline =
          (cache['baseline'] as Map?)?.cast<String, String>() ?? {};
      final records = await _capture(user);
      final fingerprints = syncFingerprints(records);
      final changes = <String, Object?>{
        for (final entry in records.entries)
          if (fingerprints[entry.key] != baseline[entry.key])
            entry.key: entry.value,
        for (final key in baseline.keys)
          if (!records.containsKey(key)) key: null,
      };
      final response = await (_client ??= http.Client())
          .post(
            _endpoint,
            headers: {
              'content-type': 'application/json',
              'x-buscapet-code': code,
            },
            body: jsonEncode({
              'account': email,
              'baseline': baseline,
              'changes': changes,
              'revision': cache['revision'],
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (_disposed || _code != code || _store.currentUserId != user.id) return;
      if (response.statusCode == 409) {
        _setStatus('Conflito entre versões. Seus dados locais foram mantidos.');
        return;
      }
      if (response.statusCode == 401) {
        _setStatus('Código incorreto. Confira o código do computador.');
        return;
      }
      if (response.statusCode == 204) {
        _setStatus('Sincronizada');
        return;
      }
      if (response.statusCode != 200) throw const FormatException();
      final payload = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
      final received = (payload['records'] as Map).cast<String, Object>();
      final nextBaseline = syncFingerprints(received);
      var applied = false;
      await _store._enqueueWrite(() async {
        if (_disposed || _code != code || _store.currentUserId != user.id) {
          return;
        }
        // An edit made during the HTTP request must be sent on the next poll.
        if (!mapEquals(syncFingerprints(await _capture(user)), fingerprints)) {
          return;
        }
        if (!mapEquals(fingerprints, nextBaseline)) {
          await _apply(user, received, records.keys);
        }
        await _store._prefs.setString(
          cacheKey,
          jsonEncode({
            'baseline': nextBaseline,
            'revision': payload['revision'],
          }),
        );
        applied = true;
      });
      if (applied && !_disposed) {
        _status = 'Sincronizada';
        _store._syncChanged();
      }
    } catch (_) {
      _setStatus('Sincronização pendente. Tentando novamente.');
    } finally {
      _busy = false;
    }
  }

  Future<Map<String, Object>> _capture(PetUser user) async {
    final records = <String, Object>{
      'profile:name': user.name,
      'profile:bio': user.bio,
      'profile:city': user.city,
      'profile:photo': user.photo ?? '',
      for (final pet in _store.pets)
        if (pet.ownerId == user.id)
          'pet:${pet.id}': _mapOwner(pet.toJson(), user.id, _owner),
      for (final post in _store.posts)
        if (post.authorId == user.id)
          'post:${post.id}': _mapOwner(post.toJson(), user.id, _owner),
      for (final petId in _store.favoritesByUser[user.id] ?? <String>{})
        'favorite:$petId': true,
    };
    records['profile:photo'] = await _portablePhoto(
      records['profile:photo'] as String,
    );
    for (final value in records.values.whereType<Map<String, dynamic>>()) {
      value['photo'] = await _portablePhoto((value['photo'] as String?) ?? '');
    }
    return records;
  }

  Future<String> _portablePhoto(String photo) async {
    if (photo.isEmpty ||
        photo.startsWith('assets/') ||
        photo.startsWith('data:image/')) {
      return photo;
    }
    if (kIsWeb) throw const FormatException();
    final cached = _portablePhotos[photo];
    if (cached != null) return cached;
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory.fromUri(base.uri.resolve('photos/'));
    final file = File(photo);
    final safePath = await file.resolveSymbolicLinks();
    final prefix =
        '${await dir.resolveSymbolicLinks()}${Platform.pathSeparator}';
    if (!safePath.startsWith(prefix) || await file.length() > 6 * 1024 * 1024) {
      throw const FormatException();
    }
    final portable =
        'data:image/jpeg;base64,${base64Encode(await file.readAsBytes())}';
    _portablePhotos[photo] = portable;
    return portable;
  }

  Map<String, dynamic> _mapOwner(
    Map<String, dynamic> input,
    String from,
    String to,
  ) => input.map((key, value) {
    if (key == 'ownerId' || key == 'authorId') {
      return MapEntry(key, value == from ? to : value);
    }
    if (key == 'likes') {
      return MapEntry(
        key,
        (value as List).map((id) => id == from ? to : id).toList(),
      );
    }
    if (key == 'comments' || key == 'sightings') {
      return MapEntry(
        key,
        (value as List)
            .map(
              (row) =>
                  _mapOwner((row as Map).cast<String, dynamic>(), from, to),
            )
            .toList(),
      );
    }
    return MapEntry(key, value);
  });

  Future<void> _apply(
    PetUser user,
    Map<String, Object> received,
    Iterable<String> localKeys,
  ) async {
    String? safePhoto(Object? value) {
      final photo = value as String?;
      if (photo == null ||
          photo.isEmpty ||
          photo.startsWith('data:image/') ||
          photo.startsWith('assets/')) {
        return photo;
      }
      throw const FormatException();
    }

    final original = _encodeCollections(
      _store.users,
      _store.pets,
      _store.posts,
      _store.favoritesByUser,
    );
    final pets = <Pet>[];
    final posts = <PetPost>[];
    final favorites = <String>{};
    for (final entry in received.entries) {
      if (entry.key.startsWith('pet:')) {
        final data = (entry.value as Map).cast<String, dynamic>();
        final pet = Pet.fromJson(
          _mapOwner(
            {...data, 'photo': safePhoto(data['photo'])},
            _owner,
            user.id,
          ),
        );
        if (pet.ownerId != user.id || entry.key != 'pet:${pet.id}') {
          throw const FormatException();
        }
        pets.add(pet);
      } else if (entry.key.startsWith('post:')) {
        final data = (entry.value as Map).cast<String, dynamic>();
        final post = PetPost.fromJson(
          _mapOwner(
            {...data, 'photo': safePhoto(data['photo'])},
            _owner,
            user.id,
          ),
        );
        if (post.authorId != user.id || entry.key != 'post:${post.id}') {
          throw const FormatException();
        }
        posts.add(post);
      } else if (entry.key.startsWith('favorite:')) {
        favorites.add(entry.key.substring('favorite:'.length));
      }
    }
    final updatedUser = PetUser.fromJson({
      ...user.toJson(),
      for (final field in ['name', 'city', 'bio', 'photo'])
        if (received.containsKey('profile:$field'))
          field: field == 'photo'
              ? safePhoto(received['profile:$field'])
              : received['profile:$field'],
    });
    final storedPets = [
      ..._store.pets.where(
        (pet) => pet.ownerId != user.id || !localKeys.contains('pet:${pet.id}'),
      ),
      ...pets,
    ]..sort((a, b) => b.time.compareTo(a.time));
    final storedPosts = [
      ..._store.posts.where(
        (post) =>
            post.authorId != user.id || !localKeys.contains('post:${post.id}'),
      ),
      ...posts,
    ]..sort((a, b) => b.time.compareTo(a.time));
    if (storedPets.map((pet) => pet.id).toSet().length != storedPets.length ||
        storedPosts.map((post) => post.id).toSet().length !=
            storedPosts.length) {
      throw const LocalSyncConflict();
    }
    final storedUsers = _store.users
        .map((row) => row.id == user.id ? updatedUser : row)
        .toList();
    final storedFavorites = {..._store.favoritesByUser, user.id: favorites};
    final fields = _encodeCollections(
      storedUsers,
      storedPets,
      storedPosts,
      storedFavorites,
    );
    try {
      for (final entry in fields.entries) {
        await _store._writeChanged(entry.key, entry.value);
      }
      if (_disposed ||
          _store.currentUserId != user.id ||
          !mapEquals(
            original,
            _encodeCollections(
              _store.users,
              _store.pets,
              _store.posts,
              _store.favoritesByUser,
            ),
          )) {
        throw const LocalSyncConflict();
      }
    } catch (_) {
      final local = _encodeCollections(
        _store.users,
        _store.pets,
        _store.posts,
        _store.favoritesByUser,
      );
      for (final entry in local.entries) {
        await _store._writeChanged(entry.key, entry.value);
      }
      rethrow;
    }
    // Other accounts and their items stay in the local store.
    _store.users[_store.users.indexOf(user)] = updatedUser;
    _store.pets
      ..clear()
      ..addAll(storedPets);
    _store.posts
      ..clear()
      ..addAll(storedPosts);
    _store.favoritesByUser[user.id] = favorites;
  }

  Map<String, String> _encodeCollections(
    List<PetUser> users,
    List<Pet> pets,
    List<PetPost> posts,
    Map<String, Set<String>> favorites,
  ) => {
    'users': jsonEncode(users.map((user) => user.toJson()).toList()),
    'pets': jsonEncode(pets.map((pet) => pet.toJson()).toList()),
    'posts': jsonEncode(posts.map((post) => post.toJson()).toList()),
    'favorites': jsonEncode(
      favorites.map((key, ids) => MapEntry(key, ids.toList())),
    ),
  };
}
