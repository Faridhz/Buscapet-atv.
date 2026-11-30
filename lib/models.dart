import 'dart:math';

enum PetStatus { lost, found, reunited }

String statusLabel(PetStatus status) => switch (status) {
  PetStatus.lost => 'Desaparecido',
  PetStatus.found => 'Encontrado',
  PetStatus.reunited => 'Encontrado',
};

String speciesEmoji(String species) => switch (species) {
  'Cachorro' => '🐶',
  'Gato' => '🐱',
  'Ave' => '🐦',
  'Jabuti' => '🐢',
  _ => '🐾',
};

String timeAgo(int milliseconds) {
  final seconds =
      max(0, DateTime.now().millisecondsSinceEpoch - milliseconds) ~/ 1000;
  if (seconds < 60) return 'agora';
  if (seconds < 3600) return 'há ${seconds ~/ 60} min';
  if (seconds < 86400) return 'há ${seconds ~/ 3600} h';
  return 'há ${seconds ~/ 86400} d';
}

String dateTimeLabel(int milliseconds) {
  final value = DateTime.fromMillisecondsSinceEpoch(milliseconds);
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(value.day)}/${two(value.month)}/${value.year} às '
      '${two(value.hour)}:${two(value.minute)}';
}

class PetUser {
  PetUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.city,
    this.bio = '',
    this.photo,
  });
  final String id;
  String name;
  final String email;
  final String password;
  String city;
  String bio;
  String? photo;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'password': password,
    'city': city,
    'bio': bio,
    'photo': photo ?? '',
  };
  factory PetUser.fromJson(Map<String, dynamic> json) => PetUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    password: json['password'] as String,
    city: (json['city'] ?? '') as String,
    bio: (json['bio'] ?? '') as String,
    photo: (json['photo'] as String?)?.isNotEmpty == true
        ? json['photo'] as String
        : null,
  );
}

class PetSighting {
  PetSighting({
    required this.id,
    required this.authorId,
    required this.location,
    required this.note,
    required this.time,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String authorId;
  final String location;
  final String note;
  final int time;
  double? latitude;
  double? longitude;

  Map<String, dynamic> toJson() => {
    'id': id,
    'authorId': authorId,
    'location': location,
    'note': note,
    'time': time,
    'latitude': latitude,
    'longitude': longitude,
  };

  factory PetSighting.fromJson(Map<String, dynamic> json) => PetSighting(
    id: json['id'] as String,
    authorId: json['authorId'] as String,
    location: (json['location'] ?? '') as String,
    note: (json['note'] ?? '') as String,
    time: (json['time'] ?? 0) as int,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );
}

class PetReport {
  PetReport({
    required this.id,
    required this.petId,
    required this.reporterId,
    required this.reason,
    required this.details,
    required this.time,
  });

  final String id;
  final String petId;
  final String reporterId;
  final String reason;
  final String details;
  final int time;

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'reporterId': reporterId,
    'reason': reason,
    'details': details,
    'time': time,
  };

  factory PetReport.fromJson(Map<String, dynamic> json) => PetReport(
    id: json['id'] as String,
    petId: json['petId'] as String,
    reporterId: json['reporterId'] as String,
    reason: (json['reason'] ?? '') as String,
    details: (json['details'] ?? '') as String,
    time: (json['time'] ?? 0) as int,
  );
}

class Pet {
  Pet({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.species,
    required this.breed,
    required this.description,
    required this.city,
    required this.lastSeen,
    required this.phone,
    required this.status,
    required this.time,
    this.photo,
    this.color = '',
    this.size = '',
    this.sex = '',
    this.age = '',
    this.collar = '',
    this.eventTime,
    this.latitude,
    this.longitude,
    List<PetSighting>? sightings,
  }) : sightings = sightings ?? [];
  final String id;
  final String ownerId;
  String name;
  String species;
  String breed;
  String description;
  String city;
  String lastSeen;
  String phone;
  String? photo;
  String color;
  String size;
  String sex;
  String age;
  String collar;
  int? eventTime;
  double? latitude;
  double? longitude;
  final List<PetSighting> sightings;
  PetStatus status;
  final int time;

  Map<String, dynamic> toJson() => {
    'id': id,
    'ownerId': ownerId,
    'name': name,
    'species': species,
    'breed': breed,
    'description': description,
    'city': city,
    'lastSeen': lastSeen,
    'phone': phone,
    'photo': photo ?? '',
    'color': color,
    'size': size,
    'sex': sex,
    'age': age,
    'collar': collar,
    'eventTime': eventTime,
    'latitude': latitude,
    'longitude': longitude,
    'sightings': sightings.map((item) => item.toJson()).toList(),
    'status': status.name,
    'time': time,
  };
  factory Pet.fromJson(Map<String, dynamic> json) => Pet(
    id: json['id'] as String,
    ownerId: json['ownerId'] as String,
    name: (json['name'] ?? '') as String,
    species: (json['species'] ?? 'Outro') as String,
    breed: (json['breed'] ?? '') as String,
    description: (json['description'] ?? '') as String,
    city: (json['city'] ?? '') as String,
    lastSeen: (json['lastSeen'] ?? '') as String,
    phone: (json['phone'] ?? '') as String,
    photo: (json['photo'] as String?)?.isNotEmpty == true
        ? json['photo'] as String
        : null,
    color: (json['color'] ?? '') as String,
    size: (json['size'] ?? '') as String,
    sex: (json['sex'] ?? '') as String,
    age: (json['age'] ?? '') as String,
    collar: (json['collar'] ?? '') as String,
    eventTime: json['eventTime'] as int?,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    sightings: (json['sightings'] as List? ?? [])
        .map(
          (item) =>
              PetSighting.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
    status: switch ((json['status'] ?? 'LOST').toString().toLowerCase()) {
      'found' => PetStatus.found,
      'reunited' => PetStatus.found,
      _ => PetStatus.lost,
    },
    time: (json['time'] ?? 0) as int,
  );
}

class PetComment {
  PetComment({
    required this.id,
    required this.authorId,
    required this.text,
    required this.time,
  });
  final String id;
  final String authorId;
  final String text;
  final int time;
  Map<String, dynamic> toJson() => {
    'id': id,
    'authorId': authorId,
    'text': text,
    'time': time,
  };
  factory PetComment.fromJson(Map<String, dynamic> json) => PetComment(
    id: json['id'] as String,
    authorId: json['authorId'] as String,
    text: json['text'] as String,
    time: (json['time'] ?? 0) as int,
  );
}

enum CommunityPostCategory {
  care('Cuidados'),
  adoption('Adoção responsável'),
  campaigns('Campanhas'),
  news('Novidades');

  const CommunityPostCategory(this.label);
  final String label;

  static CommunityPostCategory? fromJson(Object? value) {
    for (final category in values) {
      if (category.name == value) return category;
    }
    return null;
  }
}

class PetPost {
  PetPost({
    required this.id,
    required this.authorId,
    required this.text,
    required this.time,
    List<String>? likes,
    List<PetComment>? comments,
    this.photo,
    this.isPetGallery = false,
    this.communityCategory,
  }) : likes = likes ?? [],
       comments = comments ?? [];
  final String id;
  final String authorId;
  final String text;
  final String? photo;
  final bool isPetGallery;
  final CommunityPostCategory? communityCategory;
  final int time;
  final List<String> likes;
  final List<PetComment> comments;
  Map<String, dynamic> toJson() => {
    'id': id,
    'authorId': authorId,
    'text': text,
    'photo': photo ?? '',
    'isPetGallery': isPetGallery,
    if (communityCategory != null) 'communityCategory': communityCategory!.name,
    'time': time,
    'likes': likes,
    'comments': comments.map((e) => e.toJson()).toList(),
  };
  factory PetPost.fromJson(Map<String, dynamic> json) => PetPost(
    isPetGallery: json['isPetGallery'] == true,
    communityCategory: CommunityPostCategory.fromJson(
      json['communityCategory'],
    ),
    id: json['id'] as String,
    authorId: json['authorId'] as String,
    text: (json['text'] ?? '') as String,
    photo: (json['photo'] as String?)?.isNotEmpty == true
        ? json['photo'] as String
        : null,
    time: (json['time'] ?? 0) as int,
    likes: (json['likes'] as List? ?? []).map((e) => e.toString()).toList(),
    comments: (json['comments'] as List? ?? [])
        .map((e) => PetComment.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}
