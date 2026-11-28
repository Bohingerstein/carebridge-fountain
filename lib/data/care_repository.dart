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

  Future<void> markDose(String recipientId, DoseSlot slot, DoseStatus status) => _client.from('dose_logs').upsert(
        {
          'recipient_id': recipientId,
          'medication_id': slot.medication.id,
          'scheduled_at': slot.scheduledAt.toUtc().toIso8601String(),
          'status': status.wire,
        },
        onConflict: 'medication_id,scheduled_at',
      );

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

final messageProvider = FutureProvider.family<CareMessage?, String>(
  (ref, id) => ref.watch(careRepositoryProvider).message(id),
);

final activityProvider = FutureProvider.family<List<ActivityEntry>, String>(
  (ref, entityId) => ref.watch(careRepositoryProvider).activity(entityId),
);

/// Today's dose slots, derived from medication times and joined with logs (no cron needed).
final todayDosesProvider = Provider.family<AsyncValue<List<DoseSlot>>, String>((ref, recipientId) {
  final meds = ref.watch(medicationsProvider(recipientId));
  final logs = ref.watch(doseLogsProvider(recipientId));
  if (meds is! AsyncData<List<Medication>> || logs is! AsyncData<List<DoseLog>>) {
    if (meds.hasError) return AsyncError(meds.error!, meds.stackTrace!);
    if (logs.hasError) return AsyncError(logs.error!, logs.stackTrace!);
    return const AsyncLoading();
  }
  final now = DateTime.now();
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
