// lib/services/profile_service.dart
import 'package:hive_flutter/hive_flutter.dart';
import '../models/user_profile.dart';

class ProfileService {
  static final ProfileService _instance = ProfileService._internal();
  factory ProfileService() => _instance;
  ProfileService._internal();

  late Box<dynamic> _box;

  Future<void> init() async {
    // Hive.initFlutter() ya se hace en main.dart
    _box = await Hive.openBox('userData');
  }

  /// Crea un perfil por defecto si no existe, usando datos ya guardados.
  Future<void> ensureDefaultProfile() async {
    final existing = _box.get('userProfile');
    if (existing != null) return;

    final String? name = _box.get('name');
    final int? age = _box.get('age');
    final double? hours = _toDouble(_box.get('hours'));
    final String gender = (_box.get('gender') as String?) ?? 'neutral';

    final personality =
        _inferPersonality(age: age, hoursPerDay: hours, gender: gender);
    final profile = UserProfile(
      name: name,
      age: age,
      hoursPerDay: hours,
      gender: gender,
      personality: personality,
      motivation: MotivationGoal.reducirUso,
    );

    await saveProfile(profile);
  }

  UserProfile? getProfile() {
    final data = _box.get('userProfile');
    if (data is Map) {
      return UserProfile.fromJson(Map<String, dynamic>.from(data));
    }
    return null;
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _box.put('userProfile', profile.toJson());
  }

  /// Heurística inicial muy simple (Sesión 1):
  /// - >= 3 h/día → emocional (necesita acompañamiento cálido)
  /// - 1–3 h/día → reflexivo (mensajes calmados y claros)
  /// - < 1 h/día → competitivo (refuerzo de logro)
  PersonalityType _inferPersonality(
      {int? age, double? hoursPerDay, String? gender}) {
    final h = hoursPerDay ?? 0.0;
    if (h >= 3.0) return PersonalityType.emocional;
    if (h >= 1.0) return PersonalityType.reflexivo;
    return PersonalityType.competitivo;
  }

  double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) {
      return double.tryParse(v);
    }
    return null;
  }
}
