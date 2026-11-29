import 'package:carebridge/core/strings.dart';
import 'package:carebridge/data/care_repository.dart';
import 'package:carebridge/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final at = DateTime(2026, 11, 29, 19);
  Medication med({bool critical = true, DateTime? createdAt}) => Medication(
        id: 'm1',
        name: 'Amlodipin 5 mg',
        times: const ['19:00'],
        isCritical: critical,
        createdAt: createdAt ?? DateTime(2026, 11, 28),
      );
  DoseSlot slot(Medication m, {DoseStatus? status}) => DoseSlot(
        medication: m,
        scheduledAt: at,
        log: status == null
            ? null
            : DoseLog(id: 'l1', medicationId: m.id, scheduledAt: at, status: status),
      );

  group('missedCriticalDoses (FR-20)', () {
    test('flags an unmarked critical dose 30 minutes after its time', () {
      expect(missedCriticalDoses([slot(med())], at.add(const Duration(minutes: 29))), isEmpty);
      expect(missedCriticalDoses([slot(med())], at.add(const Duration(minutes: 30))), hasLength(1));
    });

    test('ignores marked, non-critical and newly added medications', () {
      final later = at.add(const Duration(hours: 1));
      expect(missedCriticalDoses([slot(med(), status: DoseStatus.notGiven)], later), isEmpty);
      expect(missedCriticalDoses([slot(med(critical: false))], later), isEmpty);
      expect(missedCriticalDoses([slot(med(createdAt: at.add(const Duration(minutes: 5))))], later), isEmpty);
    });
  });

  test('banner text is calm and leads with the lower-cased purpose', () {
    expect(S.missedDoseBanner('08:00', 'Amlodipin 5 mg', 'Tansiyon ilacı'),
        '08:00 tansiyon ilacı (Amlodipin 5 mg) 30 dakikadır işaretlenmedi');
    expect(S.missedDoseBanner('08:00', 'Amlodipin 5 mg', 'İnsülin'),
        '08:00 insülin (Amlodipin 5 mg) 30 dakikadır işaretlenmedi');
    expect(S.missedDoseBanner('08:00', 'Amlodipin 5 mg', null), '08:00 Amlodipin 5 mg 30 dakikadır işaretlenmedi');
  });
}
