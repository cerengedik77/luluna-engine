import 'dart:convert';

/// LuLuna kullanıcı geri bildirim modeli.
class AppFeedback {
  final String id;
  final int rating;
  final String category;
  final String comment;
  final DateTime createdAt;
  final String? userRole;
  final String? appVersion;

  const AppFeedback({
    required this.id,
    required this.rating,
    required this.category,
    required this.comment,
    required this.createdAt,
    this.userRole,
    this.appVersion,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'rating': rating,
        'category': category,
        'comment': comment,
        'createdAt': createdAt.toIso8601String(),
        if (userRole != null) 'userRole': userRole,
        if (appVersion != null) 'appVersion': appVersion,
      };

  factory AppFeedback.fromMap(Map<String, dynamic> map) => AppFeedback(
        id: map['id'] as String? ?? '',
        rating: (map['rating'] as num?)?.toInt() ?? 5,
        category: map['category'] as String? ?? 'Genel Memnuniyet',
        comment: map['comment'] as String? ?? '',
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
        userRole: map['userRole'] as String?,
        appVersion: map['appVersion'] as String?,
      );

  String toJson() => jsonEncode(toMap());

  factory AppFeedback.fromJson(String source) =>
      AppFeedback.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
