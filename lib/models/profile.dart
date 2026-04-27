class Profile {
  final String userName;
  final String breed;
  final String dogName;
  final String color;
  final String difficulty;
  final double weight;
  final int points;
  final List<String> ownedItems;
  final Map<String, String> equippedItems; // slot → itemId

  const Profile({
    required this.userName,
    required this.breed,
    required this.dogName,
    required this.color,
    required this.difficulty,
    this.weight = 65.0,
    this.points = 0,
    this.ownedItems = const [],
    this.equippedItems = const {},
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        userName: json['userName'] as String,
        breed: json['breed'] as String,
        dogName: json['dogName'] as String,
        color: json['color'] as String,
        difficulty: json['difficulty'] as String,
        weight: (json['weight'] as num?)?.toDouble() ?? 65.0,
        points: (json['points'] as int?) ?? 0,
        ownedItems: (json['ownedItems'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        equippedItems: (json['equippedItems'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v as String)) ??
            {},
      );

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'breed': breed,
        'dogName': dogName,
        'color': color,
        'difficulty': difficulty,
        'weight': weight,
        'points': points,
        'ownedItems': ownedItems,
        'equippedItems': equippedItems,
      };

  double get met {
    switch (difficulty) {
      case 'walk':
        return 3.5;
      case 'jog':
        return 7.0;
      case 'sprint':
        return 11.0;
      default:
        return 7.0;
    }
  }

  int calcCalories(int elapsedSeconds) =>
      (met * weight * (elapsedSeconds / 3600)).round();

  Profile copyWith({
    int? points,
    List<String>? ownedItems,
    Map<String, String>? equippedItems,
  }) =>
      Profile(
        userName: userName,
        breed: breed,
        dogName: dogName,
        color: color,
        difficulty: difficulty,
        weight: weight,
        points: points ?? this.points,
        ownedItems: ownedItems ?? this.ownedItems,
        equippedItems: equippedItems ?? this.equippedItems,
      );
}
