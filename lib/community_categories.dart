import 'models.dart';

import 'package:flutter/material.dart';

IconData categoryIcon(String category) => switch (category) {
  'Desaparecidos' => Icons.search,
  'Encontrados' => Icons.pets,
  'Avistamentos' => Icons.visibility_outlined,
  'Cuidados' => Icons.health_and_safety_outlined,
  'Adoção responsável' => Icons.home_outlined,
  'Campanhas' => Icons.campaign_outlined,
  'Novidades' => Icons.newspaper_outlined,
  _ => Icons.forum_outlined,
};

final communityCategories = [
  'Todos',
  ...CommunityPostCategory.values.map((category) => category.label),
];

const _legacySearchPosts = {
  's3': 'Encontrados',
  's4': 'Desaparecidos',
  's5': 'Desaparecidos',
  'demo-encontro': 'Encontrados',
};
final _lostHeading = RegExp(
  r'^(?:(?:animal|pet)\s+)?(?:perdid[oa]|desaparecid[oa])\b',
);
final _foundHeading = RegExp(
  r'^(?:(?:animal|pet)\s+)?(?:encontrad[oa]|achad[oa])\b',
);
final _sightingHeading = RegExp(r'^avistamento\b');

String postCategory(PetPost post) {
  final explicit = post.communityCategory;
  if (explicit != null) return explicit.label;
  final legacy = _legacySearchPosts[post.id];
  if (legacy != null) return legacy;

  final text = post.text.trimLeft().toLowerCase();
  if (_lostHeading.hasMatch(text)) return 'Desaparecidos';
  if (_foundHeading.hasMatch(text) || text.startsWith('reencontro:')) {
    return 'Encontrados';
  }
  if (_sightingHeading.hasMatch(text)) return 'Avistamentos';
  if (text.contains('adoção')) return 'Adoção responsável';
  if (text.contains('campanha') || text.contains('mutirão')) return 'Campanhas';
  if (text.contains('novidades')) return 'Novidades';
  if (text.contains('cuidados') ||
      text.contains('passeio seguro') ||
      text.startsWith('dica:')) {
    return 'Cuidados';
  }
  return CommunityPostCategory.news.label;
}

List<PetPost> latestPostsByAuthor(Iterable<PetPost> posts) {
  final latestByAuthor = <String, PetPost>{};
  for (final post in posts) {
    final existing = latestByAuthor[post.authorId];
    if (existing == null || post.time > existing.time) {
      latestByAuthor[post.authorId] = post;
    }
  }
  return latestByAuthor.values.toList()
    ..sort((first, second) => second.time.compareTo(first.time));
}
