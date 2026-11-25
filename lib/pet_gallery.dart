part of 'main.dart';

class PetGalleryPage extends StatelessWidget {
  const PetGalleryPage({super.key, required this.store, this.onlyMine = false});
  final AppStore store;
  final bool onlyMine;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final entries = store.posts
          .where(
            (post) =>
                post.isPetGallery &&
                (!onlyMine || post.authorId == store.currentUserId),
          )
          .toList();
      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              onlyMine ? 'Meus pets' : 'Mural dos pets',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Fotos e momentos dos nossos animais. Para buscas, use a área de desaparecidos e encontrados.',
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => _PetPhotoDialog(store: store),
              ),
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Adicionar foto do meu pet'),
            ),
            const SizedBox(height: 16),
            if (entries.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Adicione a primeira foto do seu pet.'),
              ),
            ...entries.map((post) => PostCard(store: store, post: post)),
          ],
        ),
      );
    },
  );
}

class _PetPhotoDialog extends StatefulWidget {
  const _PetPhotoDialog({required this.store});
  final AppStore store;
  @override
  State<_PetPhotoDialog> createState() => _PetPhotoDialogState();
}

class _PetPhotoDialogState extends State<_PetPhotoDialog> {
  final caption = TextEditingController();
  String? photo;
  bool saving = false;
  String? error;

  Future<void> choose() async {
    if (saving) return;
    try {
      final selected = await choosePhoto(widget.store);
      if (mounted && selected != null) {
        setState(() {
          photo = selected;
          error = null;
        });
      }
    } on Exception catch (exception) {
      debugPrint('Failed to select pet photo: $exception');
      if (mounted) {
        setState(
          () => error = 'Não foi possível carregar a foto. Verifique o arquivo e tente novamente.',
        );
      }
    }
  }

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (photo == null || saving) return;
    setState(() => saving = true);
    try {
      if (widget.store.posts.any(
        (post) => post.isPetGallery && post.photo == photo,
      )) {
        setState(
          () => error = 'Essa foto já está no mural. Escolha outra imagem.',
        );
        return;
      }
      final saved = await widget.store.addPost(
        caption.text.trim().isEmpty ? 'Meu pet 🐾' : caption.text,
        photo,
        isPetGallery: true,
      );
      if (!mounted) return;
      if (saved) {
        Navigator.pop(context);
      } else {
        setState(() => error = 'Faça login novamente para salvar a foto.');
      }
    } on Exception catch (exception) {
      if (mounted) {
        setState(() => error = 'Não foi possível salvar a foto: $exception');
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
                      Icons.add_photo_alternate_outlined,
                      color: orangeDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Adicionar foto do pet',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Escolha uma imagem e conte quem aparece nela.',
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
              Material(
                color: const Color(0xFFFFF8F3),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: saving ? null : choose,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 190,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFEAD8CC)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: photo == null
                        ? const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.cloud_upload_outlined,
                                size: 38,
                                color: orangeDark,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Selecionar uma foto',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Toque aqui para escolher uma imagem',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF766A62),
                                ),
                              ),
                            ],
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: storedPhoto(photo!, fit: BoxFit.contain),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: saving ? null : choose,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(
                  photo == null ? 'Escolher da galeria' : 'Trocar foto',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: caption,
                enabled: !saving,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Nome do pet ou legenda',
                  hintText: 'Ex.: Luna, 3 anos — ama passear',
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 34),
                    child: Icon(Icons.pets_outlined),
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
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cancel = OutlinedButton(
                    onPressed: saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  );
                  final savePhoto = FilledButton.icon(
                    onPressed: saving || photo == null ? null : save,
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
                    label: Text(saving ? 'Salvando...' : 'Salvar foto'),
                  );
                  if (constraints.maxWidth < 400) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [savePhoto, const SizedBox(height: 8), cancel],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: cancel),
                      const SizedBox(width: 10),
                      Expanded(child: savePhoto),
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
