class Profile {
  final String userName;
  final String breed;
  final String dogName;
  final String color;
  final String difficulty;
  final double weight; // kg

  const Profile({
    required this.userName,
    required this.breed,
    required this.dogName,
    required this.color,
    required this.difficulty,
    this.weight = 65.0,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        userName: json['userName'] as String,
        breed: json['breed'] as String,
        dogName: json['dogName'] as String,
        color: json['color'] as String,
        difficulty: json['difficulty'] as String,
        weight: (json['weight'] as num?)?.toDouble() ?? 65.0,
      );

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'breed': breed,
        'dogName': dogName,
        'color': color,
        'difficulty': difficulty,
        'weight': weight,
      };

  // MET 값 (METs of Physical Activities)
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
}
