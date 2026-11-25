part of 'main.dart';

const _defaultMapCenter = LatLng(-7.1195, -34.8450);
const _cartoKey = String.fromEnvironment('CARTO_API_KEY');

class _BasemapTiles extends StatefulWidget {
  const _BasemapTiles();
  @override
  State<_BasemapTiles> createState() => _BasemapTilesState();
}

class _BasemapTilesState extends State<_BasemapTiles> {
  bool failed = false;
  int attempt = 0;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      TileLayer(
        key: ValueKey(attempt),
        urlTemplate: _cartoKey.isEmpty
            ? 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'
            : 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png?key=$_cartoKey',
        userAgentPackageName: 'com.buscapet.app',
        maxNativeZoom: 19,
        errorTileCallback: (_, _, _) {
          if (!failed && mounted) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => failed = true);
            });
          }
        },
      ),
      if (failed)
        Positioned(
          top: 8,
          left: 8,
          right: 8,
          child: Material(
            borderRadius: BorderRadius.circular(12),
            color: const Color(0xFFFFF3D9),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Não foi possível carregar parte do mapa. Verifique sua conexão.',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tentar novamente',
                    onPressed: () => setState(() {
                      failed = false;
                      attempt++;
                    }),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
          ),
        ),
      if (_cartoKey.isNotEmpty)
        Positioned(
          bottom: 0,
          left: 0,
          child: ColoredBox(
            color: Colors.white,
            child: TextButton(
              onPressed: () =>
                  launchUrl(Uri.parse('https://carto.com/attribution/')),
              child: const Text('© CARTO'),
            ),
          ),
        ),
    ],
  );
}

class _MapZoomControls extends StatelessWidget {
  const _MapZoomControls();
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topRight,
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final step in [1.0, -1.0])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: FloatingActionButton.small(
                heroTag: null,
                tooltip: step > 0 ? 'Aproximar mapa' : 'Afastar mapa',
                onPressed: () {
                  final camera = MapCamera.of(context);
                  MapController.of(context)
                      .move(camera.center, (camera.zoom + step).clamp(3, 19));
                },
                child: Icon(step > 0 ? Icons.add : Icons.remove),
              ),
            ),
        ],
      ),
    ),
  );
}

Future<void> openMapLocation(double latitude, double longitude) => launchUrl(
  Uri.parse(
    'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude#map=17/$latitude/$longitude',
  ),
  mode: LaunchMode.externalApplication,
);

class LocationPickerCard extends StatelessWidget {
  const LocationPickerCard({
    super.key,
    required this.value,
    required this.title,
    required this.onChanged,
  });

  final LatLng? value;
  final String title;
  final ValueChanged<LatLng?> onChanged;

  Future<void> _openPicker(BuildContext context) async {
    final selected = await showModalBottomSheet<LatLng>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _MapPickerSheet(initialValue: value),
    );
    if (selected != null) onChanged(selected);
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
              Icon(
                value == null
                    ? Icons.add_location_alt_outlined
                    : Icons.location_on,
                color: value == null ? orange : statusFound,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      value == null
                          ? 'Opcional — toque para escolher um ponto'
                          : 'Localização adicionada ao anúncio',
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openPicker(context),
                  icon: const Icon(Icons.map_outlined),
                  label: Text(value == null ? 'Escolher no mapa' : 'Alterar'),
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Remover localização',
                  onPressed: () => onChanged(null),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}

class _MapPickerSheet extends StatefulWidget {
  const _MapPickerSheet({this.initialValue});

  final LatLng? initialValue;

  @override
  State<_MapPickerSheet> createState() => _MapPickerSheetState();
}

class _MapPickerSheetState extends State<_MapPickerSheet> {
  final controller = MapController();
  late LatLng selected;
  bool locating = false;
  String? error;

  @override
  void initState() {
    super.initState();
    selected = widget.initialValue ?? _defaultMapCenter;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    if (locating) return;
    setState(() {
      locating = true;
      error = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Ative a localização do aparelho para continuar.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw Exception('A permissão de localização não foi concedida.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'A localização foi bloqueada. Libere a permissão nas configurações do aplicativo.',
        );
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => selected = point);
      controller.move(point, 16);
    } catch (exception) {
      if (!mounted) return;
      final message = exception.toString().replaceFirst('Exception: ', '');
      setState(() => error = message);
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .86,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Escolher localização',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        Expanded(
          child: FlutterMap(
            mapController: controller,
            options: MapOptions(
              initialCenter: selected,
              initialZoom: widget.initialValue == null ? 12 : 16,
              onTap: (_, point) => setState(() {
                selected = point;
                error = null;
              }),
            ),
            children: _mapLayers(selected),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text(
                'Toque no mapa para ajustar o marcador. Para proteger sua privacidade, prefira um ponto aproximado e evite marcar uma residência.',
                style: TextStyle(fontSize: 12, color: Color(0xFF766A62)),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!, style: const TextStyle(color: statusLost)),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: locating ? null : _useCurrentLocation,
                      icon: locating
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: Text(
                        locating ? 'Localizando...' : 'Usar meu local',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.pop(context, selected),
                      icon: const Icon(Icons.check),
                      label: const Text('Confirmar ponto'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class PetsMapPage extends StatelessWidget {
  const PetsMapPage({super.key, required this.pets, required this.onOpenPet});

  final List<Pet> pets;
  final ValueChanged<String> onOpenPet;

  @override
  Widget build(BuildContext context) {
    final mappedPets = pets
        .where((pet) => pet.latitude != null && pet.longitude != null)
        .toList();
    final center = mappedPets.isEmpty
        ? _defaultMapCenter
        : LatLng(mappedPets.first.latitude!, mappedPets.first.longitude!);

    return Scaffold(
      appBar: AppBar(title: const Text('Animais no mapa')),
      body: FlutterMap(
        options: MapOptions(initialCenter: center, initialZoom: 12),
        children: [
          const _BasemapTiles(),
          const _MapZoomControls(),
          MarkerLayer(
            markers: mappedPets
                .map(
                  (pet) => Marker(
                    point: LatLng(pet.latitude!, pet.longitude!),
                    width: 54,
                    height: 54,
                    alignment: Alignment.topCenter,
                    child: Semantics(
                      button: true,
                      label: 'Abrir anúncio de ${pet.name}',
                      child: GestureDetector(
                        onTap: () => onOpenPet(pet.id),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: pet.status == PetStatus.lost
                                  ? statusLost
                                  : pet.status == PetStatus.found
                                  ? statusFound
                                  : statusReunited,
                              width: 3,
                            ),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 6),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              speciesEmoji(pet.species),
                              style: const TextStyle(fontSize: 25),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          RichAttributionWidget(
            showFlutterMapAttribution: false,
            attributions: [
              TextSourceAttribution(
                'OpenStreetMap contributors',
                onTap: () => launchUrl(
                  Uri.parse('https://www.openstreetmap.org/copyright'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PetLocationMap extends StatelessWidget {
  const PetLocationMap({
    super.key,
    required this.latitude,
    required this.longitude,
    this.title = 'Localização aproximada',
  });

  final double latitude;
  final double longitude;
  final String title;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(latitude, longitude);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 210,
            child: IgnorePointer(
              child: FlutterMap(
                options: MapOptions(initialCenter: point, initialZoom: 16),
                children: _mapLayers(point),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => openMapLocation(latitude, longitude),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Abrir mapa'),
          ),
        ),
      ],
    );
  }
}

List<Widget> _mapLayers(LatLng point) => [
  const _BasemapTiles(),
  MarkerLayer(
    markers: [
      Marker(
        point: point,
        width: 52,
        height: 52,
        alignment: Alignment.topCenter,
        child: const Icon(Icons.location_pin, size: 48, color: statusLost),
      ),
    ],
  ),
  RichAttributionWidget(
    showFlutterMapAttribution: false,
    attributions: [
      TextSourceAttribution(
        'OpenStreetMap contributors',
        onTap: () =>
            launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
      ),
    ],
  ),
  const _MapZoomControls(),
];
