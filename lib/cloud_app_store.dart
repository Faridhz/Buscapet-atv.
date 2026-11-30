part of 'app_store.dart';

/// The online edition has its own accounts and never reads local account data.
class CloudAppStore extends AppStore {
  CloudAppStore._(this._auth, this._db);

  static const enabled = bool.fromEnvironment('BUSCAPET_ONLINE');
  static const emulator = bool.fromEnvironment('BUSCAPET_FIREBASE_EMULATOR');
  static const _pageSize = 100;
  static Future<FirebaseApp>? _firebase;

  static Future<CloudAppStore> create() async {
    if (!kIsWeb && defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError('A edição online roda na Web e no Android.');
    }
    final app = await (_firebase ??= _initialize().onError<Object>((
      error,
      stack,
    ) {
      _firebase = null;
      Error.throwWithStackTrace(error, stack);
    }));
    return CloudAppStore._(
      FirebaseAuth.instanceFor(app: app),
      FirebaseFirestore.instanceFor(app: app),
    );
  }

  static Future<FirebaseApp> _initialize() async {
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    const appId = String.fromEnvironment('FIREBASE_APP_ID');
    const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
    const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
    if (!emulator &&
        (projectId.isEmpty ||
            appId.isEmpty ||
            apiKey.isEmpty ||
            senderId.isEmpty ||
            (kIsWeb && authDomain.isEmpty))) {
      throw StateError('Configuração do Firebase incompleta.');
    }
    final app = await Firebase.initializeApp(
      name: 'buscapet-online',
      options: emulator
          ? FirebaseOptions(
              apiKey: 'fake-api-key',
              appId: kIsWeb
                  ? '1:1234567890:web:abcdef'
                  : '1:1234567890:android:abcdef',
              messagingSenderId: '1234567890',
              projectId: 'demo-buscapet',
            )
          : FirebaseOptions(
              apiKey: apiKey,
              appId: appId,
              messagingSenderId: senderId,
              projectId: projectId,
              authDomain: kIsWeb ? authDomain : null,
            ),
    );
    if (emulator) {
      await FirebaseAuth.instanceFor(app: app)
          .useAuthEmulator('127.0.0.1', 9099, automaticHostMapping: false);
      FirebaseFirestore.instanceFor(app: app)
          .useFirestoreEmulator('127.0.0.1', 8085, automaticHostMapping: false);
    }
    return app;
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  int _session = 0;
  bool _closed = false;
  bool _readFailed = false;

  @override
  bool get online => true;

  @override
  String? get onlineNotice => _readFailed
      ? 'A conexão com o buscaPET online falhou. Confira a internet.'
      : null;

  CollectionReference<Map<String, dynamic>> _collection(String name) =>
      _db.collection(name);

  DocumentReference<Map<String, dynamic>> _private(String uid) =>
      _collection('privateUsers').doc(uid);

  DocumentReference<Map<String, dynamic>> _content(
    String collection,
    String id,
  ) => _collection(collection).doc(id);

  String get _uid => currentUserId ?? (throw StateError('Entre novamente.'));

  @override
  Future<void> init() async {
    final session = await _auth.authStateChanges().first;
    if (session != null) await _openSession(session);
  }

  Future<void> _openSession(
    User account, {
    String? name,
    String city = '',
  }) async {
    await _stopListening();
    final generation = _session;
    final uid = account.uid;
    final ref = _content('profiles', uid);
    final fallback = <String, dynamic>{
      'id': uid,
      'name': name ?? account.displayName ?? 'Tutor',
      'city': city,
      'bio': '',
      'photo': '',
    };

    final snapshot = await ref.get();
    var data = snapshot.data();
    if (data == null) {
      await _db.runTransaction((tx) async {
        if (!(await tx.get(ref)).exists) tx.set(ref, fallback);
      });
      data = (await ref.get()).data() ?? fallback;
    }
    if (_closed || generation != _session) return;
    currentUserId = uid;
    users
      ..clear()
      ..add(_profile(data, account));
    _listen(_collection('profiles').limit(_pageSize).snapshots(), generation, (
      page,
    ) {
      final own = currentUser;
      users
        ..clear()
        ..addAll(page.docs.map((doc) => _profile(doc.data(), account)));
      if (own != null && userById(uid) == null) users.add(own);
    });
    _listen(ref.snapshots(), generation, (own) {
      if (!own.exists) return;
      final user = _profile(own.data()!, account);
      final index = users.indexWhere((other) => other.id == uid);
      if (index == -1) {
        users.add(user);
      } else {
        users[index] = user;
      }
    });
    _listen(
      _collection('pets')
          .orderBy('time', descending: true)
          .limit(_pageSize)
          .snapshots(),
      generation,
      (page) => pets
        ..clear()
        ..addAll(page.docs.map((doc) => Pet.fromJson(doc.data()))),
    );
    _listen(
      _collection('posts')
          .orderBy('time', descending: true)
          .limit(_pageSize)
          .snapshots(),
      generation,
      (page) => posts
        ..clear()
        ..addAll(page.docs.map((doc) => PetPost.fromJson(doc.data()))),
    );
    _listen(_private(uid).snapshots(), generation, (doc) {
      final data = doc.data();
      favoritesByUser[uid] = (data?['favorites'] as List? ?? [])
          .whereType<String>()
          .toSet();
    });
    _listen(_collection('following').limit(_pageSize).snapshots(), generation, (
      page,
    ) {
      final own = followingByUser[uid];
      followingByUser.clear();
      for (final doc in page.docs) {
        followingByUser[doc.id] = (doc.data()['following'] as List)
            .whereType<String>()
            .toSet();
      }
      if (own != null) followingByUser.putIfAbsent(uid, () => own);
    });
    _listen(_content('following', uid).snapshots(), generation, (doc) {
      followingByUser[uid] = (doc.data()?['following'] as List? ?? [])
          .whereType<String>()
          .toSet();
    });
    _listen(
      _private(uid).collection('reports').limit(200).snapshots(),
      generation,
      (page) => reports
        ..clear()
        ..addAll(page.docs.map((doc) => PetReport.fromJson(doc.data()))),
    );
    notifyListeners();
  }

  PetUser _profile(Map<String, dynamic> data, User account) =>
      PetUser.fromJson({
        ...data,
        'email': data['id'] == account.uid ? account.email ?? '' : '',
        'password': '',
      });

  void _listen<T>(Stream<T> stream, int generation, void Function(T) apply) {
    _subscriptions.add(
      stream.listen(
        (value) {
          if (_closed || _session != generation) return;
          try {
            apply(value);
          } catch (_) {
            _readFailed = true;
          }
          notifyListeners();
        },
        onError: (Object _) {
          if (_closed || _session != generation) return;
          _readFailed = true;
          notifyListeners();
        },
      ),
    );
  }

  Future<void> _stopListening() async {
    _session++;
    final stale = List.of(_subscriptions);
    _subscriptions.clear();
    await Future.wait(stale.map((subscription) => subscription.cancel()));
  }

  @override
  void dispose() {
    _closed = true;
    unawaited(_stopListening());
    super.dispose();
  }

  @override
  Future<String?> register(
    String name,
    String email,
    String password,
    String city,
  ) async {
    final display = name.trim();
    if (display.isEmpty || display.length > 100) {
      return 'Informe um nome com até 100 caracteres.';
    }
    if (city.trim().length > 100) {
      return 'Informe uma cidade com até 100 caracteres.';
    }
    if (password.length < 8) return 'Use pelo menos 8 caracteres na senha.';
    try {
      final credentials = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credentials.user!.updateDisplayName(display);
      await _openSession(credentials.user!, name: display, city: city.trim());
      return null;
    } on FirebaseAuthException catch (error) {
      return _authError(error);
    } on FirebaseException {
      return 'A conta pode ter sido criada. Tente entrar com o mesmo e-mail.';
    }
  }

  @override
  Future<String?> login(String email, String password) async {
    try {
      final credentials = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _openSession(credentials.user!);
      return null;
    } on FirebaseAuthException catch (error) {
      return _authError(error);
    } on FirebaseException {
      return 'Não foi possível carregar os dados online. Tente novamente.';
    }
  }

  @override
  Future<String?> resetOnlinePassword(String email) async {
    if (!email.trim().contains('@')) {
      return 'Informe seu e-mail para recuperar a senha.';
    }
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (error) {
      return error.code == 'user-not-found' ? null : _authError(error);
    }
  }

  String _authError(FirebaseAuthException error) => switch (error.code) {
    'invalid-email' => 'Informe um e-mail válido.',
    'email-already-in-use' => 'Já existe uma conta com este e-mail.',
    'weak-password' => 'Use uma senha mais forte.',
    'network-request-failed' =>
      'Confira a conexão com a internet e tente novamente.',
    'too-many-requests' =>
      'Muitas tentativas. Aguarde um pouco e tente novamente.',
    _ => 'Não foi possível entrar. Confira seu e-mail e sua senha.',
  };

  @override
  Future<void> logout() async {
    await _auth.signOut();
    await _stopListening();
    currentUserId = null;
    _readFailed = false;
    users.clear();
    pets.clear();
    posts.clear();
    reports.clear();
    favoritesByUser.clear();
    followingByUser.clear();
    if (!_closed) notifyListeners();
  }

  @override
  Future<void> updateProfile(
    String name,
    String city,
    String bio,
    String? photo,
  ) async {
    final account = _auth.currentUser;
    if (account == null) return;
    final uid = _uid;
    final data = <String, dynamic>{
      'id': uid,
      'name': name.trim().isEmpty ? currentUser!.name : name.trim(),
      'city': city.trim(),
      'bio': bio.trim(),
      'photo': await _photo(photo),
    };
    await _db.runTransaction(
      (tx) async => tx.set(_content('profiles', uid), data),
    );
  }

  @override
  Future<void> addPet(Pet pet) async {
    final uid = _uid;
    final data = pet.toJson()
      ..['ownerId'] = uid
      ..['sightings'] = []
      ..['photo'] = await _photo(pet.photo);
    await _db.runTransaction(
      (tx) async => tx.set(_content('pets', pet.id), data),
    );
  }

  @override
  Future<void> setPetStatus(String id, PetStatus status) => _db.runTransaction(
    (tx) async => tx.update(_content('pets', id), {'status': status.name}),
  );

  @override
  Future<void> deletePet(String id) =>
      _db.runTransaction((tx) async => tx.delete(_content('pets', id)));

  @override
  Future<void> addSighting({
    required String petId,
    required String location,
    required String note,
    required int time,
    double? latitude,
    double? longitude,
  }) async {
    if (location.trim().isEmpty) return;
    final entry = PetSighting(
      id: _id(),
      authorId: _uid,
      location: location.trim(),
      note: note.trim(),
      time: time,
      latitude: latitude,
      longitude: longitude,
    ).toJson();
    await _db.runTransaction(
      (tx) async => tx.update(_content('pets', petId), {
        'sightings': FieldValue.arrayUnion([entry]),
      }),
    );
  }

  @override
  Future<bool> reportPet({
    required String petId,
    required String reason,
    required String details,
  }) async {
    final uid = _uid;
    if (reason.trim().isEmpty) return false;
    final ref = _private(uid).collection('reports').doc(petId);
    return _db.runTransaction((tx) async {
      if ((await tx.get(ref)).exists) return false;
      tx.set(
        ref,
        PetReport(
          id: petId,
          petId: petId,
          reporterId: uid,
          reason: reason.trim(),
          details: details.trim(),
          time: DateTime.now().millisecondsSinceEpoch,
        ).toJson(),
      );
      return true;
    });
  }

  @override
  Future<bool> addPost(
    String text,
    String? photo, {
    bool isPetGallery = false,
    CommunityPostCategory communityCategory = CommunityPostCategory.news,
  }) async {
    if (text.trim().isEmpty) return false;
    final post = PetPost(
      id: _id(),
      authorId: _uid,
      text: text.trim(),
      photo: await _photo(photo),
      time: DateTime.now().millisecondsSinceEpoch,
      isPetGallery: isPetGallery,
      communityCategory: isPetGallery ? null : communityCategory,
    );
    await _db.runTransaction(
      (tx) async => tx.set(_content('posts', post.id), post.toJson()),
    );
    return true;
  }

  @override
  Future<void> deletePost(String id) =>
      _db.runTransaction((tx) async => tx.delete(_content('posts', id)));

  @override
  Future<void> addComment(String postId, String text) async {
    if (text.trim().isEmpty) return;
    final entry = PetComment(
      id: _id(),
      authorId: _uid,
      text: text.trim(),
      time: DateTime.now().millisecondsSinceEpoch,
    ).toJson();
    await _db.runTransaction(
      (tx) async => tx.update(_content('posts', postId), {
        'comments': FieldValue.arrayUnion([entry]),
      }),
    );
  }

  @override
  Future<void> deleteComment(String postId, String commentId) async {
    await _db.runTransaction((tx) async {
      final ref = _content('posts', postId);
      final snapshot = await tx.get(ref);
      final comments = (snapshot.data()?['comments'] as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      final index = comments.indexWhere(
        (comment) => comment['id'] == commentId && comment['authorId'] == _uid,
      );
      if (index < 0) return;
      comments.removeAt(index);
      tx.update(ref, {'comments': comments});
    });
  }

  @override
  Future<void> toggleLike(String postId) =>
      _toggle(_content('posts', postId), 'likes', _uid);

  @override
  Future<void> toggleFavorite(String petId) =>
      _toggle(_private(_uid), 'favorites', petId);

  @override
  Future<void> toggleFollow(String userId) async {
    final uid = _uid;
    if (userId != uid) {
      await _toggle(_content('following', uid), 'following', userId);
    }
  }

  Future<void> _toggle(
    DocumentReference<Map<String, dynamic>> ref,
    String field,
    String value,
  ) => _db.runTransaction((tx) async {
    final data = (await tx.get(ref)).data();
    final values = (data?[field] as List? ?? []).whereType<String>().toSet();
    if (!values.remove(value)) values.add(value);
    tx.set(ref, {field: values.toList()}, SetOptions(merge: true));
  });

  @override
  Future<String> savePhoto(String sourcePath) async =>
      _compactPhoto(await File(sourcePath).readAsBytes());

  Future<String> _photo(String? photo) async {
    if (photo == null || photo.isEmpty) return '';
    final data = Uri.parse(photo).data;
    if (data == null || !data.mimeType.startsWith('image/')) {
      throw const FormatException('Escolha uma imagem do dispositivo.');
    }
    return _compactPhoto(data.contentAsBytes());
  }

  static String _compactPhoto(Uint8List bytes) {
    if (bytes.length > 12 * 1024 * 1024) {
      throw const FormatException('Foto muito grande.');
    }
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const FormatException('Foto em formato inválido.');
    }
    final oriented = img.bakeOrientation(decoded);
    final longestSide = max(oriented.width, oriented.height);
    final resized = longestSide <= 1000
        ? oriented
        : img.copyResize(
            oriented,
            width: max(1, oriented.width * 1000 ~/ longestSide),
            height: max(1, oriented.height * 1000 ~/ longestSide),
          );
    final clean = img.Image(
      width: resized.width,
      height: resized.height,
      numChannels: 3,
    );
    img.compositeImage(clean, resized);
    for (final quality in [78, 62, 46, 25]) {
      final jpeg = img.encodeJpg(clean, quality: quality);
      final encoded = 'data:image/jpeg;base64,${base64Encode(jpeg)}';
      if (encoded.length <= 300000) return encoded;
    }
    throw const FormatException('Use uma foto menor.');
  }
}
