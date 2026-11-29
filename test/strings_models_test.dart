import 'package:carebridge/core/strings.dart';
import 'package:carebridge/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('S', () {
    test('builds Turkish possessive for the panel subtitle', () {
      expect(S.panelSubtitle('Annem'), 'Annenin bugünkü bakımı burada.');
      expect(S.panelSubtitle('Babam'), 'Babanın bugünkü bakımı burada.');
      expect(S.panelSubtitle('Fatma Hanım'), 'Fatma Hanım bugünkü bakımı burada.');
    });

    test('builds Turkish genitive and dative suffixes for names', () {
      expect(S.genitive('Ayşe'), "Ayşe'nin");
      expect(S.genitive('Mehmet'), "Mehmet'in");
      expect(S.genitive('Can'), "Can'ın");
      expect(S.dative('Zeynep'), "Zeynep'e");
      expect(S.dative('Ayşe'), "Ayşe'ye");
      expect(S.dative('Can'), "Can'a");
      expect(S.ablative('Ayşe'), "Ayşe'den");
      expect(S.ablative('Mehmet'), "Mehmet'ten");
      expect(S.ablative('Can'), "Can'dan");
      expect(S.claimNote(['Ayşe', 'Zeynep']), "Üstlendiğinde Ayşe ve Zeynep'e haber verilir.");
    });

    test('formats day, month and weekday', () {
      expect(S.dayMonthWeekday(DateTime(2026, 11, 26)), '26 Kasım Perşembe');
    });
  });

  group('models', () {
    test('parses a membership row with nested recipient and profile', () {
      final m = Membership.fromJson({
        'id': 'm1',
        'role': 'organizer',
        'simple_mode': false,
        'is_professional': false,
        'care_recipients': {'id': 'r1', 'name': 'Fatma Hanım', 'relation_label': 'Annem'},
        'profiles': {'id': 'u1', 'full_name': 'Ayşe', 'color': '#FFD9C2'},
      });
      expect(m.isOrganizer, isTrue);
      expect(m.recipient.relationLabel, 'Annem');
      expect(m.profile.fullName, 'Ayşe');
    });

    test('maps attention categories from snake_case', () {
      expect(AttentionCategory.parse('no_combine'), AttentionCategory.noCombine);
      expect(AttentionCategory.parse('unknown'), AttentionCategory.other);
    });
  });
}
