// lib/models/user_profile.dart

/// Define el tipo de personalidad detectado por la IA de Quitok.
enum PersonalityType {
  emocional, // necesita apoyo afectivo
  reflexivo, // responde a mensajes calmados y racionales
  competitivo, // le motiva el reto y el progreso
  social, // sensible a la conexión social
  neutral, // valor por defecto
}

/// Define el objetivo principal de motivación del usuario.
enum MotivationGoal {
  reducirUso, // objetivo general por defecto
  mejorarSueno, // (antes mejorarSueño)
  concentracion, // para mejorar foco
}

class UserProfile {
  final String? name;
  final int? age;
  final double? hoursPerDay;
  final String gender; // "femenino" | "masculino" | "neutral"
  final PersonalityType personality;
  final MotivationGoal motivation;

  const UserProfile({
    required this.name,
    required this.age,
    required this.hoursPerDay,
    required this.gender,
    required this.personality,
    required this.motivation,
  });

  UserProfile copyWith({
    String? name,
    int? age,
    double? hoursPerDay,
    String? gender,
    PersonalityType? personality,
    MotivationGoal? motivation,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      hoursPerDay: hoursPerDay ?? this.hoursPerDay,
      gender: gender ?? this.gender,
      personality: personality ?? this.personality,
      motivation: motivation ?? this.motivation,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'age': age,
        'hoursPerDay': hoursPerDay,
        'gender': gender,
        'personality': personality.name,
        'motivation': motivation.name,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] as String?,
      age: json['age'] as int?,
      hoursPerDay: (json['hoursPerDay'] as num?)?.toDouble(),
      gender: (json['gender'] as String?) ?? 'neutral',
      personality: _personalityFrom(json['personality'] as String?),
      motivation: _motivationFrom(json['motivation'] as String?),
    );
  }

  static PersonalityType _personalityFrom(String? v) {
    switch (v) {
      case 'emocional':
        return PersonalityType.emocional;
      case 'reflexivo':
        return PersonalityType.reflexivo;
      case 'competitivo':
        return PersonalityType.competitivo;
      case 'social':
        return PersonalityType.social;
      default:
        return PersonalityType.neutral;
    }
  }

  static MotivationGoal _motivationFrom(String? v) {
    switch (v) {
      case 'mejorarSueno':
        return MotivationGoal.mejorarSueno;
      case 'concentracion':
        return MotivationGoal.concentracion;
      default:
        return MotivationGoal.reducirUso;
    }
  }
}
