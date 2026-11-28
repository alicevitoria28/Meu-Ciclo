import 'dart:convert';

class Contact {
  final int? id;
  final String name;
  final String phone;
  final String relation;
  Contact({this.id, required this.name, required this.phone, this.relation = ''});
  Map<String, Object?> toMap() => {'id': id, 'name': name, 'phone': phone, 'relation': relation};
  factory Contact.fromMap(Map<String, Object?> m) => Contact(
        id: m['id'] as int?,
        name: m['name'] as String,
        phone: m['phone'] as String,
        relation: (m['relation'] as String?) ?? '',
      );
}

class Evidence {
  final int? id;
  final String type; // foto | audio
  final String title;
  final String path; // arquivo criptografado (.enc)
  final DateTime createdAt;
  final double? lat;
  final double? lng;
  Evidence({this.id, required this.type, required this.title, required this.path, required this.createdAt, this.lat, this.lng});
  Map<String, Object?> toMap() => {
        'id': id,
        'type': type,
        'title': title,
        'path': path,
        'created_at': createdAt.toIso8601String(),
        'lat': lat,
        'lng': lng,
      };
  factory Evidence.fromMap(Map<String, Object?> m) => Evidence(
        id: m['id'] as int?,
        type: m['type'] as String,
        title: m['title'] as String,
        path: m['path'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
        lat: m['lat'] as double?,
        lng: m['lng'] as double?,
      );
}

class Occurrence {
  final int? id;
  final DateTime date;
  final String kind;
  final String description;
  final int severity; // 1..5
  Occurrence({this.id, required this.date, required this.kind, required this.description, required this.severity});
  Map<String, Object?> toMap() => {
        'id': id,
        'date': date.toIso8601String(),
        'kind': kind,
        'description': description,
        'severity': severity,
      };
  factory Occurrence.fromMap(Map<String, Object?> m) => Occurrence(
        id: m['id'] as int?,
        date: DateTime.parse(m['date'] as String),
        kind: m['kind'] as String,
        description: m['description'] as String,
        severity: m['severity'] as int,
      );
}

class RiskAssessment {
  final int? id;
  final DateTime date;
  final int score; // 0..100
  final String level;
  final Map<String, int> byCategory; // 0..100
  RiskAssessment({this.id, required this.date, required this.score, required this.level, required this.byCategory});
  Map<String, Object?> toMap() => {
        'id': id,
        'date': date.toIso8601String(),
        'score': score,
        'level': level,
        'by_category': jsonEncode(byCategory),
      };
  factory RiskAssessment.fromMap(Map<String, Object?> m) => RiskAssessment(
        id: m['id'] as int?,
        date: DateTime.parse(m['date'] as String),
        score: m['score'] as int,
        level: m['level'] as String,
        byCategory: (jsonDecode(m['by_category'] as String) as Map).map((k, v) => MapEntry(k as String, v as int)),
      );
}

class CycleLog {
  final int? id;
  final DateTime date;
  final String flow; // nenhum | leve | medio | intenso
  final List<String> symptoms;
  final String mood;
  CycleLog({this.id, required this.date, this.flow = 'nenhum', this.symptoms = const [], this.mood = ''});
  Map<String, Object?> toMap() => {
        'id': id,
        'date': DateTime(date.year, date.month, date.day).toIso8601String(),
        'flow': flow,
        'symptoms': jsonEncode(symptoms),
        'mood': mood,
      };
  factory CycleLog.fromMap(Map<String, Object?> m) => CycleLog(
        id: m['id'] as int?,
        date: DateTime.parse(m['date'] as String),
        flow: m['flow'] as String,
        symptoms: (jsonDecode(m['symptoms'] as String) as List).cast<String>(),
        mood: (m['mood'] as String?) ?? '',
      );
}
