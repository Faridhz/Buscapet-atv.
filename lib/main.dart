import 'dart:io';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_store.dart';
import 'models.dart';
import 'animated_search_paw.dart';
import 'community_categories.dart';
import 'interaction_widgets.dart';
import 'community_profiles.dart';

part 'pet_detail_page.dart';
part 'map_widgets.dart';
part 'shared_widgets.dart';
part 'pet_gallery.dart';

const orange = Color(0xFFE8743B);
const orangeDark = Color(0xFFB9531F);
const teal = Color(0xFF1F7A8C);
const cream = Color(0xFFFFF8F2);
const statusLost = Color(0xFFD64545);
const statusFound = Color(0xFFD64545);
const statusReunited = Color(0xFFD64545);
const species = ['Cachorro', 'Gato', 'Ave', 'Jabuti', 'Outro'];

extension FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _AppStartup());
}

class _AppStartup extends StatefulWidget {
  const _AppStartup();

  @override
  State<_AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends State<_AppStartup> {
  AppStore? _store;
  late Future<AppStore> _startup = _load();

  Future<AppStore> _load() async {
    AppStore? store;
    try {
      store = CloudAppStore.enabled ? await CloudAppStore.create() : AppStore();
      final activeStore = store;
      await activeStore.init();
      if (mounted) {
        _store = activeStore;
      } else {
        activeStore.dispose();
      }
      return activeStore;
    } catch (error, stack) {
      store?.dispose();
      if (!CloudAppStore.enabled) {
        Error.throwWithStackTrace(error, stack);
      }

      // A temporary Firebase/configuration failure must not leave the app
      // unusable. The local store keeps the app open and can be synchronized
      // again when the online configuration becomes available.
      final localStore = AppStore();
      await localStore.init();
      if (mounted) {
        _store = localStore;
      } else {
        localStore.dispose();
      }
      return localStore;
    }
  }

  @override
  void dispose() {
    _store?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AppStore>(
    future: _startup,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          snapshot.hasData) {
        return BuscaPetApp(store: snapshot.data!);
      }
      return MaterialApp(
        title: 'buscaPET',
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: !snapshot.hasError
                ? const CircularProgressIndicator(
                    semanticsLabel: 'Carregando o buscaPET',
                  )
                : Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          CloudAppStore.enabled
                              ? 'Não foi possível abrir a edição online. Confira a configuração e a conexão.'
                              : 'Não foi possível abrir os dados salvos. Verifique o armazenamento e tente novamente.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => setState(() => _startup = _load()),
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      );
    },
  );
}

class BuscaPetApp extends StatelessWidget {
  const BuscaPetApp({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => MaterialApp(
      title: 'buscaPET',
      debugShowCheckedModeBanner: false,
      builder: (context, child) => kIsWeb
          ? ColoredBox(
              color: cream,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: child!,
                ),
              ),
            )
          : child!,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: orange,
          primary: orange,
          secondary: teal,
          surface: Colors.white,
          error: statusLost,
        ),
        scaffoldBackgroundColor: cream,
        iconButtonTheme: IconButtonThemeData(
          style: ButtonStyle(
            overlayColor: WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.hovered) ||
                      states.contains(WidgetState.focused)
                  ? Colors.black.withValues(alpha: .14)
                  : null,
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: ButtonStyle(
            animationDuration: const Duration(milliseconds: 200),
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.hovered)
                  ? Colors.black.withValues(alpha: .15)
                  : null,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: ButtonStyle(
            animationDuration: const Duration(milliseconds: 200),
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.hovered)
                  ? Colors.black.withValues(alpha: .10)
                  : null,
            ),
          ),
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: cream,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 17,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE8DDD3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: teal, width: 1.5),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 74,
          backgroundColor: Colors.white,
          elevation: 8,
          indicatorColor: const Color(0xFFFFE3D1),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              color: states.contains(WidgetState.selected)
                  ? orangeDark
                  : const Color(0xFF716761),
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
            ),
          ),
        ),
      ),
      home: store.currentUser == null
          ? AuthPage(store: store)
          : AppShell(store: store),
    ),
  );
}

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(0x3fffffff)}';

void openUserProfile(BuildContext context, AppStore store, String userId) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Perfil')),
        body: ProfilePage(
          store: store,
          userId: userId,
          onOpenPet: (petId) => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PetDetailPage(store: store, petId: petId),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<bool> _performStoreAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (_) {
    if (context.mounted) {
      showActionFeedback(
        context,
        'Não foi possível concluir a ação. Confira a conexão e tente novamente.',
      );
    }
    return false;
  }
}

Future<String?> choosePhoto(AppStore store) async {
  final picked = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1400,
    imageQuality: 85,
  );
  if (picked == null) return null;
  if (kIsWeb) {
    return 'data:image/jpeg;base64,${base64Encode(await picked.readAsBytes())}';
  }
  return store.savePhoto(picked.path);
}

bool isBundledPhoto(String? path) => path?.startsWith('assets/') == true;

Widget storedPhoto(
  String path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  Alignment alignment = Alignment.center,
  Widget? fallback,
}) {
  if (path.startsWith('data:image/')) {
    try {
      return Image.memory(
        base64Decode(path.substring(path.indexOf(',') + 1)),
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        errorBuilder: (_, _, _) => fallback ?? const SizedBox.shrink(),
      );
    } catch (_) {
      return fallback ?? const SizedBox.shrink();
    }
  }
  if (isBundledPhoto(path)) {
    return Image.asset(
      path,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      errorBuilder: (_, _, _) => fallback ?? const SizedBox.shrink(),
    );
  }
  if (kIsWeb) return fallback ?? const SizedBox.shrink();
  final file = File(path);
  if (!file.existsSync()) return fallback ?? const SizedBox.shrink();
  return Image.file(
    file,
    width: width,
    height: height,
    fit: fit,
    alignment: alignment,
    errorBuilder: (_, _, _) => fallback ?? const SizedBox.shrink(),
  );
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.store});
  final AppStore store;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final name = TextEditingController();
  final city = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool registerMode = false;
  bool busy = false;
  bool hidePassword = true;
  String? error;

  Future<void> submit({bool demo = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = registerMode && !demo
          ? await widget.store.register(
              name.text,
              email.text,
              password.text,
              city.text,
            )
          : await widget.store.login(
              demo ? 'demo@buscapet.com' : email.text,
              demo ? '123456' : password.text,
            );
      if (!mounted) return;
      setState(() {
        busy = false;
        error = result;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = widget.store.online
            ? 'Não foi possível conectar à conta online. Tente novamente.'
            : 'Não foi possível salvar ou ler os dados locais. Verifique o armazenamento do navegador e tente novamente.';
      });
    }
  }

  Future<void> _resetPassword() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.store.resetOnlinePassword(email.text);
      if (!mounted) return;
      setState(() => error = result);
      if (result == null) {
        showActionFeedback(
          context,
          'Se houver uma conta com este e-mail, enviaremos o link de recuperação.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Não foi possível solicitar a recuperação. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    city.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: cream)),
        Positioned(
          top: -110,
          right: -90,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: orange.withValues(alpha: .12),
            ),
          ),
        ),
        Positioned(
          bottom: -130,
          left: -120,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: teal.withValues(alpha: .10),
            ),
          ),
        ),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: BuscaPetBrand(
                        tagline: 'Cuidado que aproxima pets e famílias.',
                      ),
                    ),
                    if (!widget.store.online) ...[
                      const SizedBox(height: 18),
                      const LocalModeNotice(),
                    ],
                    const SizedBox(height: 28),
                    Card(
                      elevation: 0,
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                        side: const BorderSide(color: Color(0xFFF0E6DE)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              child: Column(
                                key: ValueKey(registerMode),
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    registerMode
                                        ? 'Crie sua conta'
                                        : 'Que bom ter você aqui',
                                    style: const TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF2C221E),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    registerMode
                                        ? 'Preencha seus dados para participar da comunidade.'
                                        : 'Entre para acompanhar e ajudar pets da sua região.',
                                    style: const TextStyle(
                                      height: 1.4,
                                      color: Color(0xFF766A62),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 22),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              child: Column(
                                children: [
                                  if (registerMode) ...[
                                    TextField(
                                      controller: name,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        labelText: 'Nome',
                                        prefixIcon: Icon(
                                          Icons.person_outline_rounded,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: city,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        labelText: 'Cidade',
                                        prefixIcon: Icon(
                                          Icons.location_on_outlined,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                  ],
                                  TextField(
                                    controller: email,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    decoration: const InputDecoration(
                                      labelText: 'E-mail',
                                      hintText: 'nome@exemplo.com',
                                      prefixIcon: Icon(
                                        Icons.mail_outline_rounded,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  TextField(
                                    controller: password,
                                    obscureText: hidePassword,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    decoration: InputDecoration(
                                      labelText: 'Senha',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline_rounded,
                                      ),
                                      suffixIcon: IconButton(
                                        tooltip: hidePassword
                                            ? 'Mostrar senha'
                                            : 'Ocultar senha',
                                        onPressed: () => setState(
                                          () => hidePassword = !hidePassword,
                                        ),
                                        icon: Icon(
                                          hidePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                    onSubmitted: (_) => submit(),
                                  ),
                                ],
                              ),
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 200),
                              child: error == null
                                  ? const SizedBox.shrink()
                                  : Container(
                                      margin: const EdgeInsets.only(top: 14),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: statusLost.withValues(
                                          alpha: .08,
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.error_outline_rounded,
                                            size: 19,
                                            color: statusLost,
                                          ),
                                          const SizedBox(width: 9),
                                          Expanded(
                                            child: Text(
                                              error ?? '',
                                              style: const TextStyle(
                                                color: statusLost,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: busy ? null : () => submit(),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(54),
                                backgroundColor: orange,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                child: busy
                                    ? const SizedBox(
                                        key: ValueKey('loading'),
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Row(
                                        key: const ValueKey('label'),
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            registerMode
                                                ? 'Criar conta'
                                                : 'Entrar',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          const Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            if (widget.store.online) ...[
                              const SizedBox(height: 12),
                              Text(
                                registerMode
                                    ? 'Ao publicar, outros membros poderão ver suas fotos e os dados do anúncio, incluindo o contato informado.'
                                    : 'Edição online. Use a mesma conta no Android e na Web.',
                                textAlign: TextAlign.center,
                              ),
                              if (!registerMode)
                                TextButton(
                                  onPressed: busy ? null : _resetPassword,
                                  child: const Text('Esqueci minha senha'),
                                ),
                            ],
                            if (!registerMode && !widget.store.online) ...[
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: busy
                                    ? null
                                    : () => submit(demo: true),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                  foregroundColor: teal,
                                  side: const BorderSide(
                                    color: Color(0xFFB9D6DB),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                icon: const Icon(Icons.explore_outlined),
                                label: const Text(
                                  'Explorar demonstração',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              registerMode = !registerMode;
                              error = null;
                            }),
                      child: Text.rich(
                        TextSpan(
                          text: registerMode
                              ? 'Já tem uma conta? '
                              : 'Ainda não tem uma conta? ',
                          children: [
                            TextSpan(
                              text: registerMode ? 'Entrar' : 'Cadastre-se',
                              style: const TextStyle(
                                color: teal,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF766A62)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.store});
  final AppStore store;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int tab = 0;
  final Set<int> visited = {0};
  @override
  Widget build(BuildContext context) {
    visited.add(tab);
    final pages = [
      MuralPage(
        store: widget.store,
        onOpenPet: openPet,
        onPublish: () => setState(() => tab = 2),
        onCommunity: () => setState(() => tab = 1),
      ),
      CommunityPage(store: widget.store),
      PublishPage(store: widget.store, onDone: () => setState(() => tab = 0)),
      ProfilePage(store: widget.store, onOpenPet: openPet),
    ];
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: List.generate(
          pages.length,
          (index) =>
              visited.contains(index) ? pages[index] : const SizedBox.shrink(),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() {
          visited.add(i);
          tab = i;
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Buscas',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Comunidade',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: 'Anunciar',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  void openPet(String id) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PetDetailPage(store: widget.store, petId: id),
    ),
  );
}

class MuralPage extends StatefulWidget {
  const MuralPage({
    super.key,
    required this.store,
    required this.onOpenPet,
    required this.onPublish,
    required this.onCommunity,
  });
  final AppStore store;
  final ValueChanged<String> onOpenPet;
  final VoidCallback onPublish;
  final VoidCallback onCommunity;
  @override
  State<MuralPage> createState() => _MuralPageState();
}

class _MuralPageState extends State<MuralPage> {
  final search = TextEditingController();
  String filter = 'TODOS';
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pets = widget.store.pets.where((pet) {
      final statusMatches = filter == 'TODOS' || pet.status.name == filter;
      final q = search.text.trim().toLowerCase();
      final textMatches =
          q.isEmpty ||
          [
            pet.name,
            pet.breed,
            pet.city,
            pet.species,
            pet.description,
            pet.lastSeen,
          ].any((v) => v.toLowerCase().contains(q));
      return statusMatches && textMatches;
    }).toList();
    return SafeArea(
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
        children: [
          Row(
            children: [
              const Expanded(child: BuscaPetBrand(compact: true)),
              IconButton.filledTonal(
                tooltip: 'Comunidade',
                onPressed: widget.onCommunity,
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFFFE8DB),
                  foregroundColor: orangeDark,
                ),
                icon: const Icon(Icons.groups_outlined),
              ),
            ],
          ),
          if (!widget.store.online) ...[
            const SizedBox(height: 12),
            const LocalModeNotice(),
          ],
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: teal,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: teal.withValues(alpha: .18),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Encontrou um pet?',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Ajude a reunir uma família.',
                        style: TextStyle(
                          color: Color(0xFFD9EEF1),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: widget.onPublish,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: teal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Anunciar',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: 'Buscar pets na sua região',
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpar busca',
                      onPressed: () {
                        search.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          if (pets.any(
            (pet) => pet.latitude != null && pet.longitude != null,
          )) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        PetsMapPage(pets: pets, onOpenPet: widget.onOpenPet),
                  ),
                ),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Ver no mapa'),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filter('TODOS', 'Todos'),
                _filter('lost', 'Desaparecidos'),
                _filter('found', 'Encontrados'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Precisam de ajuda',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2C221E),
                  ),
                ),
              ),
              Text(
                '${pets.length} ${pets.length == 1 ? 'anúncio' : 'anúncios'}',
                style: const TextStyle(
                  color: teal,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (pets.isEmpty)
            const EmptyState(
              emoji: '🔎',
              message: 'Nenhum animal encontrado com esses filtros.',
            )
          else
            ...pets.map(
              (pet) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: PetCard(
                  pet: pet,
                  isFavorite: widget.store.isFavorite(pet.id),
                  photoHeight: 260,
                  onFavorite: () async {
                    final saved = await _performStoreAction(
                      context,
                      () => widget.store.toggleFavorite(pet.id),
                    );
                    if (saved && context.mounted && !widget.store.online) {
                      showActionFeedback(
                        context,
                        widget.store.isFavorite(pet.id)
                            ? 'Animal salvo nos favoritos.'
                            : 'Animal removido dos favoritos.',
                      );
                    }
                  },
                  onTap: () => widget.onOpenPet(pet.id),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filter(String key, String label) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: FilterChip(
      label: Text(label),
      selected: filter == key,
      showCheckmark: false,
      selectedColor: orange,
      backgroundColor: Colors.white,
      side: BorderSide(color: filter == key ? orange : const Color(0xFFE8DDD3)),
      labelStyle: TextStyle(
        color: filter == key ? Colors.white : const Color(0xFF4E4540),
        fontWeight: FontWeight.w700,
      ),
      onSelected: (_) => setState(() => filter = key),
    ),
  );
}

class PublishPage extends StatefulWidget {
  const PublishPage({super.key, required this.store, required this.onDone});
  final AppStore store;
  final VoidCallback onDone;
  @override
  State<PublishPage> createState() => _PublishPageState();
}

class _PublishPageState extends State<PublishPage> {
  final name = TextEditingController();
  final breed = TextEditingController();
  final color = TextEditingController();
  final age = TextEditingController();
  final collar = TextEditingController();
  final city = TextEditingController();
  final lastSeen = TextEditingController();
  final description = TextEditingController();
  final phone = TextEditingController();
  bool lost = true;
  bool saving = false;
  bool choosingPhoto = false;
  String selectedSpecies = species.first;
  String selectedSize = 'Médio';
  String selectedSex = 'Não informado';
  DateTime? eventDateTime;
  LatLng? selectedLocation;
  String? photo;
  String? error;

  @override
  void initState() {
    super.initState();
    city.text = widget.store.currentUser?.city ?? '';
  }

  @override
  void dispose() {
    for (final c in [
      name,
      breed,
      color,
      age,
      collar,
      city,
      lastSeen,
      description,
      phone,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (saving || choosingPhoto) return;
    if (lost && name.text.trim().isEmpty) {
      setState(() => error = 'Informe o nome do pet.');
      return;
    }
    if (description.text.trim().isEmpty) {
      setState(() => error = 'Descreva o pet para ajudar na identificação.');
      return;
    }
    if (phone.text.replaceAll(RegExp(r'\D'), '').length < 8) {
      setState(() => error = 'Informe um telefone para contato.');
      return;
    }
    final owner = widget.store.currentUserId;
    if (owner == null) {
      setState(() => error = 'Faça login novamente.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.store.addPet(
        Pet(
          id: newId(),
          ownerId: owner,
          name: name.text.trim(),
          species: selectedSpecies,
          breed: breed.text.trim(),
          description: description.text.trim(),
          city: city.text.trim(),
          lastSeen: lastSeen.text.trim(),
          phone: phone.text.trim(),
          photo: photo,
          color: color.text.trim(),
          size: selectedSize,
          sex: selectedSex == 'Não informado' ? '' : selectedSex,
          age: age.text.trim(),
          collar: collar.text.trim(),
          eventTime: eventDateTime?.millisecondsSinceEpoch,
          latitude: selectedLocation?.latitude,
          longitude: selectedLocation?.longitude,
          status: lost ? PetStatus.lost : PetStatus.found,
          time: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Não foi possível salvar o anúncio. Tente novamente.';
        });
      }
      return;
    }
    if (!mounted) return;
    name.clear();
    breed.clear();
    color.clear();
    age.clear();
    collar.clear();
    lastSeen.clear();
    description.clear();
    phone.clear();
    setState(() {
      photo = null;
      eventDateTime = null;
      selectedLocation = null;
      selectedSize = 'Médio';
      selectedSex = 'Não informado';
      saving = false;
    });
    widget.onDone();
  }

  Future<void> _chooseAnnouncementPhoto() async {
    if (saving || choosingPhoto) return;
    setState(() {
      choosingPhoto = true;
      error = null;
    });
    try {
      final path = await choosePhoto(widget.store);
      if (path != null && mounted) setState(() => photo = path);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Não foi possível carregar a foto. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => choosingPhoto = false);
    }
  }

  Future<void> chooseEventDate() async {
    final now = DateTime.now();
    final current = eventDateTime ?? now;
    final selected = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: now.subtract(const Duration(days: 730)),
      lastDate: now,
      helpText: lost ? 'Quando o pet desapareceu?' : 'Quando foi encontrado?',
    );
    if (selected == null || !mounted) return;
    final time = TimeOfDay.fromDateTime(current);
    setState(() {
      eventDateTime = DateTime(
        selected.year,
        selected.month,
        selected.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> chooseEventTime() async {
    final current = eventDateTime ?? DateTime.now();
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      helpText: lost ? 'Horário aproximado' : 'Horário do encontro',
    );
    if (selected == null || !mounted) return;
    setState(() {
      eventDateTime = DateTime(
        current.year,
        current.month,
        current.day,
        selected.hour,
        selected.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Anunciar pet',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w900,
            color: orange,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Perdi meu pet'),
              selected: lost,
              onSelected: (_) => setState(() => lost = true),
            ),
            ChoiceChip(
              label: const Text('Encontrei um pet'),
              selected: !lost,
              onSelected: (_) => setState(() => lost = false),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _field(name, lost ? 'Nome do pet' : 'Nome (se tiver plaquinha)'),
        const SizedBox(height: 12),
        const Text('Espécie', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: species
              .map(
                (s) => ChoiceChip(
                  label: Text('${speciesEmoji(s)} $s'),
                  selected: selectedSpecies == s,
                  onSelected: (_) => setState(() => selectedSpecies = s),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        _field(breed, 'Raça'),
        const SizedBox(height: 12),
        _field(color, 'Cor e marcas principais'),
        const SizedBox(height: 12),
        const Text('Porte', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: ['Pequeno', 'Médio', 'Grande']
              .map(
                (value) => ChoiceChip(
                  label: Text(value),
                  selected: selectedSize == value,
                  onSelected: (_) => setState(() => selectedSize = value),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        const Text('Sexo', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: ['Não informado', 'Macho', 'Fêmea']
              .map(
                (value) => ChoiceChip(
                  label: Text(value),
                  selected: selectedSex == value,
                  onSelected: (_) => setState(() => selectedSex = value),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        _field(age, 'Idade aproximada'),
        const SizedBox(height: 12),
        _field(collar, 'Coleira ou identificação'),
        const SizedBox(height: 12),
        _field(city, 'Cidade'),
        const SizedBox(height: 12),
        _field(
          lastSeen,
          lost ? 'Visto pela última vez em' : 'Local onde foi encontrado',
          lines: 2,
        ),
        const SizedBox(height: 12),
        LocationPickerCard(
          value: selectedLocation,
          title: lost
              ? 'Marcar último local no mapa'
              : 'Marcar onde foi encontrado',
          onChanged: (value) => setState(() => selectedLocation = value),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: chooseEventDate,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  eventDateTime == null
                      ? 'Informar data'
                      : dateTimeLabel(eventDateTime!.millisecondsSinceEpoch)
                            .split(' às ')
                            .first,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: chooseEventTime,
                icon: const Icon(Icons.schedule_outlined),
                label: Text(
                  eventDateTime == null
                      ? 'Informar horário'
                      : dateTimeLabel(eventDateTime!.millisecondsSinceEpoch)
                            .split(' às ')
                            .last,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _field(
          description,
          'Descrição (características, coleira, comportamento)',
          lines: 3,
        ),
        const SizedBox(height: 12),
        _field(
          phone,
          'Telefone / WhatsApp para contato',
          type: TextInputType.phone,
        ),
        if (photo != null) ...[
          const SizedBox(height: 12),
          ResponsivePhotoFrame(path: photo!, maxHeight: 260),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: saving || choosingPhoto ? null : _chooseAnnouncementPhoto,
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(
            choosingPhoto
                ? 'Carregando foto...'
                : photo == null
                ? 'Adicionar foto do pet'
                : 'Trocar foto',
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(error!, style: const TextStyle(color: statusLost)),
          ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: saving || choosingPhoto ? null : submit,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(saving ? 'Publicando...' : 'Publicar anúncio'),
        ),
      ],
    ),
  );

  Widget _field(
    TextEditingController c,
    String label, {
    int lines = 1,
    TextInputType? type,
  }) => TextField(
    controller: c,
    enabled: !saving,
    keyboardType: type,
    textCapitalization: TextCapitalization.sentences,
    minLines: lines,
    maxLines: lines == 1 ? 1 : lines,
    decoration: InputDecoration(
      labelText: label,
      alignLabelWithHint: lines > 1,
    ),
  );
}

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key, required this.store});
  final AppStore store;
  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  bool publishing = false;
  bool choosingPhoto = false;
  String category = 'Todos';
  CommunityPostCategory draftCategory = CommunityPostCategory.news;
  final composer = TextEditingController();
  String? photo;
  String? draftError;
  @override
  void dispose() {
    composer.dispose();
    super.dispose();
  }

  Future<void> _chooseCommunityPhoto() async {
    if (choosingPhoto || publishing) return;
    setState(() {
      choosingPhoto = true;
      draftError = null;
    });
    try {
      final path = await choosePhoto(widget.store);
      if (path != null && mounted) setState(() => photo = path);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              draftError = 'Não foi possível carregar a foto. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => choosingPhoto = false);
    }
  }

  Future<void> _publish() async {
    if (publishing || choosingPhoto || composer.text.trim().isEmpty) return;
    final selectedCategory = draftCategory;
    setState(() {
      publishing = true;
      draftError = null;
    });
    try {
      final saved = await widget.store.addPost(
        composer.text,
        photo,
        communityCategory: selectedCategory,
      );
      if (!mounted) return;
      if (!saved) {
        setState(() => draftError = 'Faça login novamente para publicar.');
        return;
      }
      composer.clear();
      setState(() {
        photo = null;
        if (category != 'Todos') category = selectedCategory.label;
      });
      showActionFeedback(context, 'Publicação adicionada.');
    } catch (_) {
      if (mounted) {
        setState(
          () => draftError = 'Não foi possível publicar. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final people = widget.store.users
        .where((user) => user.id != widget.store.currentUserId)
        .toList();
    final posts = latestPostsByAuthor(
      widget.store.posts.where((post) {
        if (post.isPetGallery) return false;
        final label = postCategory(post);
        return communityCategories.contains(label) &&
            (category == 'Todos' || label == category);
      }),
    );
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Comunidade',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w900,
              color: orange,
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 3, bottom: 12),
            child: Text(
              'Compartilhe novidades e ajude outros tutores.',
              style: TextStyle(color: Color(0xFF6D5A4E)),
            ),
          ),
          if (people.isNotEmpty)
            AnimatedBuilder(
              animation: widget.store,
              builder: (context, _) => Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.people_alt_outlined, color: teal),
                  title: const Text(
                    'Pessoas para acompanhar',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Encontre perfis e siga suas novidades.',
                  ),
                  children: people
                      .map(
                        (person) => ListTile(
                          onTap: () =>
                              openUserProfile(context, widget.store, person.id),
                          leading: Avatar(user: person, size: 42),
                          title: Text(person.name),
                          subtitle: person.city.isEmpty
                              ? null
                              : Text(person.city),
                          trailing: TextButton(
                            onPressed: () async {
                              await _performStoreAction(
                                context,
                                () => widget.store.toggleFollow(person.id),
                              );
                            },
                            child: Text(
                              widget.store.isFollowing(person.id)
                                  ? 'Seguindo'
                                  : 'Seguir',
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: composer,
                    enabled: !publishing,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      hintText: 'O que você gostaria de compartilhar?',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: cream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE8DDD3)),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.sell_outlined, size: 18, color: teal),
                        const SizedBox(width: 8),
                        const Text(
                          'Categoria:',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF766A62),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<CommunityPostCategory>(
                              value: draftCategory,
                              isExpanded: true,
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: teal,
                              ),
                              style: const TextStyle(
                                color: Color(0xFF2C221E),
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                              items: CommunityPostCategory.values
                                  .map(
                                    (value) => DropdownMenuItem(
                                      value: value,
                                      child: Text(value.label),
                                    ),
                                  )
                                  .toList(),
                              onChanged: publishing
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        setState(() => draftCategory = value);
                                      }
                                    },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (photo != null) ...[
                    const SizedBox(height: 14),
                    Stack(
                      children: [
                        ResponsivePhotoFrame(path: photo!, maxHeight: 260),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: CircleAvatar(
                            backgroundColor: Colors.black54,
                            radius: 16,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: const Icon(
                                Icons.close,
                                size: 18,
                                color: Colors.white,
                              ),
                              onPressed: () => setState(() => photo = null),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: publishing || choosingPhoto
                            ? null
                            : _chooseCommunityPhoto,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFE8DDD3)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          photo != null
                              ? Icons.photo_library
                              : Icons.photo_outlined,
                          size: 20,
                        ),
                        label: Text(photo != null ? 'Foto anexada' : 'Foto'),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: publishing || choosingPhoto
                            ? null
                            : _publish,
                        icon: const Icon(Icons.send, size: 18),
                        label: Text(publishing ? 'Publicando...' : 'Publicar'),
                      ),
                    ],
                  ),
                  if (draftError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      draftError!,
                      style: const TextStyle(color: statusLost),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (posts.isEmpty)
            const EmptyState(
              emoji: '💬',
              message: 'Nenhuma publicação nesta categoria.',
            ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: communityCategories
                .map(
                  (value) => FilterChip(
                    avatar: Icon(categoryIcon(value), size: 18),
                    label: Text(value),
                    selected: category == value,
                    onSelected: (_) => setState(() => category = value),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          ...posts.map(
            (post) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SoftEntrance(
                key: ValueKey('$category-${post.id}'),
                child: InteractiveSurface(
                  child: PostCard(store: widget.store, post: post),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.store, required this.post});
  final AppStore store;
  final PetPost post;
  @override
  Widget build(BuildContext context) {
    final author = store.userById(post.authorId);
    final mine = post.authorId == store.currentUserId;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: author == null
                        ? null
                        : () => openUserProfile(context, store, post.authorId),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Avatar(user: author, size: 44),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  communityProfiles[post.authorId]?.name ??
                                      author?.name ??
                                      'Usuário',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  timeAgo(post.time),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF766A62),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (mine)
                  IconButton(
                    onPressed: () => _confirmDelete(context),
                    icon: const Icon(Icons.delete_outline, color: statusLost),
                  ),
                if (!mine && author != null)
                  TextButton(
                    onPressed: () async {
                      await _performStoreAction(
                        context,
                        () => store.toggleFollow(author.id),
                      );
                    },
                    child: Text(
                      store.isFollowing(author.id) ? 'Seguindo' : 'Seguir',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (communityProfiles[post.authorId] case final profile?) ...[
              Text(
                profile.role,
                style: const TextStyle(
                  color: teal,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CommunityProfilePage(profile: profile),
                  ),
                ),
                icon: const Icon(Icons.person_outline, size: 18),
                label: const Text('Ver apresentação profissional'),
              ),
            ],
            if (post.id == 'demo-campanha')
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CampaignDetailsPage(),
                  ),
                ),
                icon: const Icon(Icons.volunteer_activism_outlined),
                label: const Text('Conhecer a ação'),
              ),
            Chip(
              avatar: Icon(categoryIcon(postCategory(post)), size: 18),
              label: Text(
                post.isPetGallery ? 'Mural dos pets' : postCategory(post),
              ),
            ),
            Text(post.text),
            if (post.photo != null) ...[
              const SizedBox(height: 12),
              ResponsivePhotoFrame(path: post.photo!, maxHeight: 420),
            ],
            const Divider(height: 22),
            Row(
              children: [
                IconButton(
                  tooltip: post.likes.contains(store.currentUserId)
                      ? 'Descurtir publicação'
                      : 'Curtir publicação',
                  onPressed: () async {
                    final saved = await _performStoreAction(
                      context,
                      () => store.toggleLike(post.id),
                    );
                    if (saved && context.mounted && !store.online) {
                      showActionFeedback(
                        context,
                        post.likes.contains(store.currentUserId)
                            ? 'Publicação curtida.'
                            : 'Curtida removida.',
                      );
                    }
                  },
                  icon: Icon(
                    post.likes.contains(store.currentUserId)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: post.likes.contains(store.currentUserId)
                        ? statusLost
                        : null,
                  ),
                ),
                Text('${post.likes.length}'),
                const SizedBox(width: 12),
                TextButton.icon(
                  onPressed: () => _showComments(context),
                  icon: const Icon(Icons.chat_bubble_outline, size: 19),
                  label: Text('${post.comments.length} comentários'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir publicação?'),
        content: const Text('Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      await _performStoreAction(context, () => store.deletePost(post.id));
    }
  }

  Future<void> _confirmDeleteComment(
    BuildContext context,
    String commentId,
  ) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir comentário?'),
        content: const Text('Esse comentário será removido da publicação.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      await _performStoreAction(
        context,
        () => store.deleteComment(post.id, commentId),
      );
    }
  }

  Future<void> _showComments(BuildContext context) async {
    final controller = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SafeArea(
          child: Material(
            color: Colors.white,
            elevation: 10,
            shadowColor: Colors.black.withValues(alpha: .22),
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              height: MediaQuery.of(context).size.height * .68,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Comentários',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: AnimatedBuilder(
                        animation: store,
                        builder: (context, _) {
                          final current = store.posts
                              .where((p) => p.id == post.id)
                              .firstOrNull;
                          final comments = current?.comments ?? [];
                          return comments.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Seja a primeira pessoa a comentar.',
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: comments.length,
                                  separatorBuilder: (context, index) =>
                                      const Divider(
                                        key: ValueKey('comment-divider'),
                                        height: 1,
                                        indent: 56,
                                        endIndent: 8,
                                        color: Color(0xFFE8DDD3),
                                      ),
                                  itemBuilder: (context, index) {
                                    final comment = comments[index];
                                    final user = store.userById(
                                      comment.authorId,
                                    );
                                    final canDelete =
                                        comment.authorId == store.currentUserId;
                                    return ListTile(
                                      leading: Avatar(user: user, size: 36),
                                      title: Text(
                                        user?.name ?? 'Usuário',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Text(comment.text),
                                      trailing: canDelete
                                          ? IconButton(
                                              tooltip: 'Excluir comentário',
                                              onPressed: () =>
                                                  _confirmDeleteComment(
                                                    context,
                                                    comment.id,
                                                  ),
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                color: statusLost,
                                              ),
                                            )
                                          : null,
                                    );
                                  },
                                );
                        },
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: controller,
                            decoration: const InputDecoration(
                              hintText: 'Escreva um comentário',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: () async {
                            final saved = await _performStoreAction(
                              context,
                              () => store.addComment(post.id, controller.text),
                            );
                            if (saved && context.mounted) controller.clear();
                          },
                          icon: const Icon(Icons.send),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    controller.dispose();
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.store,
    required this.onOpenPet,
    this.userId,
  });
  final AppStore store;
  final ValueChanged<String> onOpenPet;
  final String? userId;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final user = userId == null ? store.currentUser : store.userById(userId);
      if (user == null) return const SizedBox.shrink();
      final isOwner = user.id == store.currentUserId;
      final userPets = store.pets
          .where((pet) => pet.ownerId == user.id)
          .toList();
      final allUserPosts =
          store.posts.where((post) => post.authorId == user.id).toList()
            ..sort((first, second) => second.time.compareTo(first.time));
      final galleryPosts = allUserPosts
          .where((post) => post.isPetGallery)
          .toList();
      final userPosts = allUserPosts
          .where((post) => !post.isPetGallery)
          .toList();
      final petCount = userPets.length + galleryPosts.length;
      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProfileHeader(
                      user: user,
                      isOwner: isOwner,
                      onEdit: () => showDialog<void>(
                        context: context,
                        builder: (_) =>
                            EditProfileDialog(store: store, user: user),
                      ),
                      onLogout: () async {
                        try {
                          await store.logout();
                        } catch (_) {
                          if (context.mounted) {
                            showActionFeedback(
                              context,
                              'Não foi possível encerrar a sessão. Tente novamente.',
                            );
                          }
                        }
                      },
                      onFollow: store.currentUserId == null
                          ? null
                          : () => _performStoreAction(
                              context,
                              () => store.toggleFollow(user.id),
                            ),
                      isFollowing: store.isFollowing(user.id),
                      metrics: [
                        _ProfileMetricData(
                          value: '$petCount',
                          label: 'Pets',
                          icon: Icons.pets_outlined,
                          onTap: () => _showProfileAnimals(
                            context,
                            store,
                            user,
                            onOpenPet,
                          ),
                        ),
                        _ProfileMetricData(
                          value: '${store.followersCount(user.id)}',
                          label: 'Seguidores',
                          icon: Icons.people_alt_outlined,
                          onTap: () => _showProfilePeople(
                            context,
                            store,
                            user,
                            followers: true,
                          ),
                        ),
                        _ProfileMetricData(
                          value: '${store.followingCount(user.id)}',
                          label: 'Seguindo',
                          icon: Icons.person_add_alt_1_outlined,
                          onTap: () => _showProfilePeople(
                            context,
                            store,
                            user,
                            followers: false,
                          ),
                        ),
                        _ProfileMetricData(
                          value: '${userPosts.length}',
                          label: 'Publicações',
                          icon: Icons.grid_on_outlined,
                          onTap: () => _showProfilePosts(context, store, user),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _ProfileGalleryCard(
                      isOwner: isOwner,
                      posts: galleryPosts,
                      onAddPhoto: () => showDialog<void>(
                        context: context,
                        builder: (_) => _PetPhotoDialog(store: store),
                      ),
                      onViewAll: () =>
                          _showProfileAnimals(context, store, user, onOpenPet),
                      onOpenPost: (post) =>
                          _showProfilePost(context, store, post),
                    ),
                    if (store.onlineNotice case final notice? when isOwner)
                      ListTile(
                        leading: const Icon(Icons.cloud_off_outlined),
                        title: Text(notice),
                      ),
                    if (isOwner && store.localSync.available)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.sync),
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => _LocalSyncDialog(store: store),
                        ),
                        label: Text(
                          'Sincronização local · ${store.localSync.status}',
                        ),
                      ),
                    const SizedBox(height: 20),
                    _ProfileSectionHeading(
                      title: isOwner ? 'Publicações' : 'Publicações do perfil',
                      detail: '${userPosts.length}',
                    ),
                    const SizedBox(height: 8),
                    if (userPosts.isEmpty)
                      const Card(
                        child: EmptyState(
                          emoji: '📝',
                          message: 'As publicações aparecerão aqui.',
                        ),
                      )
                    else
                      ...userPosts.map(
                        (post) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: PostCard(store: store, post: post),
                        ),
                      ),
                    if (userPets.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _ProfileSectionHeading(
                        title: isOwner
                            ? 'Anúncios de animais'
                            : 'Animais anunciados',
                        detail: '${userPets.length}',
                      ),
                      const SizedBox(height: 8),
                      ...userPets.map(
                        (pet) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: PetCard(
                            pet: pet,
                            isFavorite: store.isFavorite(pet.id),
                            onFavorite: () => _performStoreAction(
                              context,
                              () => store.toggleFavorite(pet.id),
                            ),
                            onTap: () => onOpenPet(pet.id),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _LocalSyncDialog extends StatefulWidget {
  const _LocalSyncDialog({required this.store});
  final AppStore store;

  @override
  State<_LocalSyncDialog> createState() => _LocalSyncDialogState();
}

class _LocalSyncDialogState extends State<_LocalSyncDialog> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final sync = widget.store.localSync;
      return AlertDialog(
        title: const Text('Sincronização local'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(sync.status),
              const SizedBox(height: 12),
              const Text(
                'Use o mesmo e-mail e o código do serviço local nas duas versões.',
              ),
              if (!sync.configured) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _code,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'Código de conexão',
                    errorText: _error,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
          if (sync.configured)
            TextButton(
              onPressed: () async {
                try {
                  await sync.disconnect();
                } catch (_) {
                  if (context.mounted) {
                    showActionFeedback(
                      context,
                      'Não foi possível desconectar agora.',
                    );
                  }
                }
              },
              child: const Text('Desconectar'),
            )
          else
            FilledButton(
              onPressed: () async {
                try {
                  final saved = await sync.connect(_code.text);
                  if (mounted && !saved) {
                    setState(() => _error = 'Confira o código.');
                  }
                } catch (_) {
                  if (mounted) {
                    setState(
                      () => _error = 'Não foi possível salvar a conexão.',
                    );
                  }
                }
              },
              child: const Text('Conectar'),
            ),
        ],
      );
    },
  );
}

class _ProfileMetricData {
  const _ProfileMetricData({
    required this.value,
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String value;
  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.user,
    required this.isOwner,
    required this.onEdit,
    required this.onLogout,
    required this.onFollow,
    required this.isFollowing,
    required this.metrics,
  });
  final PetUser user;
  final bool isOwner;
  final VoidCallback onEdit;
  final VoidCallback onLogout;
  final VoidCallback? onFollow;
  final bool isFollowing;
  final List<_ProfileMetricData> metrics;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 72,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFFE7D7), Color(0xFFFFF5ED)],
            ),
          ),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          child: Icon(
            Icons.pets_outlined,
            size: 38,
            color: orange.withValues(alpha: .55),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Transform.translate(
            offset: const Offset(0, -26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: Avatar(user: user, size: 76),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (user.city.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 17,
                        color: Color(0xFF766A62),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          user.city,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF766A62)),
                        ),
                      ),
                    ],
                  ),
                ],
                if (user.bio.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Text(user.bio),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (isOwner) ...[
                      FilledButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Editar perfil'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onLogout,
                        icon: const Icon(Icons.logout),
                        label: const Text('Sair'),
                      ),
                    ] else
                      FilledButton.icon(
                        onPressed: onFollow,
                        icon: Icon(
                          isFollowing
                              ? Icons.person_remove_alt_1
                              : Icons.person_add_alt_1,
                        ),
                        label: Text(isFollowing ? 'Seguindo' : 'Seguir'),
                      ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(height: 1),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth < 480 ? 2 : 4;
                    final spacing = 8.0;
                    final tileWidth =
                        (constraints.maxWidth - spacing * (columns - 1)) /
                        columns;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: metrics
                          .map(
                            (metric) => SizedBox(
                              width: tileWidth,
                              child: _ProfileMetric(metric: metric),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({required this.metric});
  final _ProfileMetricData metric;

  @override
  Widget build(BuildContext context) => Material(
    key: ValueKey('profile-stat-${metric.label}'),
    color: const Color(0xFFFFF8F3),
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: metric.onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Row(
          children: [
            Icon(metric.icon, size: 20, color: orangeDark),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    metric.value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: orangeDark,
                    ),
                  ),
                  Text(
                    metric.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF6D5A4E),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 17, color: Color(0xFF9A8D83)),
          ],
        ),
      ),
    ),
  );
}

class _ProfileGalleryCard extends StatelessWidget {
  const _ProfileGalleryCard({
    required this.isOwner,
    required this.posts,
    required this.onAddPhoto,
    required this.onViewAll,
    required this.onOpenPost,
  });
  final bool isOwner;
  final List<PetPost> posts;
  final VoidCallback onAddPhoto;
  final VoidCallback onViewAll;
  final ValueChanged<PetPost> onOpenPost;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.pets_outlined, color: teal),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOwner ? 'Meus animais' : 'Animais',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${posts.length} ${posts.length == 1 ? 'foto' : 'fotos'} no perfil',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF766A62),
                      ),
                    ),
                  ],
                ),
              ),
              if (posts.length > 3)
                TextButton(
                  onPressed: onViewAll,
                  child: const Text('Ver todos'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (posts.isNotEmpty)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: posts.length < 3 ? posts.length : 3,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemBuilder: (context, index) {
                final post = posts[index];
                return Tooltip(
                  message: post.text,
                  child: InkWell(
                    onTap: () => onOpenPost(post),
                    borderRadius: BorderRadius.circular(12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: post.photo == null
                          ? const ColoredBox(
                              color: Color(0xFFFFE7D7),
                              child: Icon(
                                Icons.pets_outlined,
                                color: orangeDark,
                                size: 34,
                              ),
                            )
                          : storedPhoto(
                              post.photo!,
                              fit: BoxFit.cover,
                              fallback: const ColoredBox(
                                color: Color(0xFFFFE7D7),
                                child: Icon(
                                  Icons.pets_outlined,
                                  color: orangeDark,
                                  size: 34,
                                ),
                              ),
                            ),
                    ),
                  ),
                );
              },
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.photo_library_outlined, color: orangeDark),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Compartilhe fotos e momentos dos seus animais.',
                      style: TextStyle(color: Color(0xFF766A62)),
                    ),
                  ),
                ],
              ),
            ),
          if (isOwner) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onAddPhoto,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Adicionar foto do pet'),
            ),
          ] else if (posts.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onViewAll,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Ver galeria'),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _ProfileSectionHeading extends StatelessWidget {
  const _ProfileSectionHeading({required this.title, required this.detail});
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
        ),
        Text(
          detail,
          style: const TextStyle(
            color: Color(0xFF766A62),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

void _showProfilePeople(
  BuildContext context,
  AppStore store,
  PetUser user, {
  required bool followers,
}) {
  final title = followers ? 'Seguidores' : 'Seguindo';
  final userIds = followers
      ? store.followingByUser.entries
            .where((entry) => entry.value.contains(user.id))
            .map((entry) => entry.key)
            .toList()
      : (store.followingByUser[user.id]?.toList() ?? <String>[]);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ProfilePeopleSheet(
      store: store,
      title: title,
      userIds: userIds,
      onOpenProfile: (id) => openUserProfile(context, store, id),
    ),
  );
}

void _showProfileAnimals(
  BuildContext context,
  AppStore store,
  PetUser user,
  ValueChanged<String> onOpenPet,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        _ProfileAnimalsSheet(store: store, user: user, onOpenPet: onOpenPet),
  );
}

void _showProfilePosts(BuildContext context, AppStore store, PetUser user) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ProfilePostsSheet(store: store, user: user),
  );
}

void _showProfilePost(BuildContext context, AppStore store, PetPost post) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => Container(
      height: MediaQuery.sizeOf(context).height * .84,
      decoration: const BoxDecoration(
        color: Color(0xFFFFFBF8),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const _SheetHandle(),
            PostCard(store: store, post: post),
          ],
        ),
      ),
    ),
  );
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 38,
      height: 4,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFD5C9C0),
        borderRadius: BorderRadius.circular(4),
      ),
    ),
  );
}

class _ProfileSheetHeader extends StatelessWidget {
  const _ProfileSheetHeader({required this.title, required this.detail});
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(detail, style: const TextStyle(color: Color(0xFF766A62))),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Fechar',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
        ),
      ],
    ),
  );
}

class _ProfilePeopleSheet extends StatelessWidget {
  const _ProfilePeopleSheet({
    required this.store,
    required this.title,
    required this.userIds,
    required this.onOpenProfile,
  });
  final AppStore store;
  final String title;
  final List<String> userIds;
  final ValueChanged<String> onOpenProfile;

  @override
  Widget build(BuildContext context) => Container(
    height: MediaQuery.sizeOf(context).height * .82,
    decoration: const BoxDecoration(
      color: Color(0xFFFFFBF8),
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    child: SafeArea(
      top: false,
      child: Column(
        children: [
          const SizedBox(height: 10),
          const _SheetHandle(),
          AnimatedBuilder(
            animation: store,
            builder: (context, _) {
              final people =
                  userIds.map(store.userById).whereType<PetUser>().toList()
                    ..sort(
                      (first, second) => first.name.toLowerCase().compareTo(
                        second.name.toLowerCase(),
                      ),
                    );
              return _ProfileSheetHeader(
                title: title,
                detail:
                    '${people.length} ${people.length == 1 ? 'pessoa' : 'pessoas'}',
              );
            },
          ),
          const Divider(height: 1),
          Expanded(
            child: AnimatedBuilder(
              animation: store,
              builder: (context, _) {
                final people =
                    userIds.map(store.userById).whereType<PetUser>().toList()
                      ..sort(
                        (first, second) => first.name.toLowerCase().compareTo(
                          second.name.toLowerCase(),
                        ),
                      );
                if (people.isEmpty) {
                  return const EmptyState(
                    emoji: '👥',
                    message: 'Ainda não há pessoas para mostrar.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: people.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 72, endIndent: 16),
                  itemBuilder: (context, index) {
                    final person = people[index];
                    final isMe = person.id == store.currentUserId;
                    return Material(
                      color: Colors.transparent,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 4,
                        ),
                        leading: Avatar(user: person, size: 46),
                        title: Text(
                          person.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: person.city.isEmpty
                            ? null
                            : Text(person.city),
                        trailing: isMe
                            ? const Chip(label: Text('Você'))
                            : TextButton(
                                onPressed: () => _performStoreAction(
                                  context,
                                  () => store.toggleFollow(person.id),
                                ),
                                child: Text(
                                  store.isFollowing(person.id)
                                      ? 'Seguindo'
                                      : 'Seguir',
                                ),
                              ),
                        onTap: () => onOpenProfile(person.id),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProfileAnimalsSheet extends StatelessWidget {
  const _ProfileAnimalsSheet({
    required this.store,
    required this.user,
    required this.onOpenPet,
  });
  final AppStore store;
  final PetUser user;
  final ValueChanged<String> onOpenPet;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Container(
      height: MediaQuery.sizeOf(context).height * .86,
      decoration: const BoxDecoration(
        color: Color(0xFFFFFBF8),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            const _SheetHandle(),
            _ProfileSheetHeader(
              title: user.id == store.currentUserId
                  ? 'Meus animais'
                  : 'Animais de ${user.name}',
              detail: 'Fotos de pets e anúncios',
            ),
            const TabBar(
              tabs: [
                Tab(text: 'Fotos'),
                Tab(text: 'Anúncios'),
              ],
            ),
            Expanded(
              child: AnimatedBuilder(
                animation: store,
                builder: (context, _) {
                  final photos =
                      store.posts
                          .where(
                            (post) =>
                                post.authorId == user.id && post.isPetGallery,
                          )
                          .toList()
                        ..sort((a, b) => b.time.compareTo(a.time));
                  final pets =
                      store.pets.where((pet) => pet.ownerId == user.id).toList()
                        ..sort((a, b) => b.time.compareTo(a.time));
                  return TabBarView(
                    children: [
                      photos.isEmpty
                          ? const EmptyState(
                              emoji: '🐾',
                              message: 'As fotos dos pets aparecerão aqui.',
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: photos.length,
                              itemBuilder: (context, index) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: PostCard(
                                  store: store,
                                  post: photos[index],
                                ),
                              ),
                            ),
                      pets.isEmpty
                          ? const EmptyState(
                              emoji: '📍',
                              message: 'Nenhum anúncio de animal por aqui.',
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: pets.length,
                              itemBuilder: (context, index) {
                                final pet = pets[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: PetCard(
                                    pet: pet,
                                    isFavorite: store.isFavorite(pet.id),
                                    onFavorite: () => _performStoreAction(
                                      context,
                                      () => store.toggleFavorite(pet.id),
                                    ),
                                    onTap: () => onOpenPet(pet.id),
                                  ),
                                );
                              },
                            ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ProfilePostsSheet extends StatelessWidget {
  const _ProfilePostsSheet({required this.store, required this.user});
  final AppStore store;
  final PetUser user;

  @override
  Widget build(BuildContext context) => Container(
    height: MediaQuery.sizeOf(context).height * .86,
    decoration: const BoxDecoration(
      color: Color(0xFFFFFBF8),
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    child: SafeArea(
      top: false,
      child: Column(
        children: [
          const SizedBox(height: 10),
          const _SheetHandle(),
          AnimatedBuilder(
            animation: store,
            builder: (context, _) {
              final count = store.posts
                  .where(
                    (post) => post.authorId == user.id && !post.isPetGallery,
                  )
                  .length;
              return _ProfileSheetHeader(
                title: 'Publicações',
                detail: '$count ${count == 1 ? 'publicação' : 'publicações'}',
              );
            },
          ),
          const Divider(height: 1),
          Expanded(
            child: AnimatedBuilder(
              animation: store,
              builder: (context, _) {
                final posts =
                    store.posts
                        .where(
                          (post) =>
                              post.authorId == user.id && !post.isPetGallery,
                        )
                        .toList()
                      ..sort((a, b) => b.time.compareTo(a.time));
                if (posts.isEmpty) {
                  return const EmptyState(
                    emoji: '📝',
                    message: 'As publicações aparecerão aqui.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: posts.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PostCard(store: store, post: posts[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class EditProfileDialog extends StatefulWidget {
  const EditProfileDialog({super.key, required this.store, required this.user});
  final AppStore store;
  final PetUser user;
  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  late final name = TextEditingController(text: widget.user.name);
  late final city = TextEditingController(text: widget.user.city);
  late final bio = TextEditingController(text: widget.user.bio);
  late String? photo = widget.user.photo;
  bool saving = false;
  bool choosingPhoto = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    city.dispose();
    bio.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    if (choosingPhoto || saving) return;
    setState(() {
      choosingPhoto = true;
      error = null;
    });
    try {
      final path = await choosePhoto(widget.store);
      if (mounted && path != null) setState(() => photo = path);
    } on Exception catch (exception) {
      if (mounted) {
        setState(() => error = 'Não foi possível escolher a foto: $exception');
      }
    } finally {
      if (mounted) setState(() => choosingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (saving) return;
    if (name.text.trim().isEmpty) {
      setState(() => error = 'Informe seu nome para salvar o perfil.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.store.updateProfile(name.text, city.text, bio.text, photo);
      if (mounted) Navigator.pop(context);
    } on Exception catch (exception) {
      if (mounted) {
        setState(
          () => error = 'Não foi possível salvar as alterações: $exception',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(20),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520, maxHeight: 760),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE7D7),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.manage_accounts_outlined,
                      color: orangeDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Editar perfil',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Atualize suas informações e sua foto.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF766A62),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: saving ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8F3),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFFFE0CB),
                          width: 2,
                        ),
                      ),
                      child: Avatar(
                        user: widget.user,
                        photoOverride: photo,
                        nameOverride: name.text,
                        size: 64,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Foto do perfil',
                      style: TextStyle(fontWeight: FontWeight.w700),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Use uma imagem clara e atual.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF766A62)),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: choosingPhoto || saving ? null : _choosePhoto,
                      icon: choosingPhoto
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.photo_camera_outlined),
                      label: Text(choosingPhoto ? 'Abrindo...' : 'Trocar foto'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: name,
                enabled: !saving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nome',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: city,
                enabled: !saving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Cidade',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bio,
                enabled: !saving,
                minLines: 3,
                maxLines: 4,
                maxLength: 180,
                decoration: const InputDecoration(
                  labelText: 'Sobre você',
                  hintText: 'Conte um pouco sobre você e seus animais',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 42),
                    child: Icon(Icons.notes_outlined),
                  ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 4),
                Text(
                  error!,
                  style: const TextStyle(color: statusLost, fontSize: 13),
                ),
              ],
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cancel = OutlinedButton(
                    onPressed: saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  );
                  final save = FilledButton.icon(
                    onPressed: saving ? null : _save,
                    icon: saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check),
                    label: Text(saving ? 'Salvando...' : 'Salvar alterações'),
                  );
                  if (constraints.maxWidth < 400) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [save, const SizedBox(height: 8), cancel],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: cancel),
                      const SizedBox(width: 10),
                      Expanded(child: save),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
