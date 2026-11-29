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

  String get wire => this == noCombine ? 'no_combine' : name;
}

/// What a confirmed AI proposal does to the Dikkat Listesi.
enum AttentionOp {
  add,
  update,
  remove;

  static AttentionOp? parse(Object? v) => switch (v) {
        'attention' => add,
        'attention_update' => update,
        'attention_remove' => remove,
        _ => null,
      };

  String get wire => this == add ? 'attention' : 'attention_$name';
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

DateTime? _time(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();

class Member {
  const Member({required this.id, required this.userId, required this.name, required this.role, this.color, this.isProfessional = false});

  final String id;
  final String userId;
  final String name;
  final MemberRole role;
  final String? color;
  final bool isProfessional;

  factory Member.fromJson(Json j) {
    final profile = j['profiles']! as Json;
    return Member(
      id: j['id']! as String,
      userId: j['user_id']! as String,
      name: profile['full_name']! as String,
      color: profile['color'] as String?,
      role: MemberRole.parse(j['role']),
      isProfessional: j['is_professional'] as bool? ?? false,
    );
  }
}

/// One handover in the weekly schedule: from [weekday] [time], [memberId] is responsible.
class Handover {
  const Handover({required this.weekday, required this.minuteOfDay, required this.memberId});

  final int weekday;
  final int minuteOfDay;
  final String memberId;

  factory Handover.fromJson(Json j) {
    final parts = (j['handover_time']! as String).split(':');
    return Handover(
      weekday: j['weekday']! as int,
      minuteOfDay: int.parse(parts[0]) * 60 + int.parse(parts[1]),
      memberId: j['member_id']! as String,
    );
  }

  int get weekMinute => (weekday - 1) * 24 * 60 + minuteOfDay;
}

enum TaskType {
  task,
  appointment,
  supply,
  reportDeadline,
  observation;

  static TaskType parse(Object? v) => switch (v) {
        'appointment' => appointment,
        'supply' => supply,
        'report_deadline' => reportDeadline,
        'observation' => observation,
        _ => task,
      };

  String get wire => this == reportDeadline ? 'report_deadline' : name;
}

enum TaskStatus {
  pending,
  done,
  cancelled;

  static TaskStatus parse(Object? v) =>
      TaskStatus.values.firstWhere((s) => s.name == v, orElse: () => TaskStatus.pending);
}

class CareTask {
  const CareTask({
    required this.id,
    required this.type,
    required this.title,
    required this.status,
    required this.createdAt,
    required this.aiGenerated,
    this.dueAt,
    this.assigneeId,
    this.note,
    this.sourceMessageId,
    this.createdBy,
    this.confirmedBy,
    this.completedBy,
    this.completedAt,
  });

  final String id;
  final TaskType type;
  final String title;
  final TaskStatus status;
  final DateTime createdAt;
  final bool aiGenerated;
  final DateTime? dueAt;
  final String? assigneeId;
  final String? note;
  final String? sourceMessageId;
  final String? createdBy;
  final String? confirmedBy;
  final String? completedBy;
  final DateTime? completedAt;

  bool get isPending => status == TaskStatus.pending;

  factory CareTask.fromJson(Json j) => CareTask(
        id: j['id']! as String,
        type: TaskType.parse(j['type']),
        title: j['title']! as String,
        status: TaskStatus.parse(j['status']),
        createdAt: _time(j['created_at'])!,
        aiGenerated: j['ai_generated'] as bool? ?? false,
        dueAt: _time(j['due_at']),
        assigneeId: j['assignee_id'] as String?,
        note: j['note'] as String?,
        sourceMessageId: j['source_message_id'] as String?,
        createdBy: j['created_by'] as String?,
        confirmedBy: j['confirmed_by'] as String?,
        completedBy: j['completed_by'] as String?,
        completedAt: _time(j['completed_at']),
      );
}

enum DoseStatus {
  given,
  notGiven,
  skipped;

  static DoseStatus? parse(Object? v) => switch (v) {
        'given' => given,
        'not_given' => notGiven,
        'skipped' => skipped,
        _ => null,
      };

  String get wire => switch (this) { given => 'given', notGiven => 'not_given', skipped => 'skipped' };
}

class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.times,
    required this.isCritical,
    this.purpose,
    this.doseText,
    this.instructions,
    this.createdBy,
    this.createdAt,
  });

  final String id;
  final String name;
  final List<String> times;
  final bool isCritical;
  final DateTime? createdAt;

  /// What it is for, e.g. "Tansiyon ilacı"; [name] carries the strength.
  final String? purpose;
  final String? doseText;
  final String? instructions;
  final String? createdBy;

  factory Medication.fromJson(Json j) => Medication(
        id: j['id']! as String,
        name: j['name']! as String,
        times: ((j['times'] as List?) ?? const []).map((t) => (t as String).substring(0, 5)).toList(),
        isCritical: j['is_critical'] as bool? ?? false,
        purpose: j['purpose'] as String?,
        doseText: j['dose_text'] as String?,
        instructions: j['instructions'] as String?,
        createdBy: j['created_by'] as String?,
        createdAt: _time(j['created_at']),
      );
}

class DoseLog {
  const DoseLog({required this.id, required this.medicationId, required this.scheduledAt, this.status, this.markedBy, this.markedAt});

  final String id;
  final String medicationId;
  final DateTime scheduledAt;
  final DoseStatus? status;
  final String? markedBy;
  final DateTime? markedAt;

  factory DoseLog.fromJson(Json j) => DoseLog(
        id: j['id']! as String,
        medicationId: j['medication_id']! as String,
        scheduledAt: _time(j['scheduled_at'])!,
        status: DoseStatus.parse(j['status']),
        markedBy: j['marked_by'] as String?,
        markedAt: _time(j['marked_at']),
      );
}

/// A medication time today, with its log if one exists.
class DoseSlot {
  const DoseSlot({required this.medication, required this.scheduledAt, this.log});

  final Medication medication;
  final DateTime scheduledAt;
  final DoseLog? log;

  DoseStatus? get status => log?.status;
}

class CareMessage {
  const CareMessage({required this.id, required this.authorId, required this.body, required this.isVoice, required this.createdAt});

  final String id;
  final String authorId;
  final String body;
  final bool isVoice;
  final DateTime createdAt;

  factory CareMessage.fromJson(Json j) => CareMessage(
        id: j['id']! as String,
        authorId: j['author_id']! as String,
        body: j['body']! as String,
        isVoice: j['input_type'] == 'voice',
        createdAt: _time(j['created_at'])!,
      );
}

class ActivityEntry {
  const ActivityEntry({required this.action, required this.at, this.actorId, this.diff});

  final String action;
  final DateTime at;
  final String? actorId;
  final Json? diff;

  factory ActivityEntry.fromJson(Json j) => ActivityEntry(
        action: j['action']! as String,
        at: _time(j['at'])!,
        actorId: j['actor_id'] as String?,
        diff: j['diff'] as Json?,
      );

  /// For updates, the new value of [field] if it changed.
  Object? changed(String field) => ((diff?[field]) as Json?)?['new'];
}

/// One AI-proposed record (TRD §6.1), editable before confirmation.
class ProposalItem {
  const ProposalItem({
    required this.type,
    required this.title,
    this.dueAt,
    this.assigneeId,
    this.note,
    this.attentionCategory,
    this.attentionSource,
    this.attentionOp,
    this.attentionId,
  });

  final TaskType type;
  final String title;
  final DateTime? dueAt;
  final String? assigneeId;

  /// For an attention update or removal: the item's current text.
  final String? note;

  /// Set only for a Dikkat Listesi change (Karar #63, #64); [type] is then unused.
  final AttentionCategory? attentionCategory;
  final AttentionSource? attentionSource;
  final AttentionOp? attentionOp;
  final String? attentionId;

  bool get isAttention => attentionOp != null;

  ProposalItem copyWith({String? title, DateTime? dueAt, String? assigneeId, bool clearAssignee = false, bool clearDue = false}) =>
      ProposalItem(
        type: type,
        title: title ?? this.title,
        dueAt: clearDue ? null : (dueAt ?? this.dueAt),
        assigneeId: clearAssignee ? null : (assigneeId ?? this.assigneeId),
        note: note,
        attentionCategory: attentionCategory,
        attentionSource: attentionSource,
        attentionOp: attentionOp,
        attentionId: attentionId,
      );

  factory ProposalItem.fromJson(Json j) {
    final op = AttentionOp.parse(j['type']);
    final attention = op != null;
    return ProposalItem(
      type: TaskType.parse(j['type']),
      title: j['title']! as String,
      dueAt: _time(j['due_at']),
      assigneeId: j['assignee_member_id'] as String?,
      note: j['note'] as String?,
      attentionCategory: attention ? AttentionCategory.parse(j['attention_category']) : null,
      attentionSource: attention ? AttentionSource.parse(j['attention_source']) : null,
      attentionOp: op,
      attentionId: j['attention_id'] as String?,
    );
  }

  Json toJson() => {
        'type': attentionOp?.wire ?? type.wire,
        'title': title,
        'due_at': isAttention ? null : dueAt?.toUtc().toIso8601String(),
        'assignee_member_id': isAttention ? null : assigneeId,
        'note': note,
        'attention_category': attentionCategory?.wire,
        'attention_source': attentionSource?.name,
        'attention_id': attentionId,
      };
}

class Extraction {
  const Extraction({required this.id, required this.items, required this.questions});

  final String id;
  final List<ProposalItem> items;
  final List<String> questions;

  factory Extraction.fromResponse(Json j) {
    final proposal = j['proposal']! as Json;
    return Extraction(
      id: j['extraction_id']! as String,
      items: (proposal['items']! as List).map((i) => ProposalItem.fromJson(i as Json)).toList(),
      questions: (proposal['questions']! as List).cast<String>(),
    );
  }
}

enum HandoffStatus {
  scheduled,
  opened,
  accepted;

  static HandoffStatus parse(Object? v) =>
      HandoffStatus.values.firstWhere((s) => s.name == v, orElse: () => HandoffStatus.scheduled);
}

class SummaryLine {
  const SummaryLine({required this.text, required this.refIds});

  final String text;
  final List<String> refIds;

  factory SummaryLine.fromJson(Json j) =>
      SummaryLine(text: j['text']! as String, refIds: (j['ref_ids']! as List).cast<String>());
}

class HandoffSummary {
  const HandoffSummary({
    required this.headline,
    required this.attention,
    required this.completedCount,
    required this.pending,
    required this.unowned,
    required this.notes,
    this.giver,
  });

  final String headline;
  final String? giver;
  final List<AttentionItem> attention;
  final int completedCount;
  final List<SummaryLine> pending;
  final List<SummaryLine> unowned;
  final List<SummaryLine> notes;

  static List<SummaryLine> _lines(Object? v) =>
      ((v as List?) ?? const []).map((e) => SummaryLine.fromJson(e as Json)).toList();

  factory HandoffSummary.fromJson(Json j) => HandoffSummary(
        headline: j['headline']! as String,
        giver: j['giver'] as String?,
        attention: ((j['attention'] as List?) ?? const [])
            .map((e) => AttentionItem.fromJson({'id': '', ...(e as Json)}))
            .toList(),
        completedCount: j['completed_count'] as int? ?? 0,
        pending: _lines(j['pending']),
        unowned: _lines(j['unowned']),
        notes: _lines(j['notes']),
      );
}

class Handoff {
  const Handoff({
    required this.id,
    required this.toMember,
    required this.scheduledAt,
    required this.status,
    this.fromMember,
    this.summary,
  });

  final String id;
  final String? fromMember;
  final String toMember;
  final DateTime scheduledAt;
  final HandoffStatus status;
  final HandoffSummary? summary;

  factory Handoff.fromJson(Json j) => Handoff(
        id: j['id']! as String,
        fromMember: j['from_member'] as String?,
        toMember: j['to_member']! as String,
        scheduledAt: _time(j['scheduled_at'])!,
        status: HandoffStatus.parse(j['status']),
        summary: j['summary'] == null ? null : HandoffSummary.fromJson(j['summary']! as Json),
      );
}

class AppNotification {
  const AppNotification({required this.id, required this.type, required this.payload, required this.createdAt, this.readAt});

  final String id;
  final String type;
  final Json payload;
  final DateTime createdAt;
  final DateTime? readAt;

  factory AppNotification.fromJson(Json j) => AppNotification(
        id: j['id']! as String,
        type: j['type']! as String,
        payload: (j['payload'] as Json?) ?? const {},
        createdAt: _time(j['created_at'])!,
        readAt: _time(j['read_at']),
      );
}

class Invite {
  const Invite({required this.id, required this.code, required this.role, required this.isProfessional});

  final String id;
  final String code;
  final MemberRole role;
  final bool isProfessional;

  factory Invite.fromJson(Json j) => Invite(
        id: j['id']! as String,
        code: j['code']! as String,
        role: MemberRole.parse(j['role']),
        isProfessional: j['is_professional'] as bool? ?? false,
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
