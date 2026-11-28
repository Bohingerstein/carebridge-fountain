/// Every user-facing Turkish string lives here (CLAUDE.md).
abstract final class S {
  static const appName = 'CareBridge AI';
  static const slogan = 'Bakım paylaşılır. Bilgi kaybolmaz.';

  // Auth
  static const loginTitle = 'Giriş yap';
  static const loginSubtitle = 'Bakım çemberine devam etmek için giriş yap.';
  static const email = 'E-posta';
  static const password = 'Şifre';
  static const loginButton = 'Giriş yap';
  static const logout = 'Çıkış yap';
  static const loginFailed = 'E-posta ya da şifre hatalı.';
  static const fieldRequired = 'Bu alan boş bırakılamaz.';

  // Generic
  static const loading = 'Yükleniyor…';
  static const genericError = 'Bir şeyler ters gitti. Tekrar dener misin?';
  static const retry = 'Tekrar dene';
  static const comingSoon = 'Bu ekran hazırlanıyor.';
  static const offline = 'İnternet bağlantısı yok. Değişiklikler kaydedilemez.';

  // Navigation
  static const tabPanel = 'Panel';
  static const tabCalendar = 'Takvim';
  static const tabMedications = 'İlaçlar';
  static const tabCircle = 'Aile';

  // No circle yet
  static const noCircleTitle = 'Henüz bir bakım çemberin yok';
  static const noCircleBody = 'Ailenden aldığın 6 haneli davet koduyla katılabilirsin.';

  // Panel
  static String greeting(String name) => 'Merhaba $name';
  static String panelSubtitle(String relation) => '${_possessive(relation)} bugünkü bakımı burada.';
  static String thisWeek(String name) => 'Bu hafta: $name';
  static const attentionList = 'Dikkat Listesi';
  static String attentionCount(int n) => '$n madde';
  static const today = 'Bugün';
  static const messageHint = 'Mesaj yaz ya da konuş';

  // Simple mode
  static String goodMorning(String name) => 'Günaydın $name';
  static const attentionShort = 'Dikkat';

  static const _months = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];
  static const _weekdays = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

  /// "26 Kasım Perşembe"
  static String dayMonthWeekday(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${_weekdays[d.weekday - 1]}';

  /// "Annem" → "Annenin", "Babam" → "Babanın". Multi-word labels ("Fatma Hanım") stay as is.
  static String _possessive(String relation) {
    if (relation.endsWith('m') && !relation.contains(' ')) {
      final stem = relation.substring(0, relation.length - 1);
      final back = RegExp(r'[aıou][^aeıioöuü]*$').hasMatch(stem);
      return '$stem${back ? 'nın' : 'nin'}';
    }
    return relation;
  }
}
