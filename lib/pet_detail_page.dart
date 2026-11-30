part of 'main.dart';

class PetDetailPage extends StatelessWidget {
  const PetDetailPage({super.key, required this.store, required this.petId});
  final AppStore store;
  final String petId;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final pet = store.pets.where((p) => p.id == petId).firstOrNull;
      if (pet == null) {
        return const Scaffold(body: Center(child: Text('Anúncio removido.')));
      }
      final owner = store.userById(pet.ownerId);
      final isMine = pet.ownerId == store.currentUserId;
      return Scaffold(
        appBar: AppBar(
          title: Text(pet.name.trim().isEmpty ? 'Sem nome' : pet.name),
          leading: BackButton(onPressed: () => Navigator.pop(context)),
          actions: [
            IconButton(
              tooltip: store.isFavorite(pet.id)
                  ? 'Remover dos favoritos'
                  : 'Adicionar aos favoritos',
              onPressed: () async {
                final saved = await _performStoreAction(
                  context,
                  () => store.toggleFavorite(pet.id),
                );
                if (saved && context.mounted && !store.online) {
                  showActionFeedback(
                    context,
                    store.isFavorite(pet.id)
                        ? 'Animal salvo nos favoritos.'
                        : 'Animal removido dos favoritos.',
                  );
                }
              },
              icon: Icon(
                store.isFavorite(pet.id)
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: store.isFavorite(pet.id) ? statusLost : null,
              ),
            ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            PetPhoto(pet: pet, height: 280, emojiSize: 96),
            Padding(
              padding: const EdgeInsets.all(16),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE8DDD3)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusBadge(status: pet.status),
                          const SizedBox(width: 10),
                          Text(
                            timeAgo(pet.time),
                            style: const TextStyle(color: Color(0xFF766A62)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _info(
                        'Espécie',
                        '${speciesEmoji(pet.species)} ${pet.species}',
                      ),
                      if (pet.breed.isNotEmpty) _info('Raça', pet.breed),
                      if (pet.color.isNotEmpty) _info('Cor', pet.color),
                      if (pet.size.isNotEmpty) _info('Porte', pet.size),
                      if (pet.sex.isNotEmpty) _info('Sexo', pet.sex),
                      if (pet.age.isNotEmpty)
                        _info('Idade aproximada', pet.age),
                      if (pet.collar.isNotEmpty)
                        _info('Coleira / identificação', pet.collar),
                      if (pet.city.isNotEmpty) _info('Cidade', pet.city),
                      if (pet.eventTime != null)
                        _info(
                          pet.status == PetStatus.found
                              ? 'Encontrado em'
                              : 'Desapareceu em',
                          dateTimeLabel(pet.eventTime!),
                        ),
                      if (pet.lastSeen.isNotEmpty)
                        _info(
                          pet.status == PetStatus.found
                              ? 'Local encontrado'
                              : 'Visto por último em',
                          pet.lastSeen,
                        ),
                      if (pet.latitude != null && pet.longitude != null) ...[
                        const SizedBox(height: 8),
                        PetLocationMap(
                          latitude: pet.latitude!,
                          longitude: pet.longitude!,
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Text(
                        'Descrição',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(pet.description),
                      const SizedBox(height: 18),
                      _PetTimeline(store: store, pet: pet),
                      if (pet.status != PetStatus.reunited) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (_) =>
                                  _AddSightingDialog(store: store, pet: pet),
                            ),
                            icon: const Icon(Icons.visibility_outlined),
                            label: const Text('Registrar avistamento'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Avatar(user: owner, size: 44),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                owner?.name ?? 'Usuário',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Text(
                                'Anunciante',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF766A62),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (pet.phone.replaceAll(RegExp(r'\D'), '').isNotEmpty &&
                          pet.status != PetStatus.reunited) ...[
                        const SizedBox(height: 16),
                        _ProtectedContact(phone: pet.phone),
                      ],
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => SharePlus.instance.share(
                            ShareParams(text: _shareText(pet)),
                          ),
                          icon: const Icon(Icons.share_outlined),
                          label: const Text('Compartilhar anúncio'),
                        ),
                      ),
                      if (!isMine) ...[
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.center,
                          child: TextButton.icon(
                            onPressed: store.hasReported(pet.id)
                                ? null
                                : () => _openReport(context, pet),
                            icon: Icon(
                              store.hasReported(pet.id)
                                  ? Icons.check_circle_outline
                                  : Icons.flag_outlined,
                            ),
                            label: Text(
                              store.hasReported(pet.id)
                                  ? 'Denúncia registrada'
                                  : 'Denunciar anúncio',
                            ),
                          ),
                        ),
                      ],
                      if (isMine && pet.status == PetStatus.lost) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () async {
                              final saved = await _performStoreAction(
                                context,
                                () =>
                                    store.setPetStatus(pet.id, PetStatus.found),
                              );
                              if (saved && context.mounted) {
                                showActionFeedback(
                                  context,
                                  'Animal marcado como encontrado.',
                                );
                              }
                            },
                            icon: const Icon(Icons.celebration),
                            label: const Text('Marcar como encontrado'),
                          ),
                        ),
                      ],
                      if (isMine)
                        Align(
                          alignment: Alignment.center,
                          child: TextButton(
                            onPressed: () => _confirmDelete(context, pet),
                            child: const Text(
                              'Excluir anúncio',
                              style: TextStyle(color: statusLost),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  String _shareText(Pet pet) {
    final title = pet.status == PetStatus.found
        ? 'PET ENCONTRADO'
        : 'PET DESAPARECIDO';
    final details = [
      pet.species,
      if (pet.breed.isNotEmpty) pet.breed,
      if (pet.color.isNotEmpty) pet.color,
      if (pet.size.isNotEmpty) 'porte ${pet.size.toLowerCase()}',
    ].join(', ');
    return '$title: ${pet.name.trim().isEmpty ? 'sem nome' : pet.name} '
        '($details)\n'
        '${pet.city.isNotEmpty ? 'Cidade: ${pet.city}\n' : ''}'
        '${pet.eventTime != null ? 'Data: ${dateTimeLabel(pet.eventTime!)}\n' : ''}'
        '${pet.lastSeen.isNotEmpty ? 'Local: ${pet.lastSeen}\n' : ''}'
        '${pet.collar.isNotEmpty ? 'Identificação: ${pet.collar}\n' : ''}'
        '${pet.description}'
        '\n\nPara proteger o anunciante, consulte as opções de contato no aplicativo.'
        '\nDivulgado pelo buscaPET 🐾';
  }

  Future<void> _openReport(BuildContext context, Pet pet) async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _ReportPetDialog(store: store, pet: pet),
    );
    if (sent == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Denúncia registrada. Obrigado por ajudar.'),
        ),
      );
    }
  }

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: RichText(
      text: TextSpan(
        style: const TextStyle(color: Colors.black87, fontSize: 14),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF6D5A4E),
            ),
          ),
          TextSpan(text: value),
        ],
      ),
    ),
  );
  Future<void> _confirmDelete(BuildContext context, Pet pet) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir anúncio?'),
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
      final deleted = await _performStoreAction(
        context,
        () => store.deletePet(pet.id),
      );
      if (deleted && context.mounted) Navigator.pop(context);
    }
  }
}

class _ProtectedContact extends StatefulWidget {
  const _ProtectedContact({required this.phone});

  final String phone;

  @override
  State<_ProtectedContact> createState() => _ProtectedContactState();
}

class _ProtectedContactState extends State<_ProtectedContact> {
  bool revealed = false;

  String get _digits => widget.phone.replaceAll(RegExp(r'\D'), '');

  String get _maskedPhone {
    if (_digits.length < 4) return '••••••••';
    return '(••) •••••-${_digits.substring(_digits.length - 4)}';
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFFFFFAF7),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFF0E6DE)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shield_outlined, color: Color(0xFF6D5A4E)),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Contato do anunciante',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      revealed ? widget.phone : _maskedPhone,
                      style: const TextStyle(color: Color(0xFF766A62)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!revealed) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => setState(() => revealed = true),
                icon: const Icon(Icons.lock_open_outlined),
                label: const Text('Ver opções de contato'),
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3D9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Por segurança, não envie códigos, documentos ou pagamentos antes de confirmar as informações.',
                style: TextStyle(fontSize: 12, color: Color(0xFF725716)),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () =>
                        launchUrl(Uri(scheme: 'tel', path: _digits)),
                    icon: const Icon(Icons.phone_outlined),
                    label: const Text('Ligar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final number = _digits.length <= 11
                          ? '55$_digits'
                          : _digits;
                      launchUrl(Uri.parse('https://wa.me/$number'));
                    },
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const Text('WhatsApp'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

class _ReportPetDialog extends StatefulWidget {
  const _ReportPetDialog({required this.store, required this.pet});

  final AppStore store;
  final Pet pet;

  @override
  State<_ReportPetDialog> createState() => _ReportPetDialogState();
}

class _ReportPetDialogState extends State<_ReportPetDialog> {
  static const reasons = [
    'Informações falsas ou enganosas',
    'Suspeita de golpe',
    'Conteúdo inadequado',
    'Animal já foi encontrado',
    'Outro motivo',
  ];

  final details = TextEditingController();
  String reason = reasons.first;
  bool saving = false;

  @override
  void dispose() {
    details.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving) return;
    setState(() => saving = true);
    var sent = false;
    final saved = await _performStoreAction(context, () async {
      sent = await widget.store.reportPet(
        petId: widget.pet.id,
        reason: reason,
        details: details.text,
      );
    });
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, sent);
    } else {
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Denunciar anúncio'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Selecione o motivo. O anunciante não será informado sobre quem fez a denúncia.',
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: reason,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Motivo'),
            items: reasons
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: saving
                ? null
                : (value) => setState(() => reason = value ?? reasons.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: details,
            enabled: !saving,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Detalhes adicionais',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Nesta versão do protótipo, a denúncia fica salva neste dispositivo para futura integração com a moderação.',
            style: TextStyle(fontSize: 12, color: Color(0xFF766A62)),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context, false),
        child: const Text('Cancelar'),
      ),
      FilledButton.icon(
        onPressed: saving ? null : _save,
        icon: const Icon(Icons.flag_outlined),
        label: Text(saving ? 'Salvando...' : 'Registrar denúncia'),
      ),
    ],
  );
}

class _PetTimeline extends StatelessWidget {
  const _PetTimeline({required this.store, required this.pet});

  final AppStore store;
  final Pet pet;

  @override
  Widget build(BuildContext context) {
    final sightings = [...pet.sightings]
      ..sort((a, b) => b.time.compareTo(a.time));
    final eventTime = pet.eventTime ?? pet.time;
    final eventTitle = pet.status == PetStatus.found
        ? 'Animal encontrado'
        : 'Desaparecimento informado';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Linha do tempo',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
            if (sightings.isNotEmpty)
              Text(
                '${sightings.length} ${sightings.length == 1 ? 'avistamento' : 'avistamentos'}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF766A62)),
              ),
          ],
        ),
        const SizedBox(height: 10),
        ...sightings.map(
          (sighting) => _TimelineItem(
            icon: Icons.visibility_outlined,
            iconColor: orange,
            title: sighting.location,
            date: dateTimeLabel(sighting.time),
            description: sighting.note,
            author: store.userById(sighting.authorId)?.name ?? 'Usuário',
            latitude: sighting.latitude,
            longitude: sighting.longitude,
          ),
        ),
        _TimelineItem(
          icon: pet.status == PetStatus.found
              ? Icons.pets_outlined
              : Icons.campaign_outlined,
          iconColor: const Color(0xFF6D5A4E),
          title: eventTitle,
          date: dateTimeLabel(eventTime),
          description: pet.lastSeen,
          latitude: pet.latitude,
          longitude: pet.longitude,
        ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.date,
    this.description = '',
    this.author,
    this.latitude,
    this.longitude,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String date;
  final String description;
  final String? author;
  final double? latitude;
  final double? longitude;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0E6DE)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: .12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF766A62),
                    ),
                  ),
                  if (description.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(description),
                  ],
                  if (author != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Informado por $author',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF6D5A4E),
                      ),
                    ),
                  ],
                  if (latitude != null && longitude != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => openMapLocation(latitude!, longitude!),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Ver ponto no mapa'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AddSightingDialog extends StatefulWidget {
  const _AddSightingDialog({required this.store, required this.pet});

  final AppStore store;
  final Pet pet;

  @override
  State<_AddSightingDialog> createState() => _AddSightingDialogState();
}

class _AddSightingDialogState extends State<_AddSightingDialog> {
  final location = TextEditingController();
  final note = TextEditingController();
  DateTime sightingTime = DateTime.now();
  LatLng? selectedLocation;
  bool saving = false;

  @override
  void dispose() {
    location.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: sightingTime,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (value == null || !mounted) return;
    setState(() {
      sightingTime = DateTime(
        value.year,
        value.month,
        value.day,
        sightingTime.hour,
        sightingTime.minute,
      );
    });
  }

  Future<void> _chooseTime() async {
    final value = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(sightingTime),
    );
    if (value == null || !mounted) return;
    setState(() {
      sightingTime = DateTime(
        sightingTime.year,
        sightingTime.month,
        sightingTime.day,
        value.hour,
        value.minute,
      );
    });
  }

  Future<void> _save() async {
    if (location.text.trim().isEmpty || saving) return;
    setState(() => saving = true);
    final saved = await _performStoreAction(
      context,
      () => widget.store.addSighting(
        petId: widget.pet.id,
        location: location.text,
        note: note.text,
        time: sightingTime.millisecondsSinceEpoch,
        latitude: selectedLocation?.latitude,
        longitude: selectedLocation?.longitude,
      ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context);
    } else {
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Registrar avistamento'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: location,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Local do avistamento *',
              hintText: 'Rua, praça ou ponto de referência',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 12),
          LocationPickerCard(
            value: selectedLocation,
            title: 'Marcar avistamento no mapa',
            onChanged: (value) => setState(() => selectedLocation = value),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: note,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Observação',
              hintText: 'Direção, comportamento ou outro detalhe',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(
                    '${sightingTime.day.toString().padLeft(2, '0')}/'
                    '${sightingTime.month.toString().padLeft(2, '0')}/'
                    '${sightingTime.year}',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _chooseTime,
                  icon: const Icon(Icons.schedule_outlined, size: 18),
                  label: Text(
                    '${sightingTime.hour.toString().padLeft(2, '0')}:'
                    '${sightingTime.minute.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: saving || location.text.trim().isEmpty ? null : _save,
        child: Text(saving ? 'Salvando...' : 'Salvar'),
      ),
    ],
  );
}
