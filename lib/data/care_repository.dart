import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';
import 'repositories.dart';

class CareRepository {
  CareRepository(this._client);

  final SupabaseClient _client;

  String? get _uid => _client.auth.currentUser?.id;

  Future<List<Member>> members(String recipientId) async {
    final rows = await _client
        .from('circle_members')
        .select('id, user_id, role, is_professional, profiles!circle_members_user_id_fkey(full_name, color)')
        .eq('recipient_id', recipientId)
        .order('created_at', ascending: true);
    return rows.map(Member.fromJson).toList();
  }

  Future<List<Handover>> schedule(String recipientId) async {
    final rows = await _client
        .from('care_schedule')
        .select('weekday, handover_time, member_id')
        .eq('recipient_id', recipientId);
    return rows.map(Handover.fromJson).toList();
  }

  Stream<List<CareTask>> tasks(String recipientId) => _client
      .from('tasks')
      .stream(primaryKey: ['id'])
      .eq('recipient_id', recipientId)
      .map((rows) => rows.map(CareTask.fromJson).toList());

  Future<List<Medication>> medications(String recipientId) async {
    final rows = await _client
        .from('medications')
        .select()
        .eq('recipient_id', recipientId)
        .eq('active', true)
        .order('name', ascending: true);
    return rows.map(Medication.fromJson).toList();
  }

  Stream<List<DoseLog>> doseLogs(String recipientId) => _client
      .from('dose_logs')
      .stream(primaryKey: ['id'])
      .eq('recipient_id', recipientId)
      .map((rows) => rows.map(DoseLog.fromJson).toList());

  /// Insert-or-update of the status only (a plain upsert would also try to update
  /// columns authenticated may not change).
  Future<void> markDose(String recipientId, DoseSlot slot, DoseStatus status) => _client.rpc('mark_dose', params: {
        'p_medication_id': slot.medication.id,
        'p_scheduled_at': slot.scheduledAt.toUtc().toIso8601String(),
        'p_status': status.wire,
      });

  /// Saves the message, then asks the Edge Function for a proposal.
  Future<(CareMessage, Extraction)> sendMessage(String recipientId, String body, {bool voice = false}) async {
    final row = await _client
        .from('messages')
        .insert({
          'recipient_id': recipientId,
          'author_id': _uid,
          'body': body,
          'input_type': voice ? 'voice' : 'text',
        })
        .select()
        .single();
    final message = CareMessage.fromJson(row);
    final res = await _client.functions.invoke('extract-care-info', body: {'message_id': message.id});
    return (message, Extraction.fromResponse(res.data as Json));
  }

  Future<void> confirmExtraction(String extractionId, List<ProposalItem> items) => _client.rpc(
        'confirm_extraction',
        params: {'p_extraction_id': extractionId, 'p_items': items.map((i) => i.toJson()).toList()},
      );

  Future<void> discardExtraction(String extractionId) =>
      _client.from('ai_extractions').update({'status': 'discarded'}).eq('id', extractionId);

  Future<void> claimTask(String taskId, String memberId) =>
      _client.from('tasks').update({'assignee_id': memberId}).eq('id', taskId);

  Future<void> completeTask(String taskId) =>
      _client.from('tasks').update({'status': 'done'}).eq('id', taskId);

  Future<void> addMedication(String recipientId, {
    required String name,
    String? purpose,
    String? doseText,
    String? instructions,
    required List<String> times,
    required bool isCritical,
  }) =>
      _client.from('medications').insert({
        'recipient_id': recipientId,
        'name': name,
        'purpose': purpose,
        'dose_text': doseText,
        'instructions': instructions,
        'times': times,
        'is_critical': isCritical,
      });

  /// Soft delete: history in dose_logs stays; RLS lets only organizers update.
  Future<void> removeMedication(String medicationId) =>
      _client.from('medications').update({'active': false}).eq('id', medicationId);

  Future<String> createInvite(String recipientId, MemberRole role, {bool professional = false}) async {
    final code = await _client.rpc('create_invite', params: {
      'p_recipient_id': recipientId,
      'p_role': role.name,
      'p_is_professional': professional,
      'p_simple_mode': professional,
    });
    return code as String;
  }

  Future<List<Invite>> activeInvites(String recipientId) async {
    final rows = await _client
        .from('invites')
        .select('id, code, role, is_professional')
        .eq('recipient_id', recipientId)
        .isFilter('used_at', null)
        .isFilter('revoked_at', null)
        .order('created_at', ascending: true);
    return rows.map(Invite.fromJson).toList();
  }

  Future<void> revokeInvite(String inviteId) => _client.rpc('revoke_invite', params: {'p_invite_id': inviteId});

  Future<void> redeemInvite(String code) => _client.rpc('redeem_invite', params: {'p_code': code});

  Stream<List<Handoff>> handoffs(String recipientId) => _client
      .from('handoffs')
      .stream(primaryKey: ['id'])
      .eq('recipient_id', recipientId)
      .order('scheduled_at', ascending: false)
      .map((rows) => rows.map(Handoff.fromJson).toList());

  /// Generates (once) and returns the AI summary; the stream picks up the stored row.
  Future<void> generateHandoff(String handoffId) =>
      _client.functions.invoke('generate-handoff', body: {'handoff_id': handoffId});

  Future<void> acceptHandoff(String handoffId) =>
      _client.from('handoffs').update({'status': 'accepted'}).eq('id', handoffId);

  Future<String> startHandoff(String recipientId, String toMember) async =>
      await _client.rpc('start_handoff', params: {'p_recipient_id': recipientId, 'p_to_member': toMember}) as String;

  Stream<List<AppNotification>> notifications() => _client
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', _uid ?? '')
      .order('created_at', ascending: false)
      .map((rows) => rows.map(AppNotification.fromJson).toList());

  Future<void> markNotificationsRead() => _client
      .from('notifications')
      .update({'read_at': DateTime.now().toUtc().toIso8601String()})
      .eq('user_id', _uid ?? '')
      .isFilter('read_at', null);

  /// Caregiver note in simple mode: stored as an observation (no AI involved).
  Future<void> addObservation(String recipientId, String text) => _client.from('observations').insert({
        'recipient_id': recipientId,
        'text': text,
        'created_by': _uid,
      });

  Future<CareMessage?> message(String id) async {
    final row = await _client.from('messages').select().eq('id', id).maybeSingle();
    return row == null ? null : CareMessage.fromJson(row);
  }

  Future<List<ActivityEntry>> activity(String entityId) async {
    final rows = await _client
        .from('activity_log')
        .select('action, at, actor_id, diff')
        .eq('entity_id', entityId)
        .order('at', ascending: true);
    return rows.map(ActivityEntry.fromJson).toList();
  }
}

final careRepositoryProvider = Provider<CareRepository>((ref) => CareRepository(ref.watch(supabaseProvider)));

final membersProvider = FutureProvider.family<List<Member>, String>(
  (ref, recipientId) => ref.watch(careRepositoryProvider).members(recipientId),
);

final scheduleProvider = FutureProvider.family<List<Handover>, String>(
  (ref, recipientId) => ref.watch(careRepositoryProvider).schedule(recipientId),
);

final tasksProvider = StreamProvider.family<List<CareTask>, String>(
  (ref, recipientId) => ref.watch(careRepositoryProvider).tasks(recipientId),
);

final medicationsProvider = FutureProvider.family<List<Medication>, String>(
  (ref, recipientId) => ref.watch(careRepositoryProvider).medications(recipientId),
);

final doseLogsProvider = StreamProvider.family<List<DoseLog>, String>(
  (ref, recipientId) => ref.watch(careRepositoryProvider).doseLogs(recipientId),
);

final handoffsProvider = StreamProvider.family<List<Handoff>, String>(
  (ref, recipientId) => ref.watch(careRepositoryProvider).handoffs(recipientId),
);

final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(careRepositoryProvider).notifications();
});

final invitesProvider = FutureProvider.family<List<Invite>, String>(
  (ref, recipientId) => ref.watch(careRepositoryProvider).activeInvites(recipientId),
);

final messageProvider =FutureProvider.family<CareMessage?, String>(
  (ref, id) => ref.watch(careRepositoryProvider).message(id),
);

final activityProvider = FutureProvider.family<List<ActivityEntry>, String>(
  (ref, entityId) => ref.watch(careRepositoryProvider).activity(entityId),
);

/// Ticks every minute so time-based states (missed doses) appear without a refresh.
final minuteClockProvider = StreamProvider<DateTime>(
  (ref) => Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now()),
);

/// Today's date (midnight, local). Changes only when the day rolls over, so screens
/// that watch it move to the new day without a restart; same-day ticks are filtered by ==.
final todayProvider = Provider<DateTime>((ref) {
  final now = ref.watch(minuteClockProvider).value ?? DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// Critical doses still unmarked 30 minutes after their time (FR-20). The server
/// cron `missed_dose_check` applies the same rule and notifies the family.
const missedDoseGrace = Duration(minutes: 30);

List<DoseSlot> missedCriticalDoses(List<DoseSlot> slots, DateTime now) => [
      for (final s in slots)
        if (s.medication.isCritical &&
            s.status == null &&
            !now.isBefore(s.scheduledAt.add(missedDoseGrace)) &&
            !s.scheduledAt.isBefore(s.medication.createdAt ?? s.scheduledAt))
          s,
    ];

/// Today's dose slots, derived from medication times and joined with logs (no cron needed).
final todayDosesProvider = Provider.family<AsyncValue<List<DoseSlot>>, String>((ref, recipientId) {
  final meds = ref.watch(medicationsProvider(recipientId));
  final logs = ref.watch(doseLogsProvider(recipientId));
  if (meds is! AsyncData<List<Medication>> || logs is! AsyncData<List<DoseLog>>) {
    if (meds.hasError) return AsyncError(meds.error!, meds.stackTrace!);
    if (logs.hasError) return AsyncError(logs.error!, logs.stackTrace!);
    return const AsyncLoading();
  }
  final now = ref.watch(todayProvider);
  final slots = <DoseSlot>[];
  for (final med in meds.value) {
    for (final t in med.times) {
      final at = DateTime(now.year, now.month, now.day, int.parse(t.substring(0, 2)), int.parse(t.substring(3, 5)));
      final log = logs.value.where((l) => l.medicationId == med.id && l.scheduledAt.isAtSameMomentAs(at)).firstOrNull;
      slots.add(DoseSlot(medication: med, scheduledAt: at, log: log));
    }
  }
  slots.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  return AsyncData(slots);
});

/// The member responsible right now, from the weekly handover schedule.
Member? responsibleNow(List<Handover> schedule, List<Member> members, DateTime now) {
  if (schedule.isEmpty) return null;
  final nowMinute = (now.weekday - 1) * 24 * 60 + now.hour * 60 + now.minute;
  final sorted = [...schedule]..sort((a, b) => a.weekMinute.compareTo(b.weekMinute));
  final current = sorted.lastWhere((h) => h.weekMinute <= nowMinute, orElse: () => sorted.last);
  return members.where((m) => m.id == current.memberId).firstOrNull;
}
