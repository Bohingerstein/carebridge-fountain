/// Typed models for Supabase rows (TRD §4). No `dynamic` beyond the JSON boundary.
library;

typedef Json = Map<String, Object?>;

enum MemberRole {
  organizer,
  caregiver,
  viewer;

  static MemberRole parse(Object? v) =>
      MemberRole.values.firstWhere((r) => r.name == v, orElse: () => MemberRole.viewer);
}

enum AttentionCategory {
  avoid,
  allergy,
  noCombine,
  other;

  static AttentionCategory parse(Object? v) => switch (v) {
        'avoid' => avoid,
        'allergy' => allergy,
        'no_combine' => noCombine,
        _ => other,
      };
}

enum AttentionSource {
  family,
  doctor;

  static AttentionSource parse(Object? v) => v == 'doctor' ? doctor : family;
}

class Profile {
  const Profile({required this.id, required this.fullName, this.color});

  final String id;
  final String fullName;
  final String? color;

  factory Profile.fromJson(Json j) => Profile(
        id: j['id']! as String,
        fullName: j['full_name']! as String,
        color: j['color'] as String?,
      );
}

class CareRecipient {
  const CareRecipient({
    required this.id,
    required this.name,
    this.relationLabel,
    this.birthYear,
    this.bloodType,
    this.familyDoctor,
    this.emergencyPhone,
  });

  final String id;
  final String name;
  final String? relationLabel;
  final int? birthYear;
  final String? bloodType;
  final String? familyDoctor;
  final String? emergencyPhone;

  factory CareRecipient.fromJson(Json j) => CareRecipient(
        id: j['id']! as String,
        name: j['name']! as String,
        relationLabel: j['relation_label'] as String?,
        birthYear: j['birth_year'] as int?,
        bloodType: j['blood_type'] as String?,
        familyDoctor: j['family_doctor'] as String?,
        emergencyPhone: j['emergency_phone'] as String?,
      );
}

/// The signed-in user's membership in a care circle.
class Membership {
  const Membership({
    required this.memberId,
    required this.role,
    required this.simpleMode,
    required this.isProfessional,
    required this.recipient,
    required this.profile,
  });

  final String memberId;
  final MemberRole role;
  final bool simpleMode;
  final bool isProfessional;
  final CareRecipient recipient;
  final Profile profile;

  bool get canWrite => role != MemberRole.viewer;
  bool get isOrganizer => role == MemberRole.organizer;

  factory Membership.fromJson(Json j) => Membership(
        memberId: j['id']! as String,
        role: MemberRole.parse(j['role']),
        simpleMode: j['simple_mode']! as bool,
        isProfessional: j['is_professional']! as bool,
        recipient: CareRecipient.fromJson(j['care_recipients']! as Json),
        profile: Profile.fromJson(j['profiles']! as Json),
      );
}

class AttentionItem {
  const AttentionItem({
    required this.id,
    required this.category,
    required this.text,
    required this.source,
  });

  final String id;
  final AttentionCategory category;
  final String text;
  final AttentionSource source;

  factory AttentionItem.fromJson(Json j) => AttentionItem(
        id: j['id']! as String,
        category: AttentionCategory.parse(j['category']),
        text: j['text']! as String,
        source: AttentionSource.parse(j['source']),
      );
}
