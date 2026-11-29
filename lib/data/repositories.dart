import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

final supabaseProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  Stream<AuthState> get changes => _client.auth.onAuthStateChange;
  Session? get session => _client.auth.currentSession;

  Future<void> signIn({required String email, required String password}) =>
      _client.auth.signInWithPassword(email: email, password: password);

  Future<void> signUp({required String email, required String password, required String fullName}) =>
      _client.auth.signUp(email: email, password: password, data: {'full_name': fullName});

  Future<void> signOut() => _client.auth.signOut();
}

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository(ref.watch(supabaseProvider)));

final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(authRepositoryProvider).changes,
);

class CircleRepository {
  CircleRepository(this._client);

  final SupabaseClient _client;

  /// First circle the user belongs to (MVP: one care recipient per circle).
  Future<Membership?> currentMembership() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _client
        .from('circle_members')
        .select('id, role, simple_mode, is_professional, '
            // circle_members has two FKs to profiles (user_id, created_by): name the one we mean.
            'care_recipients(*), profiles!circle_members_user_id_fkey(id, full_name, color)')
        .eq('user_id', uid)
        .order('created_at', ascending: true)
        .limit(1)
        .maybeSingle();
    return row == null ? null : Membership.fromJson(row);
  }

  Future<List<AttentionItem>> attentionItems(String recipientId) async {
    final rows = await _client
        .from('attention_items')
        .select('id, category, text, source')
        .eq('recipient_id', recipientId)
        .order('sort_order', ascending: true);
    return rows.map(AttentionItem.fromJson).toList();
  }
}

final circleRepositoryProvider =
    Provider<CircleRepository>((ref) => CircleRepository(ref.watch(supabaseProvider)));

/// Membership of one signed-in user. Keyed by user id so a new sign-in never sees the
/// previous session's cached value (e.g. `null` from signing out).
final membershipForUserProvider = FutureProvider.family<Membership?, String>(
  (ref, userId) => ref.watch(circleRepositoryProvider).currentMembership(),
);

/// Membership of whoever is signed in now; re-evaluated whenever the auth state changes.
final membershipProvider = FutureProvider<Membership?>((ref) async {
  ref.watch(authStateProvider);
  final userId = ref.watch(authRepositoryProvider).session?.user.id;
  if (userId == null) return null;
  return ref.watch(membershipForUserProvider(userId).future);
});

final attentionItemsProvider = FutureProvider.family<List<AttentionItem>, String>(
  (ref, recipientId) => ref.watch(circleRepositoryProvider).attentionItems(recipientId),
);
