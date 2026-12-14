import 'dart:convert';

/// Velinin seçtiği, çocuğun en olumlu tepki verdiği yapay zeka ses tonu.
/// Adım 3'te TTS konfigürasyonuna ve system prompt'a yansıtılacak.
enum VoiceTone {
  compassionate('Şefkatli'),
  energetic('Enerjik'),
  calm('Sakin');

  const VoiceTone(this.label);

  final String label;
}

class ChildProfile {
  const ChildProfile({
    required this.name,
    this.triggers = const [],
    this.calmingItems = const [],
    this.voiceTone = VoiceTone.compassionate,
    this.ageGroup,
    this.interests = const [],
    this.communicationLevel,
    this.primaryFocus,
    this.educationEnvironment,
    this.highSensitivitySound = false,
    this.highSensitivityVisual = false,
  });

  final String name;

  /// Fobiler ve tetikleyiciler (örn. "Yüksek ses", "Kalabalık").
  final List<String> triggers;

  /// Çocuğu sakinleştiren şeyler (örn. "Annesinin sesi", "Klasik müzik").
  final List<String> calmingItems;

  final VoiceTone voiceTone;

  /// Yaş Grubu (örn. "3-5 Yaş", "6-8 Yaş", "9-12 Yaş", "13+ Yaş")
  final String? ageGroup;

  /// Sevdiği temalar / pekiştireçler (örn. "Hayvanlar", "Arabalar", "Uzay")
  final List<String> interests;

  /// İletişim / konuşma düzeyi
  final String? communicationLevel;

  /// Öncelikli gelişim ve destek alanı
  final String? primaryFocus;

  /// Eğitim ortamı (örn. "Özel Eğitim Merkezi", "Kaynaştırma Okulu", "Evde Destek")
  final String? educationEnvironment;

  /// Duyusal hassasiyet: Yüksek ses
  final bool highSensitivitySound;

  /// Duyusal hassasiyet: Hareketli animasyonlar
  final bool highSensitivityVisual;

  ChildProfile copyWith({
    String? name,
    List<String>? triggers,
    List<String>? calmingItems,
    VoiceTone? voiceTone,
    String? ageGroup,
    List<String>? interests,
    String? communicationLevel,
    String? primaryFocus,
    String? educationEnvironment,
    bool? highSensitivitySound,
    bool? highSensitivityVisual,
  }) {
    return ChildProfile(
      name: name ?? this.name,
      triggers: triggers ?? this.triggers,
      calmingItems: calmingItems ?? this.calmingItems,
      voiceTone: voiceTone ?? this.voiceTone,
      ageGroup: ageGroup ?? this.ageGroup,
      interests: interests ?? this.interests,
      communicationLevel: communicationLevel ?? this.communicationLevel,
      primaryFocus: primaryFocus ?? this.primaryFocus,
      educationEnvironment: educationEnvironment ?? this.educationEnvironment,
      highSensitivitySound: highSensitivitySound ?? this.highSensitivitySound,
      highSensitivityVisual: highSensitivityVisual ?? this.highSensitivityVisual,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'triggers': triggers,
    'calmingItems': calmingItems,
    'voiceTone': voiceTone.name,
    if (ageGroup != null) 'ageGroup': ageGroup,
    'interests': interests,
    if (communicationLevel != null) 'communicationLevel': communicationLevel,
    if (primaryFocus != null) 'primaryFocus': primaryFocus,
    if (educationEnvironment != null) 'educationEnvironment': educationEnvironment,
    'highSensitivitySound': highSensitivitySound,
    'highSensitivityVisual': highSensitivityVisual,
  };

  factory ChildProfile.fromMap(Map<String, dynamic> map) {
    return ChildProfile(
      name: map['name'] as String? ?? '',
      triggers: List<String>.from(map['triggers'] as List? ?? const []),
      calmingItems: List<String>.from(map['calmingItems'] as List? ?? const []),
      voiceTone: VoiceTone.values.asNameMap()[map['voiceTone']] ??
          VoiceTone.compassionate,
      ageGroup: map['ageGroup'] as String?,
      interests: List<String>.from(map['interests'] as List? ?? const []),
      communicationLevel: map['communicationLevel'] as String?,
      primaryFocus: map['primaryFocus'] as String?,
      educationEnvironment: map['educationEnvironment'] as String?,
      highSensitivitySound: map['highSensitivitySound'] as bool? ?? false,
      highSensitivityVisual: map['highSensitivityVisual'] as bool? ?? false,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory ChildProfile.fromJson(String source) =>
      ChildProfile.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
