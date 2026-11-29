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
  static String thisWeekAt(String name) => "Bu hafta ${_locative(name)}";
  static const todaysPlan = 'Bugünün planı';
  static const open = 'Aç';
  static const close = 'Kapat';
  static const closeDrawer = 'Çekmeceyi kapat';
  static const nextUp = 'Sıradaki';
  static const later = 'SONRA';
  static const claimShort = 'Üstlen';
  static const talkOrWrite = 'Konuş ya da yaz';
  static String willDo(String name) => '$name yapacak';
  static String did(String name) => '$name yaptı';
  static String todaySummary(int done, int total) => 'Bugün $total işten $done tanesi tamam';

  /// "Ayşe" → "Ayşe'de", "Mehmet" → "Mehmet'te"
  static String _locative(String name) {
    final back = RegExp(r'[aıou]').hasMatch(_lastVowel(name));
    final hard = RegExp(r'[çfhkpsştÇFHKPSŞT]$').hasMatch(name);
    return "$name'${hard ? 't' : 'd'}${back ? 'a' : 'e'}";
  }
  static const attentionList = 'Dikkat Listesi';
  static const attentionEmpty = 'Dikkat Listesi boş';
  static const back = 'Geri';
  static String attentionCount(int n) => '$n madde';
  static const today = 'Bugün';
  static const messageHint = 'Mesaj yaz ya da konuş';

  static const pending = 'Bekleyenler';
  static const nothingToday = 'Bugün için kayıt yok.';
  static const nothingPending = 'Bekleyen iş yok.';
  static const noAssignee = 'Sorumlu yok';
  static String byAt(String name, String time) => '$name · $time';

  // Status pills
  static const statusGiven = 'Verildi';
  static const statusNotGiven = 'Verilmedi';
  static const statusSkipped = 'Atlandı';
  static const statusPending = 'Bekliyor';
  static const statusDone = 'Tamamlandı';

  // Record types
  static const typeAppointment = 'Randevu';
  static const typeTask = 'Görev';
  static const typeSupply = 'Temin';
  static const typeObservation = 'Gözlem';
  static const typeReport = 'Rapor tarihi';
  static const typeAssignee = 'Sorumlu';
  static const waiting = 'bekliyor';
  static const todayLower = 'bugün';

  // Add info (mockup 2)
  static const addInfoTitle = 'Bilgi ekle';
  static const send = 'Gönder';
  static const aiSuggestion = 'AI önerisi';
  static String prepared(int n) => '$n kayıt hazırladım';
  static const confirm = 'Onayla';
  static const confirmed = 'Onaylandı';
  static const confirmAll = 'Tümünü onayla';
  static const lockNote = 'Onaylamadığın hiçbir şey kaydedilmez';
  static const tapToEdit = 'Düzenlemek için satıra dokun';
  static String attentionMeta(String category, bool doctor) =>
      '$attentionList · $category${doctor ? ' · doktor' : ''}';
  static String attentionUpdate(String old) => "Dikkat Listesi · değişecek: $old";
  static const attentionRemove = "Dikkat Listesi'nden çıkacak";
  static const confirmEverything = 'Hepsini onayla';
  static String confirmSelected(int n) => 'Seçilen $n kaydı onayla';
  static String approveRow(String title) => 'Onayla: $title';
  static String approvedRow(String title) => 'Onaylandı, geri al: $title';
  static String saved(int n) => '$n kayıt kaydedildi.';
  static const thinking = 'Mesajını okuyorum…';
  static const slow = 'Biraz uzun sürüyor…';
  static const aiFailed = 'Anlayamadım, tekrar yazar mısın?';
  static const nothingFound = 'Bu mesajdan kayıt çıkmadı.';
  static const writtenMessage = 'yazılı mesaj';
  static const voiceNote = 'sesli not';
  static String messageMeta(String name, bool voice, String time) =>
      '$name · ${voice ? voiceNote : writtenMessage} · $time';
  static const editRecord = 'Kaydı düzenle';
  static const title = 'Başlık';
  static const date = 'Tarih';
  static const time = 'Saat';
  static const noDate = 'Tarih yok';
  static const save = 'Kaydet';
  static const remove = 'Kaldır';
  static const cancel = 'Vazgeç';

  // Task detail (mockup 3)
  static const taskTitle = 'Görev';
  static const addedBy = 'Ekleyen';
  static const when = 'Ne zaman';
  static const how = 'Nasıl';
  static String aiConfirmedBy(String name) => 'AI önerisi, $name onayladı';
  static const manual = 'Elle eklendi';
  static const sourceMessage = 'Kaynak mesaj';
  static String sourceMeta(String name, bool voice, String time) =>
      "${genitive(name)} ${voice ? 'sesli notu' : 'mesajı'} · $time";
  static const updates = 'Gelişmeler';
  static String eventAdded(String name) => '$name görevi ekledi';
  static String eventClaimed(String name) => '$name üstlendi';
  static String eventDone(String name) => '$name tamamladı';
  static const pendingNoOwner = 'Bekliyor · henüz sorumlu yok';
  static const noOwner = 'Sahibi yok';
  static String ownerClaimed(String name) => '$name üstlendi';
  static String addedByName(String name) => '$name ekledi';
  static const aiApproved = 'AI · onaylı';
  static const source = 'Kaynak';
  static String viewingAs(String name) => '$name olarak görüntüleniyor';
  static String pendingOwner(String name) => 'Bekliyor · $name üstlendi';
  static const claim = 'Ben üstleniyorum';
  static String claimNote(List<String> names) => names.isEmpty
      ? 'Üstlendiğinde aileye haber verilir.'
      : 'Üstlendiğinde ${_joinAnd(names.sublist(0, names.length - 1).followedBy([dative(names.last)]).toList())} haber verilir.';
  static const complete = 'Tamamladım';
  static const todayWord = 'Bugün';
  static const yesterdayWord = 'Dün';
  static const tomorrowWord = 'Yarın';

  /// "Bugün, 14:05" / "Yarın, 10:00" / "30 Kasım Pazartesi, 10:00"
  static String relativeDayTime(DateTime d, DateTime now) {
    final day = DateTime(d.year, d.month, d.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = day.difference(today).inDays;
    final label = switch (diff) { 0 => todayWord, -1 => yesterdayWord, 1 => tomorrowWord, _ => dayMonthWeekday(d) };
    return '$label, ${hhmm(d)}';
  }

  static String hhmm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static String _joinAnd(List<String> parts) =>
      parts.length <= 1 ? parts.join() : '${parts.sublist(0, parts.length - 1).join(', ')} ve ${parts.last}';

  static bool _endsWithVowel(String s) => RegExp(r'[aeıioöuüAEIİOÖUÜ]$').hasMatch(s);
  static String _lastVowel(String s) =>
      RegExp(r'[aeıioöuü]').allMatches(s.toLowerCase()).lastOrNull?.group(0) ?? 'e';

  /// "Ayşe" → "Ayşe'nin", "Mehmet" → "Mehmet'in", "Can" → "Can'ın"
  static String genitive(String name) {
    final v = switch (_lastVowel(name)) { 'a' || 'ı' => 'ı', 'e' || 'i' => 'i', 'o' || 'u' => 'u', _ => 'ü' };
    return "$name'${_endsWithVowel(name) ? 'n' : ''}${v}n";
  }

  /// "Zeynep" → "Zeynep'e", "Ayşe" → "Ayşe'ye", "Can" → "Can'a"
  static String dative(String name) {
    final back = RegExp(r'[aıou]').hasMatch(_lastVowel(name));
    return "$name'${_endsWithVowel(name) ? 'y' : ''}${back ? 'a' : 'e'}";
  }

  // Sign up / invite
  static const fullName = 'Adın';
  static const signUp = 'Kayıt ol';
  static const signUpTitle = 'Hesap oluştur';
  static const haveNoAccount = 'Hesabın yok mu? Kayıt ol';
  static const haveAccount = 'Hesabın var mı? Giriş yap';
  static const signUpFailed = 'Kayıt olunamadı. Bilgileri kontrol eder misin?';
  static const passwordTooShort = 'Şifre en az 8 karakter olmalı.';
  static const inviteCode = 'Davet kodu';
  static const join = 'Çembere katıl';
  static const inviteInvalid = 'Kod geçersiz ya da daha önce kullanılmış.';

  // Medications (mockup 6)
  static const addMedication = 'İlaç ekle';
  static String medsSubtitle(String relation, DateTime d) => '$relation · ${dayMonthWeekday(d)}';
  static const todaysProgram = 'Bugünkü program';
  static String doseCount(int n) => '$n doz';
  static String enteredBy(String name) => '$name girdi';
  static const medName = 'İlaç adı ve gücü (ör. Amlodipin 5 mg)';
  static const medPurpose = 'Ne ilacı? (ör. Tansiyon ilacı)';
  static const medDose = 'Doz (ör. 1 tablet)';
  static const medInstructions = 'Kullanımı (ör. Günde 1 kez, sabahları, tok karnına)';
  static const viewProgram = 'Günlük program';
  static const viewMedications = 'İlaçlar';
  static const usage = 'Kullanımı';
  static const criticalMed = 'Kritik ilaç';
  static String medCount(int n) => '$n ilaç';
  static const noMedications = 'Henüz ilaç eklenmedi.';
  static const removeMedication = 'İlacı kaldır';
  static String removeMedicationConfirm(String name) =>
      '$name listeden ve günlük programdan kaldırılacak. Geçmiş doz kayıtları saklanır.';
  static const medicationRemoved = 'İlaç kaldırıldı.';
  static const medTimes = 'Saatler (ör. 08:00, 20:00)';
  static const medCritical = 'Kritik ilaç (işaretlenmezse aileye bildirim gider)';
  static const invalidTimes = 'Saatleri SS:DD biçiminde, virgülle ayırarak yaz.';
  static const markDose = 'Dozu işaretle';
  static const givenLower = 'verildi';
  static const queued = 'Sırada';
  static const dosesEnteredBy = 'Dozları aile ya da doktor girer';
  static const medsEnteredBy = 'İlaç ve dozları aile ya da doktor girer';
  static String unmarkedFor(int minutes) => '$minutes dk işaretlenmedi · aileye bildirildi';
  static String warnings(int n) => '$n uyarı';
  static const changeMark = 'İşareti değiştir';
  static String givenCount(int done, int total) => '$total dozdan $done tanesi verildi';

  // Circle (mockup 7)
  static const circleTitle = 'Bakım çemberi';
  static const emergency = 'Acil';
  static String ageLine(String relation, int age, String? blood) =>
      [relation, '$age yaş', ?blood].join(' · ');
  static String familyDoctor(String name) => 'Aile hekimi: $name';
  static const avoid = 'Kaçınılacak';
  static const allergy = 'Alerji';
  static const noCombine = 'Birlikte verilmez';
  static const otherNote = 'Diğer';
  static const doctorNote = '(doktor notu)';
  static const careSchedule = 'Bakım takvimi';
  static String weekdaysWeekend(String weekdays, String weekend) => 'Hafta içi $weekdays · Hafta sonu $weekend';
  static const weekdayShort = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  static const familyCircle = 'Aile çemberi';
  static String people(int n) => '$n kişi';
  static const roleOrganizer = 'Organizatör';
  static const roleCaregiver = 'Bakım veren';
  static const roleProfessional = 'Profesyonel bakıcı';
  static const roleViewer = 'Görüntüleyici';
  static const createInvite = 'Davet kodu oluştur';
  static const inviteMember = 'Aile üyesi davet et';
  static String ageShort(int age) => '$age yaş';
  static const emergencyInfo = 'Acil durum: ara';
  static const activeInvites = 'Aktif davet kodları';
  static const revoke = 'İptal et';
  static const inviteRole = 'Hangi rolle davet edilsin?';
  static String inviteCreated(String code) => 'Davet kodu: $code';

  // Handoff (mockup 5)
  static String handoffFrom(String name) => '${ablative(name)} devir özeti';
  static const handoffReady = 'Devir özeti hazır';
  static const handoffPreparing = 'Devir özeti hazırlanıyor…';
  static const completedTitle = 'Tamamlananlar';
  static String completedThisPeriod(int n) => 'Bu dönem $n iş tamamlandı';
  static String pendingCount(int n) => 'Bekleyenler · $n';
  static const importantNotes = 'Önemli notlar';
  static String handoffFromAt(String name, String when) => '${ablative(name)} · $when';
  static String handoffBetween(String from, String to) => '${ablative(from)} ${dative(to)} devir';
  static String countDone(int n) => '$n tamam';
  static String countWaiting(int n) => '$n bekliyor';
  static String countNotes(int n) => '$n not';
  static String countUnowned(int n) => '$n sahipsiz';
  static const unowned = 'Sahipsiz';
  static String sourceOf(String name) => 'Kaynak: $name';
  static const pdf = 'PDF';
  static const acceptHandoff = 'Devri kabul et';
  static const handoffAccepted = 'Devir kabul edildi';
  static const shareAsPdf = 'PDF olarak paylaş';
  static const startHandoff = 'Devri şimdi başlat';
  static const handoffTo = 'Bakımı kime devrediyorsun?';
  static const nothingToReport = 'Bu bölümde madde yok.';
  static const pdfFooter = "CareBridge AI devir özeti. Doz, teşhis ya da tedavi önerisi içermez; acil durumda 112'yi arayın.";

  /// "Ayşe" → "Ayşe'den", "Mehmet" → "Mehmet'ten", "Can" → "Can'dan"
  static String ablative(String name) {
    final back = RegExp(r'[aıou]').hasMatch(_lastVowel(name));
    final hard = RegExp(r'[çfhkpsştÇFHKPSŞT]$').hasMatch(name);
    return "$name'${hard ? 't' : 'd'}${back ? 'a' : 'e'}n";
  }

  // Notifications
  static const notifications = 'Bildirimler';
  static const noNotifications = 'Yeni bildirim yok.';
  static String notifClaimed(String name, String title) => '$name "$title" görevini üstlendi.';
  static String notifDeadline(String title, int days) =>
      days <= 1 ? '"$title" yarın.' : '"$title" için $days gün kaldı.';
  static const notifHandoff = 'Devir özeti hazır. Bakımı devralmak için aç.';
  static String notifMissedDose(String time, String med) => '$time $med 30 dakikadır işaretlenmedi.';
  static const familyNotified = 'Aileye bildirim gitti';
  static String missedDoseBanner(String time, String name, String? purpose) =>
      '$time ${purpose == null ? name : '${_lowerFirst(purpose)} ($name)'} 30 dakikadır işaretlenmedi';
  static String _lowerFirst(String s) => s.isEmpty
      ? s
      : switch (s[0]) {
            'I' => 'ı',
            'İ' => 'i',
            final c => c.toLowerCase(),
          } +
          s.substring(1);

  // Calendar (FR-17)
  static const upcoming = 'Yaklaşanlar';
  static const nothingUpcoming = 'Önümüzdeki 30 günde kayıt yok.';

  // Simple mode
  static String goodMorning(String name) => 'Günaydın $name';
  static String greetingFor(DateTime now, String name) => now.hour >= 5 && now.hour < 12
      ? 'Günaydın $name'
      : now.hour >= 12 && now.hour < 18
          ? 'İyi günler $name'
          : 'İyi akşamlar $name';
  static String todayCount(int total, int done) => 'Bugün $total iş var · $done tanesi yapıldı';
  static const done = 'Yapıldı';
  static String doneAt(String time) => 'Yapıldı · $time';
  static const now = 'Şimdi';
  static const next = 'Sıradaki';
  static const note = 'Not';
  static const voiceNoteButton = 'Sesli not';
  static const noteHint = 'Ne gözlemledin? (ör. yarısını yedi)';

  // Voice input (FR-19)
  static const listening = 'Dinliyorum… Bitirince durdur.';
  static const speak = 'Konuş';
  static const stopListening = 'Dinlemeyi durdur';
  static const voiceUnavailable = 'Konuşma tanıma şu an kullanılamıyor. Yazarak devam edebilirsin.';
  static const noteSaved = 'Not kaydedildi.';
  static const allDone = 'Bugünün işleri tamam. Teşekkürler!';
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
