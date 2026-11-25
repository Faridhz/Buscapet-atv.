part of 'main.dart';

class PetCard extends StatelessWidget {
  const PetCard({
    super.key,
    required this.pet,
    required this.isFavorite,
    required this.onFavorite,
    required this.onTap,
    this.photoHeight = 190,
  });
  final Pet pet;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;
  final double photoHeight;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    margin: EdgeInsets.zero,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: Color(0xFFF0E6DE)),
    ),
    child: InkWell(
      hoverColor: Colors.black12,
      focusColor: Colors.black12,
      onTap: onTap,
      splashColor: orange.withValues(alpha: .08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            height: photoHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final imageSize = constraints.maxWidth < photoHeight
                        ? constraints.maxWidth
                        : photoHeight;
                    return Center(
                      child: SizedBox.square(
                        dimension: imageSize,
                        child: PetPhoto(
                          pet: pet,
                          height: imageSize,
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: StatusBadge(status: pet.status),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Material(
                    color: Colors.white.withValues(alpha: .92),
                    shape: const CircleBorder(),
                    elevation: 1,
                    child: IconButton(
                      tooltip: isFavorite
                          ? 'Remover dos favoritos'
                          : 'Adicionar aos favoritos',
                      onPressed: onFavorite,
                      icon: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFavorite
                            ? statusLost
                            : const Color(0xFF766A62),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        pet.name.trim().isEmpty ? 'Sem nome' : pet.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2C221E),
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: teal,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    pet.species,
                    if (pet.breed.isNotEmpty) pet.breed,
                  ].join(' • '),
                  style: const TextStyle(
                    color: Color(0xFF766A62),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 11),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: orange,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        pet.city.isEmpty ? 'Local não informado' : pet.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const Icon(
                      Icons.schedule_rounded,
                      size: 15,
                      color: Color(0xFF998B82),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      timeAgo(pet.time),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF766A62),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class PetPhoto extends StatelessWidget {
  const PetPhoto({
    super.key,
    required this.pet,
    this.height = 170,
    this.emojiSize = 56,
    this.fit,
  });
  final Pet pet;
  final double height;
  final double emojiSize;
  final BoxFit? fit;
  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: const Color(0xFFFFE3D1),
      child: Center(
        child: Text(
          speciesEmoji(pet.species),
          style: TextStyle(fontSize: emojiSize),
        ),
      ),
    );
    return SizedBox(
      width: double.infinity,
      height: height,
      child: pet.photo == null
          ? fallback
          : storedPhoto(
              pet.photo!,
              fit: fit ?? (kIsWeb ? BoxFit.contain : BoxFit.cover),
              fallback: fallback,
            ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.user,
    this.size = 40,
    this.photoOverride,
    this.nameOverride,
  });
  final PetUser? user;
  final double size;
  final String? photoOverride;
  final String? nameOverride;
  @override
  Widget build(BuildContext context) {
    final path = photoOverride ?? user?.photo;
    final displayName = nameOverride ?? user?.name ?? '?';
    final fallback = ColoredBox(
      color: const Color(0xFFFFE3D1),
      child: Center(
        child: Text(
          displayName.isEmpty ? '?' : displayName[0].toUpperCase(),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: orangeDark,
            fontSize: size * .42,
          ),
        ),
      ),
    );
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: path == null
            ? fallback
            : storedPhoto(path, fit: BoxFit.cover, fallback: fallback),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});
  final PetStatus status;
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      PetStatus.lost => statusLost,
      PetStatus.found => statusFound,
      PetStatus.reunited => statusReunited,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          statusLabel(status).toUpperCase(),
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.emoji, required this.message});
  final String emoji;
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(30),
    child: Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 48)),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF6D5A4E)),
        ),
      ],
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    ),
  );
}

class Stat extends StatelessWidget {
  const Stat({super.key, required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          color: orange,
        ),
      ),
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: Color(0xFF6D5A4E)),
      ),
    ],
  );
}
