/// Mallow's data model. Everything is plain JSON so it can live in
/// SharedPreferences on the device — no server, no account.
library;

enum EventKind { feed, sleep, diaper, pump, tummy, growth, food }

enum DiaperType { wet, soiled, both }

enum FoodReaction { liked, okay, unsure, reaction }

extension EventKindX on EventKind {
  String get label => switch (this) {
        EventKind.feed => 'Feed',
        EventKind.sleep => 'Sleep',
        EventKind.diaper => 'Diaper',
        EventKind.pump => 'Pump',
        EventKind.tummy => 'Tummy time',
        EventKind.growth => 'Growth',
        EventKind.food => 'Food',
      };

  /// Lower-case noun used in sentences: "Feed updated."
  String get noun => switch (this) {
        EventKind.feed => 'feed',
        EventKind.sleep => 'sleep',
        EventKind.diaper => 'diaper',
        EventKind.pump => 'pump',
        EventKind.tummy => 'tummy time',
        EventKind.growth => 'measurement',
        EventKind.food => 'food',
      };

  String get icon => switch (this) {
        EventKind.feed => 'bottle',
        EventKind.sleep => 'sleep',
        EventKind.diaper => 'diaper',
        EventKind.pump => 'pump',
        EventKind.tummy => 'tummy',
        EventKind.growth => 'growth',
        EventKind.food => 'food',
      };
}

extension DiaperTypeX on DiaperType {
  String get label => switch (this) {
        DiaperType.wet => 'Wet',
        DiaperType.soiled => 'Soiled',
        DiaperType.both => 'Wet + soiled',
      };

  /// Used in the compact meta line: "wet", "soiled", "both".
  String get lowerLabel => switch (this) {
        DiaperType.wet => 'wet',
        DiaperType.soiled => 'soiled',
        DiaperType.both => 'both',
      };

  String get hint => switch (this) {
        DiaperType.wet => 'clear or pale',
        DiaperType.soiled => 'poo',
        DiaperType.both => 'wet + soiled',
      };
}

extension FoodReactionX on FoodReaction {
  String get label => switch (this) {
        FoodReaction.liked => 'Liked',
        FoodReaction.okay => 'Okay',
        FoodReaction.unsure => 'Unsure',
        FoodReaction.reaction => 'Reaction',
      };

  String get lowerLabel => switch (this) {
        FoodReaction.liked => 'liked',
        FoodReaction.okay => 'okay',
        FoodReaction.unsure => 'unsure',
        FoodReaction.reaction => 'reaction',
      };
}

class BabyProfile {
  const BabyProfile({
    required this.name,
    required this.birthDate,
    required this.caregiver,
  });

  final String name;
  final DateTime birthDate;
  final String caregiver;

  /// Two characters for the avatar circle. Falls back to "ME".
  String get initials {
    final letters = caregiver.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    if (letters.isEmpty) return 'ME';
    return letters.length <= 2 ? letters : letters.substring(0, 2);
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'birthDate': birthDate.toIso8601String(),
        'caregiver': caregiver,
      };

  static BabyProfile? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name'];
    final birth = raw['birthDate'];
    final caregiver = raw['caregiver'];
    if (name is! String || birth is! String || caregiver is! String) {
      return null;
    }
    final parsed = DateTime.tryParse(birth);
    if (parsed == null) return null;
    final cleanName = name.trim();
    if (cleanName.isEmpty) return null;
    return BabyProfile(
      name: cleanName,
      birthDate: parsed,
      caregiver: caregiver.trim().isEmpty ? 'ME' : caregiver.trim(),
    );
  }
}

class BabyEvent {
  const BabyEvent({
    required this.id,
    required this.kind,
    required this.at,
    this.amountMl,
    this.durationMin,
    this.diaperType,
    this.weightKg,
    this.heightCm,
    this.headCm,
    this.foodName,
    this.foodReaction,
    this.foodAllergen = false,
  });

  final String id;
  final EventKind kind;

  /// Feeds / pump / tummy / diaper / food: when it happened.
  /// Sleep: when the baby woke up. Growth: when it was measured.
  final DateTime at;

  final int? amountMl; // feed, pump
  final int? durationMin; // sleep, tummy
  final DiaperType? diaperType;
  final double? weightKg;
  final double? heightCm;
  final double? headCm;
  final String? foodName;
  final FoodReaction? foodReaction;
  final bool foodAllergen;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'at': at.toIso8601String(),
        if (amountMl != null) 'amountMl': amountMl,
        if (durationMin != null) 'durationMin': durationMin,
        if (diaperType != null) 'diaperType': diaperType!.name,
        if (weightKg != null) 'weightKg': weightKg,
        if (heightCm != null) 'heightCm': heightCm,
        if (headCm != null) 'headCm': headCm,
        if (foodName != null) 'foodName': foodName,
        if (foodReaction != null) 'foodReaction': foodReaction!.name,
        if (foodAllergen) 'foodAllergen': true,
      };

  static BabyEvent? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final kindName = raw['kind'];
    final atRaw = raw['at'];
    if (id is! String || kindName is! String || atRaw is! String) return null;
    EventKind? kind;
    for (final k in EventKind.values) {
      if (k.name == kindName) kind = k;
    }
    final at = DateTime.tryParse(atRaw);
    if (kind == null || at == null) return null;

    T? pick<T>(String key, T Function(Object v) parse) {
      final value = raw[key];
      if (value == null) return null;
      try {
        return parse(value);
      } catch (_) {
        return null;
      }
    }

    DiaperType? diaper;
    final diaperRaw = raw['diaperType'];
    if (diaperRaw is String) {
      for (final d in DiaperType.values) {
        if (d.name == diaperRaw) diaper = d;
      }
    }
    FoodReaction? reaction;
    final reactionRaw = raw['foodReaction'];
    if (reactionRaw is String) {
      for (final r in FoodReaction.values) {
        if (r.name == reactionRaw) reaction = r;
      }
    }

    final event = BabyEvent(
      id: id,
      kind: kind,
      at: at,
      amountMl: pick('amountMl', (v) => (v as num).round()),
      durationMin: pick('durationMin', (v) => (v as num).round()),
      diaperType: diaper,
      weightKg: pick('weightKg', (v) => (v as num).toDouble()),
      heightCm: pick('heightCm', (v) => (v as num).toDouble()),
      headCm: pick('headCm', (v) => (v as num).toDouble()),
      foodName: raw['foodName'] is String ? raw['foodName'] as String : null,
      foodReaction: reaction,
      foodAllergen: raw['foodAllergen'] == true,
    );

    // Drop records that are structurally incomplete for their kind.
    switch (kind) {
      case EventKind.feed:
      case EventKind.pump:
        if (event.amountMl == null || event.amountMl! <= 0) return null;
      case EventKind.sleep:
      case EventKind.tummy:
        if (event.durationMin == null || event.durationMin! <= 0) return null;
      case EventKind.diaper:
        if (event.diaperType == null) return null;
      case EventKind.growth:
        if (event.weightKg == null &&
            event.heightCm == null &&
            event.headCm == null) {
          return null;
        }
      case EventKind.food:
        if (event.foodName == null || event.foodName!.trim().isEmpty) {
          return null;
        }
    }
    return event;
  }
}
