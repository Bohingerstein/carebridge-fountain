# MEMORY.md — CareBridge AI

> Yol günlüğü. Ne yaptık, niye böyle karar verdik, sıradaki ne? Hepsi tarih sırasıyla burada.
> Yeni bir oturum açan ilk iş olarak bu dosyayı okur ve **Sıradaki adım** bölümünden devam eder.
>
> **Kurallar:** Girdiler silinmez, yalnızca eklenir. Bir karar değişirse eski satır kalır, yenisi "↻ #N'yi değiştirir" diye yazılır. Her adım bitince dört bölüm de güncellenir.

## İlerleme

Akış `aı-based-development-plan.png` diyagramını izler. Girdi: `CareBridge AI — Ortak Plan ve Pitch Yapısı.md`. İkisi de ekibin yerel dosyası, repoda yok (Karar #66).

| # | Durak | Durum | Çıktı |
| --- | --- | --- | --- |
| 1 | Intent | ✅ Tamam | [`docs/intent/mvp.md`](docs/intent/mvp.md) |
| 2 | Design | ✅ Tamam | [`DESIGN.md`](DESIGN.md), [`docs/design/mockups/`](docs/design/mockups/) |
| 3 | Memory | ✅ Tamam | `MEMORY.md` (bu dosya) |
| 4 | CLAUDE | ✅ Tamam | [`CLAUDE.md`](CLAUDE.md) |
| 5 | TRD | ✅ Tamam | [`TRD.md`](TRD.md) |
| 6 | Roadmap | ✅ Tamam | [`ROADMAP.md`](ROADMAP.md) |
| 7 | `.claude/rules` | ✅ Tamam | [`.claude/rules/`](.claude/rules/) |
| 8 | Geliştirme & demo | 🟡 Sürüyor | ROADMAP blok 1–11 · Teslim: **29 Kasım 2026, 14:00** · Sunum: 15:00–16:00 |

## Yol günlüğü

### 2026-11-28
- **Plan & pitch:** Ekip, CareBridge AI metnini ve önceki planlamayı tek dokümanda birleştirdi. Ürün, MVP kapsamı, demo senaryosu (75 sn, 3 sahne), gelir modeli ve 8 slaytlık pitch akışı netleşti.
- **Intent:** `docs/intent/mvp.md` yazıldı (6 başlık, tek sayfa). Teknik çerçeve, başarı kriterleri, kapsam dışı ve riskler belirlendi.
- **Design:** 7 ekranlık mockup seti incelendi. Renkler piksellerden okundu, ölçüler mockuplardan çıkarıldı, kontrast oranları hesaplandı. `DESIGN.md` Google Labs şablonuyla (5 bölüm + token/bileşen ekleri) yazıldı. Mockuplar `docs/design/mockups/` altına ASCII adlarla kopyalandı.
- **Memory:** Bu dosya kuruldu.
- **CLAUDE.md:** Repo kökünde 4 bölümlük (Proje, Stack, Kurallar, Yapma) kodlama sözleşmesi yazıldı.
- **TRD:** `docs/trd.md` yazıldı: mimari, öncelikli fonksiyonel gereksinimler (FR-01–FR-20), veri modeli, RLS matrisi, AI sözleşmeleri, pg_cron işleri, NFR'ler, test planı. CLAUDE.md'deki model ID'si tarihsiz `claude-haiku-4-5` olarak düzeltildi.
- **Akış düzeltmesi:** `aı-based-development-plan.png` diyagramı bulundu. Durak listesi diyagrama göre yeniden yazıldı; `docs/trd.md` → `TRD.md` olarak repo köküne taşındı.
- **Kapsam güncellemesi:** "PDF olarak paylaş" intent'e ve TRD'ye eklendi (FR-21, P1). Davet kodu süresiz ve organizatör tarafından iptal edilebilir oldu. Kaçırılan doz bildiriminin yalnızca kritik ilaçlar için olduğu netleşti.
- **Roadmap:** `ROADMAP.md` yazıldı. Tek geliştirici için 23:50–08:00 arasında 12 blok, her blokta kapı, saatli kesim noktaları. Ortam kontrolü: Flutter 3.47.1, Dart 3.13.1, git ve Node var; Supabase CLI `npx` ile çalışıyor; Docker, Deno ve `gh` yok.

### 2026-11-29
- **Blok 0 (Kurulum + `.claude/rules`):**
  - Git deposu `main` dalıyla kuruldu, remote: `github.com/Bohingerstein/carebridge-fountain`.
  - `flutter create` (Android + iOS, paket adı `carebridge`) çalıştırıldı ve TRD §9'daki paketler eklendi.
  - `npx supabase init` yapıldı. Supabase bulut projesi `cudicbstfnjiiaorvclw` oluşturuldu.
  - `.env` (yerel, git dışında) ve `.env.example` hazırlandı.
  - 5 kural dosyası yazıldı: `.claude/rules/` altında `flutter`, `supabase-db`, `edge-functions`, `docs`, `git`.
  - `flutter analyze` temiz. Cihaz bağlı değil; kapı USB ile bağlanacak Android telefonu bekliyor.
  - İlk commit `e52d4da` GitHub'a gönderildi.
  - Supabase CLI projeye bağlandı. Proje: `eu-west-1`, Postgres 17, `ACTIVE_HEALTHY`.
  - **Sorun ve çözüm:** Kullanıcı ortamında eski ve geçersiz bir `SUPABASE_ACCESS_TOKEN` değişkeni vardı ve `supabase login`'i eziyordu. Ayrıca PowerShell 5.1 tarayıcıyla girişi gösteremedi. Çözüm: değişken oturum için kaldırıldı, `login --token` kullanıldı. Claude Code komutları `env -u SUPABASE_ACCESS_TOKEN` ile çalışır.
  - Kapı geçti (00:40). Boş uygulama telefonda (M2007J3SG, Android 12) açıldı. İlk Gradle derlemesi 122 sn sürdü.
- **Blok 1 (Veritabanı), 00:55'te bitti:**
  - 4 migration gönderildi: şema, güvenlik, fonksiyonlar, fonksiyon izni düzeltmesi.
  - Seed gönderildi: demo ailesi, 5 hesap, Dikkat Listesi, 4 ilaç, takvim.
  - RLS kontrolleri: anonim kullanıcı okuyamıyor; görüntüleyici mesaj ve Dikkat maddesi yazamıyor (403) ve davet üretemiyor; organizatör davet üretip iptal edebiliyor; çember dışı kullanıcı 6 tabloda 0 satır görüyor (`supabase/tests/rls_outsider.sql`).
  - **Sorun ve çözüm:** Güvenlik denetleyicisi, sonradan eklenen fonksiyonların `anon` ile çağrılabildiğini buldu. `alter default privileges` sahip rolü belirtilmeden yazıldığı için etkisiz kalmıştı. Düzeltme migration'ı `for role postgres` ile yazıldı; anon uyarıları sıfırlandı.
  - Ortam notları: `db push`/`db query` komutları `--remote` ister; yazma yapan `db query` için kullanıcı onayıyla `--yes` gerekir.
- **Blok 2 (Tema + iskelet), 00:55'te bitti:**
  - Tema DESIGN.md token'larından kuruldu (`lib/core/theme/`). Metinler `lib/core/strings.dart`, router `lib/core/router.dart` içinde.
  - Giriş ekranı, rol ve sade moda göre başlangıç rotası, 4 sekmeli alt menü, panel iskeleti ve sade mod iskeleti hazır.
  - Panel gerçek veriyi gösteriyor (Ayşe, Fatma Hanım, Dikkat Listesi). 4 birim testi geçiyor.
  - **Karşılaşılan sorunlar ve çözümleri:**
    - (1) `circle_members` tablosundan `profiles`'a giden iki ilişki var; PostgREST belirsiz ilişki hatası (PGRST201) verdi. Çözüm: `profiles!circle_members_user_id_fkey`.
    - (2) Riverpod 3 başarısız sağlayıcıyı sessizce tekrar deniyor ve ekran sonsuz yükleniyor. Çözüm: `ProviderScope(retry: (_, _) => null)`.
    - (3) `supabase_flutter` `.order()` varsayılanı azalan; her yerde `ascending: true` açıkça yazılmalı.
    - (4) google_fonts 9 `TextTheme`'i `material_ui` paketinden üretiyor; Material `TextTheme` kendi token'larımızdan kuruldu.
    - (5) `flutter install` uygulamayı kaldırıp kurduğu için oturum siliniyor; `adb install -r` kullanılmalı.
    - (6) Xiaomi (MIUI), `adb input` ile dokunma simülasyonunu `INJECT_EVENTS` izni olmadan engelliyor; telefondaki denemeleri kullanıcı yapıyor.
- **Blok 3 (AI çıkarım), 01:35'te bitti:**
  - `extract-care-info` yayında: `--use-api` ile, Docker olmadan dağıtıldı.
  - 20 mesajlık test seti (`tool/eval/messages.json`) ve Dart betiği (`dart run tool/eval/extract_eval.dart`) hazır.
  - Sonuç: 64/64 (%100), p95 3.0 sn. Çalıştırma sırasıyla: %93.8 → %90.6 → %84.4 → %100.
  - Demo mesajı 3 öneri üretiyor (randevu+Mehmet, ilaç temini, gözlem). Mockuptaki "4 kayıt", randevunun sorumlusunun ayrı satırda gösterilmesinden geliyor; bu blok 4'te arayüzde yapılacak.
  - **Dersler:**
    - (1) Git Bash'teki `curl` Türkçe metni UTF-8 göndermiyor. API testleri Node `fetch` ya da Dart ile yapılmalı.
    - (2) Model gün adından tarih hesaplarken bir gün kayıyordu. Çözüm: prompt'a "bu hafta / gelecek hafta" etiketli 14 günlük hazır takvim eklendi.
    - (3) Model eksik bilgide kayıt üretmek yerine yalnızca soru soruyordu. Çözüm: "eksik bilgi kaydı engellemez" kuralı (kural 9).
    - (4) Edge çalışma ortamında `toLocaleLowerCase('tr-TR')` güvenilir değil; alıntı eşleştirmesi yerel ayardan bağımsız hale getirildi.
- **Blok 4 (Çekirdek ekranlar), 02:20'de bitti:**
  - Onay ekranı (mockup 2), panel zaman çizelgesi ve bekleyenler (mockup 1), görev detayı (mockup 3) yapıldı.
  - Görev ve doz verisi Realtime ile güncelleniyor.
  - Demo sahne 1–2 kullanıcı tarafından telefonda denendi. Veritabanında 1 onaylı öneri, 2 AI görevi, 1 gözlem, Mehmet'in üstlendiği "İlaç temini" ve 3 üstlenme bildirimi görüldü.
  - `reset_demo_day()` eklendi: demo gününü bugüne göre yeniden kurar. Yalnızca veritabanı sahibi çalıştırabilir; kullanıcı onayıyla çalıştırıldı.
- **Blok 5 (İlaçlar + çember):**
  - İlaç ekranı, çember/profil ekranı, davet kodu üretme/iptal/kullanma ve kayıt olma yapıldı.
  - **Hata ve çözüm:** PostgREST `upsert`, çakışmada tüm sütunları güncellemeye çalışıyordu; sütun bazlı izin bunu 403 ile reddetti ve uygulama hatayı yuttu. Çözüm: `mark_dose` RPC'si (yalnızca durum) ve hata mesajı.
  - Kullanıcı Supabase'de e-posta onayını kapattı.
- **Blok 6 (Bakım devri), 01:45'te bitti → P0 tamam:**
  - `latest_handover`, `create_due_handoffs` (pg_cron, 5 dk) ve `start_handoff` (organizatör) eklendi. Cron, mockuptaki Cuma 18:30 Ayşe → Zeynep devrini kendiliğinden oluşturdu.
  - `generate-handoff` yayında. Devir ekranı, paneldeki devir kartı ve Aile sekmesinde "Devri şimdi başlat" yapıldı. Sahne 3 kullanıcı tarafından doğrulandı.
  - Blok 6 bitişi de ölçülmeden 01:45 yazılmıştı; doğrusu ~01:36.
- **Blok 7 (P1), 01:45'de bitti:**
  - PDF paylaş: `pdf` + `share_plus`; Plus Jakarta Sans sabit TTF'leri (OFL) `assets/fonts` içine gömüldü. Kaynak, Tokotype deposu. Google Fonts API eski tarayıcı kimliklerine EOT/WOFF döndürdüğü için oradan alınamadı.
  - `deadline_reminder` cron'u kuruldu (günlük 09:00, 7 ve 1 gün kala, organizatöre); henüz tetiklenmedi.
  - Bildirim zili + rozet + liste ve Takvim sekmesi (30 gün, gün gruplu) yapıldı. Takvimde DESIGN Ek E'deki 7 günlük şerit eklenmedi; yalnızca gün gruplu liste var.
- **Blok 8 (P2 · Sade mod), kod tamam, kapı kısmen doğrulandı (01:52):**
  - Mockup 4 ekranı yapıldı: saate göre selamlama, "Bugün N iş var · M tanesi yapıldı", Dikkat kartı, yapılanlar yeşil kartlarda, şu anki/sıradaki iş büyük kartta, 64 dp "Yapıldı" butonu ve "Not". Notlar `observations` tablosuna yazılır, AI kullanılmaz.
  - **Hata ve çözüm:** Not penceresi kapanırken `TextEditingController` erken silindi ve kırmızı hata ekranı çıktı (`_dependents.isEmpty`). Not yine de kaydedilmişti ("yarısını yedi"). Çözüm: pencere kendi controller'ını yöneten `_NoteSheet` bileşenine taşındı; Enter tuşu notu kaydediyor.
  - Düzeltmeden sonra kullanıcı "tamam" dedi ve oturumu kapattı. Not ekleme ile "Yapıldı" butonunun düzeltme sonrasında telefonda denendiği **açıkça teyit edilmedi**.
- **Oturum sonu (01:52):** Kullanıcı sabah yeni oturumda devam etmek istedi. Blok 8'in commit'i yapıldı, push yapılmadı (son push: blok 6, `d412735`).
  - **Düzeltme:** Blok 3–5 bitiş saatleri tahmin edilerek yazılmıştı ve yanlıştı. Gerçek saat 01:33'te ölçüldü; plandan yaklaşık 3 saat öndeyiz. Bundan sonra saatler `date` ile ölçülerek yazılır.
- **Oturum 2 (07:00):** Blok 7–8 commit'leri push'landı (`ee40398`). Gece planına göre tam vaktindeyiz (blok 9'un plan başlangıcı 07:00).
- **Blok 8 kapısı (07:35):** Nermin olarak not ekleme (kırmızı ekran yok) ve "Yapıldı" kullanıcı tarafından telefonda doğrulandı.
- **Blok 9 (Sesli not), 07:09'da kod bitti, 07:35'te doğrulandı:**
  - `lib/core/voice.dart`: `VoiceInput` (`speech_to_text`, tr locale, dikte modu, 4 sn sessizlikte durur) ve `MicButton`.
  - Paneldeki mikrofon `/bilgi-ekle?sesli=1` açar ve dinleme kendiliğinden başlar. Sade modda "Not" ve "Sesli not" yan yana duruyor (Karar #56).
  - Android'de `RECORD_AUDIO` ve `RecognitionService` sorgusu, iOS'ta mikrofon ve konuşma izin metinleri eklendi. Telefonda Google tanıma servisi var.
  - Kullanıcı Türkçe tanımayı, "sesli not" etiketini ve AI önerilerini telefonda doğruladı. TRD §13'teki açık madde kapandı.
- **Blok 10 (Kaçırılan doz), 07:27'de bitti:**
  - `missed_dose_check(p_now)` pg_cron ile 5 dakikada bir çalışır. Yalnızca kritik ilaçları kontrol eder; ilaç eklenmeden önceki saatler sayılmaz. Organizatöre ve görüntüleyicilere tek bildirim yazar.
  - Geri alınan bir işlemde 20:00 için denendi: Ayşe ve Can'a "Akşam ilacı" bildirimi düştü, ikinci çalıştırma 0 kayıt üretti.
  - İlaçlar ekranında mockup 6 bandı var; `minuteClockProvider` ile dakikada bir yenileniyor. Kural `missedCriticalDoses` içinde ve 3 birim testi var.
  - `reset_demo_day()` yeni migration'la güncellendi ve 07:32'de kullanıcı onayıyla çalıştırıldı (Karar #57). 08:00 tansiyon dozu işaretlenmemiş bekliyor.
  - **Ortam notu:** `db query --remote --yes` ajan modunda onay istiyor. Okuma sorguları `--read-only` ile çalışır.
  - Commit'ler: `86aef39` (blok 9), `2e9a9ac` (blok 10). Push blok 11'de yapılacak.
- **Ek istek · İlaçlar (07:48–07:52):** "Günlük program / İlaçlar" seçicisi, `purpose` alanı, 4 örnek ilaç ve organizatör için ilaç kaldırma (`active = false`) eklendi (Karar #58). Reset artık demo ilaçlarını geri getiriyor. Kullanıcı telefonda doğruladı. Commit: `da606b0`.
- **Gün geçişi düzeltmesi (07:59):** `todayProvider` eklendi (Karar #59). Reset kullanıcı isteğiyle tekrar çalıştırıldı: 4 etkin ilaç, 3 görev, 1 doz kaydı.
- **Tasarım v2 · Sade yön (10:39–11:00):** Kullanıcı Claude Design canvas'ını paylaştı ve tam yeniden tasarım istedi (Karar #60–62).
  - Mockuplar `docs/design/mockups/sade/*.html` altına kopyalandı. `DESIGN.md` v2 token'larıyla güncellendi.
  - Ortak bileşenler (`lib/core/widgets.dart`): `TimelineRow`/`TimelineDot`/`TimelineText`, `ProgressRing`/`RingCount`, `AttentionStrip`, `InfoTile`, `IconCircle`, `CheckCircleButton`, `RaisedPrimaryButton`, `DoneBanner`, `FooterBar`, `HeaderIconButton`/`PlainIconButton`, `DashedRing`.
  - Ekranlar sırayla yeniden kuruldu: AI ile ekle, Görev, Sade mod, Devir, Panel (halka + "Bugünün planı" çekmecesi), İlaçlar (doz halkası + çizelge + ilaç kartları), Aile, Takvim (Ek E'den türetildi), alt menü.
  - `flutter analyze` temiz, 8 test geçiyor. Commit'ler `90b9670` → `d414be6`.
  - APK telefona kuruldu (`adb install -r`). Ekran kapalı olduğu için görsel kontrol kullanıcıyı bekliyor; MIUI `input keyevent`'i de engelliyor.
- **AI → Dikkat Listesi (Karar #63):** Migration `20261129002200_ai_attention_items.sql` uzak veritabanına gönderildi. `extract-care-info` yeniden dağıtıldı. Test seti 25 mesaja çıktı: 79/80 = %98,8, p95 3,4 sn (tek hata: reçete tarihinin saati null). Örnek: "Doktor, greyfurt yemesini yasakladı ya da az yemesi gerekiyor" → "Greyfurt: az yenmeli · Kaçınılacak · doktor". Onay ekranında amber kalkanlı satır olarak görünür; onaylanınca panel Dikkat şeridi yenilenir.
- **Dikkat Listesi güncelle/kaldır + bakım veren (Karar #64, ~11:30):** Kullanıcı denemesinde "artık greyfurt yiyebilir Doktor söyledi" yanlışlıkla "Greyfurt yiyebilir" (kaçınılacak) maddesi olmuştu; satır kullanıcı onayıyla silindi. Migration `20261129002300_attention_caregivers_and_removal.sql` gönderildi, `extract-care-info` yeniden dağıtıldı (model artık listeyi id'leriyle görüyor). Test seti 28 mesaj: 85/87 = %97,7, p95 5,6 sn (tek hata: "çarşamba 10'da kontrol" randevu yerine rapor tarihi). Eski Dikkat vakaları seed listesiyle çakışmasın diye kahve / aspirin / şeker örnekleriyle değiştirildi.
- **Blok 11 · Kapanış (12:13–12:25):**
  - Repo düzeni (Karar #66): v1 mockuplar `v1/` altına, Ek E tablosu v2'ye, yerel dosya atıfları işaretlendi, test dosyası yeniden adlandırıldı. Karar defterini bölen boş satır kaldırıldı (GitHub'da #61–65 tablo dışında görünüyordu), #62 sırasına alındı; içerik değişmedi.
  - README yeniden yazıldı: ne yaptığı, demo hesapları, uygulama + backend kurulumu, doğrulama komutları, repo yapısı.
  - `flutter analyze` temiz, 8 test geçiyor. Değerlendirme: 79/87 = %90,8 (eşik %85), p95 3,0 sn. 11:29'daki %97,7'den düşüş prompt'tan değil: test seti canlı Dikkat Listesi'ni görüyor ve liste değişti (greyfurt maddesi yok, 11:36'da "Pirinç" eklendi). Hatalar: `attention-lift-partial` 0/3 (kaldırılacak greyfurt yok), `attention-allergy` 0/3 (aspirin önerisi gelmedi, nedeni bilinmiyor), `attention-and-appointment` 5/6, `vague-weekend` 2/3.
  - Canlı cron kontrolü: `missed_dose` 08:30'da 2 bildirim üretti. `deadline-reminder` 09:00'da başarıyla çalıştı, yaklaşan tarih olmadığı için bildirim yok.
- **Ekran görüntüleri ve düzeltmeler (12:31–12:50):** 7 ekranın görüntüsü `docs/design/screenshots/` altına alındı (Ayşe 6 ekran, Nermin sade mod), README'ye eklendi. Görüntüler alınırken bulunan hatalar düzeltildi:
  - **Devir alıcı listesi:** Sunucu devri o an sorumlu kişiden başlatıyor, liste ise organizatörü dışlıyordu. Pazar günü Zeynep → Zeynep seçilebiliyor, Zeynep → Ayşe seçilemiyordu. Liste artık o an sorumlu kişiyi dışlıyor.
  - **Devir başlıkları:** Sunucu PDF için saati satır metnine yazıyor ("Bugün 13.00 Öğle yemeği"); ekranda saat zaten üst satırda olduğu için görevin kendi başlığı gösteriliyor. PDF değişmedi.
  - **Rol hapı** "Organizatö/r" diye bölünüyordu; tek satır yapıldı.
  - **Sade mod boyutları** (Karar #68), kullanıcının "kocaman olmuş" geri bildirimiyle.
  - Test sırasında Zeynep → Zeynep bir devir kaydı oluştu (`opened`), canlı veritabanında duruyor. Devir listesinde "Nöroloji randevusu" birden çok kez görünüyor: önceki denemelerden kalan görevler.
- **Demo sıfırlama (12:50):** Kullanıcı onayıyla `reset_demo_day()` çalıştırıldı; test artıkları (Zeynep → Zeynep devri, tekrarlanan görevler) da bununla silindi. Doğrulama: 3 görev, 0 devir/mesaj/bildirim, 1 doz kaydı (07:30 verildi, 08:00 tansiyon işaretsiz), 4 etkin ilaç, Dikkat Listesi 4 madde (Pirinç dahil).
- **Hesap değiştirme hatası (12:54–12:58):** Nermin'den çıkıp Ayşe ile girince "Henüz bir bakım çemberin yok" ekranı açıldı; veritabanında Ayşe organizatördü. Neden: çıkışta `membershipProvider` `null` olarak önbelleğe alınıyordu, başlangıç ekranı yeni oturumun verisi gelmeden bu değerle yönlendiriyordu. Düzeltme: üyelik kullanıcı kimliğine göre ayrı önbelleklenir (`membershipForUserProvider`), başlangıç ekranı kimliği yönlendiricinin kullandığı oturumdan okur. Soğuk açılışta Ayşe panele düştü; hesap değiştirme (Nermin → Ayşe) 13:00'te kullanıcı tarafından telefonda doğrulandı.
- **Demo şifresi (~12:58):** Kullanıcı isteğiyle 5 demo hesabın şifresi `123` yapıldı (Karar #69). Doğrulama: 5 hesap `123` ile 200, eski şifre 400.
- **Slogan:** "Bakımın ortak dili" olarak güncellendi (Karar #70). APK telefona yeniden kuruldu.

## Karar defteri

| # | Tarih | Karar | Gerekçe |
| --- | --- | --- | --- |
| 1 | 2026-11-28 | Tema: **Fountain of Life** | Konu bakım, AI ise araç. Fountain of Mind'da AI odaklı takımlarla yan yana kıyaslanırdık |
| 2 | 2026-11-28 | Ücretsiz katmanda **kotalı AI** (ayda 20 mesaj analizi, 2 devir özeti) | AI ürünün farkı ve demonun merkezi; ücretsiz kullanıcı da deneyimlemeli. Yükseltme anı: kota dolumu ya da ikinci aile üyesi |
| 3 | 2026-11-28 | Tek intent dosyası: **tüm hackathon MVP'si** | Jüri repoda niyeti tek bakışta görür. 2 günlük iş için feature başına dosya ağır |
| 4 | 2026-11-28 | Platform: **Flutter** (iOS + Android) | Ekip kararı |
| 5 | 2026-11-28 | Backend: **Supabase** (Auth, Postgres + RLS, Edge Functions) | Rol yetkileri (organizatör / bakım veren / görüntüleyici) RLS ile net tanımlanır |
| 6 | 2026-11-28 | **Gerçek AI**, mock yok | Kodu GitHub'da inceleyecek jüri için mock demo zayıf kalır |
| 7 | 2026-11-28 | AI modeli: **Claude Haiku 4.5**, çağrılar Edge Function üzerinden | Türkçe metinden JSON çıkarımında maliyet/performans dengesi iyi. Anahtar açık repoya girmez |
| 8 | 2026-11-28 | Sesli not **cihazda** metne çevrilir | Ek maliyet ve ek sağlayıcı yok |
| 9 | 2026-11-28 | MVP'ye 4 ek: sesli not, bakıcı sade modu, rapor/kontrol tarihi, kaçırılan doz bildirimi | Ekip kararı. Kesme sırası: çekirdek akış → rapor tarihi → sade mod → sesli not → kaçırılan doz |
| 10 | 2026-11-28 | Kaçırılan doz önce **uygulama içi bildirim**, FCM zaman kalırsa | Supabase push bildirimini hazır sunmuyor |
| 11 | 2026-11-28 | Başarı: demo akışı uçtan uca + AI çıkarımı 20 test mesajında **≥ %85** | Sayılabilir ve repoda tekrar üretilebilir olmalı |
| 12 | 2026-11-28 | DESIGN.md: **5 bölüm + token/bileşen ekleri**, repo kökünde | Flutter ThemeData doğrudan buradan kurulur. CLAUDE.md ile çelişkide DESIGN kazanır |
| 13 | 2026-11-28 | Font: **Plus Jakarta Sans** | Mockuplara en yakın font, Türkçe karakter desteği tam |
| 14 | 2026-11-28 | Yalnızca **açık tema** | Mockuplar açık temada; 2 günlük süre korunur |
| 15 | 2026-11-28 | Header gradyanı alt yazının **altından** açılır (mockuptan tek bilinçli sapma) | Mockupta beyaz alt yazı 3.2–3.6:1 kontrasta düşüyordu (AA altı). Düzeltmeyle en kötü durum 4.78:1 |
| 16 | 2026-11-28 | Mockupta olmayan ekranlar **mevcut kalıplardan türetilir** | Takvim, İlaçlar iskeletini; giriş/davet kart + birincil buton kalıbını kullanır. Yeni renk ya da bileşen yok |
| 17 | 2026-11-28 | Tasarım ölçütleri: **dokunuş sayısı + mockup sadakati** | Mesaj → onay ≤ 3, bakıcı işareti 1, devir ≤ 2 dokunuş |
| 18 | 2026-11-28 | MEMORY.md: 8 duraklı proje akışı, 4 bölüm, yazar etiketi yok | Dosya sırasıyla uyumlu (Intent 01, Design 02, Memory 03) |
| 19 | 2026-11-28 | State: **Riverpod**, yönlendirme: **go_router** | Supabase stream'leri ve async veriyle uyumlu, az boilerplate; go_router davet linkleri için deep link destekler |
| 20 | 2026-11-28 | Her adımın zorunlu kontrolü: **`flutter analyze` sıfır uyarı** | Hızlı ve 2 günde sürdürülebilir. AI test seti yalnızca prompt/şema değişince çalışır (Karar #11) |
| 21 | 2026-11-28 | **Conventional Commits**, durak/milestone sonunda push | Jüri GitHub'da temiz bir geçmiş görür |
| 22 | 2026-11-28 | Kod ve commit **İngilizce**, arayüz **Türkçe** ve tek strings dosyasında | Kod okunabilirliği; metinler tek yerden düzenlenir |
| 23 | 2026-11-28 | Kaynak hiyerarşisi: görünümde DESIGN.md, kapsamda intent, kodlamada CLAUDE.md | "Tek dosya, tek kaynak": her soru için tek bir yetkili dosya |
| 24 | 2026-11-28 | Auth: **e-posta + şifre**, katılım **6 haneli davet koduyla** | Deep link ya da SMS gerekmez; demo için 5 hesap seed edilir |
| 25 | 2026-11-28 | Kaçırılan doz **sunucuda** tespit edilir: pg_cron (5 dk) + Realtime | Bakıcının uygulaması kapalı olsa bile aile uyarı alır |
| 26 | 2026-11-28 | Devir **takvimdeki geçişte otomatik + organizatör elle**; özet devralan kişi açınca üretilip saklanır | Mockuptaki "A → Z Cuma 18:30" akışı; son dakika kayıtları da özete girer |
| 27 | 2026-11-28 | Çevrimiçi zorunlu; AI p95 ≤ 6 sn, devir ≤ 10 sn, ekran ≤ 1 sn | Önbellek işi 2 güne sığmaz; hedefler ölçülebilir |
| 28 | 2026-11-28 | Çıkarım **structured outputs** (`messages.parse` + `output_config.format`) ile | Haiku 4.5 destekliyor; şemaya uymayan çıktı riskini kaldırır |
| 29 | 2026-11-28 | Onaylı kaydı `confirm_extraction` RPC'si kullanıcı yetkisiyle yazar; Edge Function kayıt tablolarına yazamaz | "Onaysız kayıt yok" veritabanı düzeyinde garanti altında |
| 30 | 2026-11-28 | Devir özetinde Dikkat Listesi ve tamamlanan sayısı modelden değil **veritabanından** gelir; `ref_id`'si olmayan madde atılır | AI'ın Dikkat Listesi üretmemesi ve kaynaksız madde olmaması |
| 31 | 2026-11-28 | İlaç programı ve doz kaydı **P0**; Takvim sekmesi P1 | Panel ve sade moddaki "Verildi" kaydı doz verisine dayanıyor; takvim demoda yok |
| 32 | 2026-11-28 | ↻ #18'i değiştirir: duraklar diyagrama göre: Intent → Design → Memory → CLAUDE → TRD → Roadmap → `.claude/rules` → Geliştirme & demo; TRD ve ROADMAP repo kökünde | Ekibin geliştirme planı diyagramı; dosya adları diyagramla birebir |
| 33 | 2026-11-28 | "PDF olarak paylaş" MVP'de, **P1**; P1 içinde ilk sırada | Demo sahne 3'te ekranda görünüyor; saklanan özetten istemcide üretildiği için maliyeti düşük |
| 34 | 2026-11-28 | Davet kodu **süresiz**, tek kullanımlık, organizatör kullanılmamış kodu **iptal edebilir** | Kullanıcı kararı; süre sınırı gereksiz, iptal yetkisi yanlış paylaşılan kodu kapatır |
| 35 | 2026-11-28 | Kaçırılan doz bildirimi **yalnızca kritik ilaçlar** için | Kullanıcı kararı; bildirim yorgunluğunu önler |
| 36 | 2026-11-28 | Roadmap ufku **23:50–08:00**, tek geliştirici + Claude Code, saatlik bloklar | Kullanıcı kararı; 08:00 sonrası planın dışında |
| 37 | 2026-11-28 | **Bulut Supabase** (yerel yok); AI değerlendirme betiği **Dart** ile | Makinede Docker ve Deno yok; Dart zaten kurulu |
| 38 | 2026-11-29 | Plan & pitch dokümanı, yönerge görselleri ve mockup zip'i **repoya girmez**; `.git/info/exclude` ile yalnızca yerelde dışlanır | Kullanıcı kararı. İç notlar ve atölye görselleri herkese açık olmamalı. Dosya adları da public `.gitignore`'a yazılmaz |
| 39 | 2026-11-29 | Geliştirme ve demo cihazı: **USB ile bağlı Android telefon** | Emülatör imajı indirmek geceden 15–30 dk götürürdü; demo videosu da telefondan çekilir |
| 40 | 2026-11-29 | Tablo izinleri migration'da **açıkça** yazılır: `anon`'a hiçbir izin yok, yalnızca `authenticated`'a gereken izinler | Supabase'in otomatik izin ayarından bağımsız güvenli varsayılan; sağlık verisi |
| 41 | 2026-11-29 | Yapılandırma `--dart-define-from-file=.env` ile verilir | `.env` git dışında kalır; tek dosyadan okunur |
| 42 | 2026-11-29 | `care_schedule` satırları **geçiş** kaydıdır (gün + saat + yeni sorumlu); TRD FR-06 ve §4 güncellendi | "Cuma 18:30 Ayşe → Zeynep" gün başına tek satırla ifade edilemiyordu |
| 43 | 2026-11-29 | Demo hesapları `@example.com` adresli, ortak şifre seed'de açık yazılı | Jüri demoya giriş yapabilsin. Veriler kurgusal; `example.com` e-posta gönderilemeyen ayrılmış bir alan |
| 44 | 2026-11-29 | "Kim / ne zaman" alanları (`completed_by`, `marked_by`, `confirmed_by`, `accepted_at`) **sunucuda tetikleyiciyle** yazılır | İstemci başkası adına "verildi" ya da "onayladı" kaydı düşemez |
| 45 | 2026-11-29 | Çembere katılma ve davet işlemleri `security definer` RPC'lerle yapılır; `circle_members` ve `invites` tablolarına doğrudan yazma izni yok | Henüz üye olmayan kullanıcı RLS'e takılmadan, kontrollü biçimde katılabilsin. Denetleyicideki 8 "authenticated" uyarısı bilinçli kabul |
| 46 | 2026-11-29 | Klasör yapısı: `lib/core` (tema, metinler, router, ortak bileşenler) · `lib/data` (modeller, repository'ler) · `lib/features/<ekran>` | Tek geliştirici ve kısa süre için düz ve tahmin edilebilir yapı. CLAUDE.md'deki strings ve tema dosyalarının yeri belirlendi |
| 47 | 2026-11-29 | Riverpod otomatik yeniden deneme **kapalı** | Hatalar "Tekrar dene" durumuna düşmeli, sonsuz yükleme göstermemeli |
| 48 | 2026-11-29 | `extract-care-info` için yalnızca organizatöre açık **değerlendirme modu** (`eval`): veritabanına yazmaz, ham çıktıyı da döndürür | Test seti demo veritabanını kirletmeden ölçülebilsin; hatalar teşhis edilebilsin |
| 49 | 2026-11-29 | Model zamanı yerel `YYYY-MM-DDTHH:MM` olarak verir; sunucu `+03:00` ekler; sadece gün belliyse saat 09:00 | Saat dilimi hesabı modele bırakılmaz (Türkiye UTC+3, yaz saati yok) |
| 51 | 2026-11-29 | Bugünün doz satırları ilaç saatlerinden **istemcide türetilir**; doz işaretlenince `upsert` ile kayıt oluşur. `generate_dose_slots` cron işi kaldırıldı | Gece çalışmayan bir iş yüzünden ekranın boş kalma riski yok; daha az parça. Kaçırılan doz kontrolü (blok 10) aynı mantığı SQL'de kuracak |
| 52 | 2026-11-29 | Görev üstlenilince sunucu tetikleyicisi, üstlenen kişi ve profesyonel bakıcılar dışındaki tüm üyelere bildirim yazar; ekrandaki "haber verilir" metni aynı kuralla hesaplanır | Mockup 3'teki söz gerçekten tutulsun; metin ile davranış ayrışmasın |
| 53 | 2026-11-29 | Onay ekranında randevunun sorumlusu ayrı "Sorumlu" satırı olarak gösterilir; satırlar tek tek onaylanabilir, hepsi onaylanınca otomatik kaydedilir | Mockup 2'deki "4 kayıt" görünümü; veri modelinde sorumlu randevunun alanıdır |
| 54 | 2026-11-29 | Devir özetinde başlık takvimden, bekleyen ve sahipsiz işler veritabanından **kesin olarak** üretilir; model yalnızca "Önemli notlar"ı yazar | Model bir çalıştırmada bekleyenleri boş bıraktı; kritik listeler model değişkenliğine bırakılmaz |
| 55 | 2026-11-29 | Devir özeti, organizatör tarafından `regenerate` ile yeniden üretilebilir | Demo öncesi veri değiştiğinde özet tazelensin |
| 50 | 2026-11-29 | Alt ajan kullanılmaz; bloklar sırayla ilerler | Kullanıcının kullanım kotası kısıtlı (%41); alt ajanlar bağlamı yeniden okuyup maliyeti 2–3 katına çıkarır, aynı dosyalarda çakışır |
| 56 | 2026-11-29 | Sesli not: paneldeki mikrofon "Bilgi ekle"yi **dinleme açık** başlatır; sade modda "Not" ve "Sesli not" yan yana (mockup 4). Tanıyıcıya demo ailesinin adları ipucu verilir | Mesaj → onay ≤ 3 dokunuş korunur; adlar ("Zeynep", "Nermin") yanlış yazılmasın. Ses saklanmaz, yalnızca metin gelir (FR-19) |
| 57 | 2026-11-29 | `reset_demo_day()` sabah 08:00 **tansiyon dozunu işaretlenmemiş bırakır** (yeni migration ile) | Kullanıcı kararı. Mockup 6'daki kaçırılan doz bandı ve bildirimi demoda görünsün. Yan etki: sade modda şu anki iş kartı Öğle yemeği yerine Tansiyon ilacı olur; Nermin işaretleyince bant kaybolur |
| 58 | 2026-11-29 | İlaçlar sekmesinde **"Günlük program" / "İlaçlar"** seçicisi; `medications.purpose` alanı eklendi. Demo ilaçları: Pantoprazol 40 mg 07:30 · Amlodipin 5 mg 08:00 (kritik) · Asetilsalisilik asit 100 mg 13:30 (kritik) · Atorvastatin 20 mg 22:00 | Kullanıcı kararı. Saatler kullanım tarifine göre seçildi; programda kısa ad, listede ne ilacı olduğu ve kullanımı görünür. İlaç adları mockup 1, 4 ve 6'dan bilinçli olarak ayrılır. Veri ailenin girdiği örnektir; AI doz ya da ilaç üretmez |
| 59 | 2026-11-29 | "Bugün" tek kaynaktan gelir: `todayProvider` (dakikalık saatten türetilir, yalnızca gün değişince haber verir). İlaçlar, Takvim, Panel, Aile ve sade mod onu izler; paneldeki "şu an sorumlu" dakikada bir yenilenir | Uygulama gece açık kalınca ekranlar dünün tarihinde kalıyor, bugünün doz kayıtları eşleşmiyordu. Kullanıcı: "takvim her gün yenilenmeli" |
| 60 | 2026-11-29 | ↻ #15 ve #16'yı değiştirir: **"Sade yön · Günün zaman çizelgesi"** tasarımına tam geçiş (Claude Design canvas, 7 ekran, `docs/design/mockups/sade/`). Palet ve font aynı kalır; yerleşim, halka özeti, dikey zaman çizelgesi, 22–28 yarıçap ve yumuşak gölge gelir. Header gradyanı zemine erir ama beyaz metnin arkası yine `headerTextFloor`'dan açık olmaz. Veri modelinde karşılığı olmayan öğeler (ilaç kutusu stok çubuğu, "Hangi hastane?" seçenek kutucukları, "Acil" butonu) **eklenmez** | Kullanıcı kararı (10:39, teslimden 3 saat 20 dk önce). Kapsam intent'te kalır; AA kontrastı korunur |
| 61 | 2026-11-29 | ↻ #53'ü değiştirir: AI öneri satırlarında randevunun sorumlusu ayrı satır değil, başlığın yanında **kişi çipi**. Satırlardaki daireler yalnızca seçim yapar; kayıt alttaki "Hepsini onayla / Seçilen N kaydı onayla" ile yazılır (hepsi seçilince otomatik kayıt yok) | Mockup sade/02. Mesaj → onay yine ≤ 3 dokunuş (gönder → Hepsini onayla); kayıt anı tek ve açık |
| 62 | 2026-11-29 | v2'de mockuptan bilinçli sapmalar: (1) Devir ekranında Dikkat şeridi özet sayılarının **üstünde** (Prensip 1). (2) "Acil" butonu `emergencyPhone` zaten olduğu için kaldı; Karar #60'taki "eklenmez" listesinden çıkar. (3) Ses dalgası yerine mesaj metni gösterilir (ses saklanmaz). (4) Panel çizelgesinde gözlemler yok (istemcide gözlem sağlayıcısı yok) | Güvenlik prensibi mockuptan önce gelir; veri modelinde olmayan öğe uydurulmaz |
| 63 | 2026-11-29 | ↻ CLAUDE.md "Dikkat Listesi'ne AI içerik yazmasın" kuralını ve TRD §5'i değiştirir: AI, mesajda kural olarak söylenen kısıt/alerjiyi (`type: attention`, kategori + kaynak) **taslak** olarak önerir; organizatör onaylayınca `confirm_extraction` ile `attention_items`'a yazılır (`ai_generated`, `source_message_id`, `confirmed_by` yeni alanlar). Sunucu başlığın kelimelerini mesajda arar, bulamazsa atar; doktor geçmiyorsa kaynak `family`. Organizatör olmayanın önerisi gösterilmez, iletmesi istenir | Kullanıcı kararı: "AI sesle ya da yazıyla nasıl görev anlıyorsa Dikkat Listesi'ne de ekleme yapabilmeli". Güvence: onaysız kayıt yok, AI kendi bilgisinden madde/etkileşim üretemez. Test seti 25 mesaja çıktı (5 Dikkat vakası, 2'si tuzak): %98,8 |
| 64 | 2026-11-29 | ↻ #63'ü genişletir: (1) Dikkat Listesi'ni **bakım veren** de düzenler (RLS `attention_write` → `can_write_care`); görüntüleyici yazamaz. (2) AI listedeki maddeyi **günceller** (`attention_update`, ör. "Tuz, greyfurt" → "Tuz") ya da **kaldırır** (`attention_remove`); listede olanı tekrar eklemez. İzin veren cümle ("artık yiyebilir") asla yeni madde olmaz. Sunucu `attention_id`'nin listede olduğunu ve maddenin mesajda anıldığını kontrol eder | Kullanıcı kararı: "dikkat listesinde olan ve söylediğim bir şey ise kaldırması gerekir" ve "bakım veren rolüne de tanımlanmalı". Tetikleyen hata: "artık greyfurt yiyebilir Doktor söyledi" mesajı "Greyfurt yiyebilir" adlı bir kaçınılacak maddesine dönüşmüştü (satır silindi) |
| 65 | 2026-11-29 | Bakım alan kişinin profil fotoğrafı **yalnızca yerel demo derlemesinde**: `assets/local/recipient_photo.jpg` (300 px kare, EXIF'siz), `.git/info/exclude` ile dışlanır; repoda yalnızca `assets/local/.gitkeep` var. `RecipientAvatar` fotoğraf yoksa baş harfe düşer | Kullanıcı kararı. Foto gerçek bir aile üyesine ait; CLAUDE.md "gerçek kişisel veri kullanma" kuralı ve herkese açık repo nedeniyle kurgusal sağlık verisiyle birlikte GitHub'a girmez. Temiz klondan derleme yine çalışır |
| 66 | 2026-11-29 | Repo düzeni: v1 PNG mockupları `docs/design/mockups/v1/` altına arşivlenir, DESIGN.md Ek E tablosu v2 (`sade/*.html`) dosyalarını gösterir. Yerelde kalan kaynaklara (pitch planı, akış diyagramı) yapılan atıflar "yerel, repoda yok" diye işaretlenir. `widget_test.dart` → `strings_models_test.dart` | Kullanıcı isteği: repo jüri için düzenli ve anlaşılır olsun. İki mockup seti yan yana durunca hangisinin geçerli olduğu belli değildi; repoda olmayan dosyaya atıf okuyanı yarı yolda bırakıyordu |
| 67 | 2026-11-29 | ↻ #65'i değiştirir: bakım alan kişinin fotoğrafı ekran görüntülerinde **görünür** (`docs/design/screenshots/` repoya girer). Fotoğraf dosyası yine yalnızca yerel derlemede kalır | Kullanıcı kararı (12:35); fotoğrafsız derleme ve bulanıklaştırma seçenekleri sunuldu, kullanıcı fotoğrafın görünmesini seçti. Sağlık verileri kurgusal kalır |
| 68 | 2026-11-29 | Sade modda sistem yazı ölçeği **1.15x ile sınırlanır** (`AppSize.simpleModeMaxTextScale`). Dikkat kutucukları sabit ikili ızgara yerine içeriğe göre genişleyip sarılır; zaman satırında saat ayrı sütundadır; ikincil buton etiketleri ve rol hapları tek satırda kalır, gerekirse küçülür | Telefonda yazı 1.25x'ti; sade modun 20px yazısıyla birleşince normalin ~1,56 katına çıkıyordu ve kelimeler ortadan bölünüyordu ("Penisili/n"). Büyütme zaten tasarımda; Prensip 7 (metin kesilmez) korunur |
| 69 | 2026-11-29 | ↻ #43'ün şifresini değiştirir: demo hesaplarının ortak şifresi **`123`**. Canlı veritabanında SQL ile güncellendi (Auth'un 6 karakter alt sınırı yalnızca API ile şifre koyarken geçerli); `seed.sql`, README ve değerlendirme betiği aynı şifreyi kullanır. Uygulamanın kayıt ekranındaki 8 karakter kuralı değişmedi | Kullanıcı isteği: demoda hesaplar arası hızlı geçiş. Hesaplar kurgusal ve şifre zaten herkese açık README'de; ek risk yok |
| 70 | 2026-11-29 | Slogan **"Bakımın ortak dili"** olur (önceki: "Bakım paylaşılır. Bilgi kaybolmaz."). README, CLAUDE.md ve giriş ekranı (`S.slogan`) güncellendi; günlükteki eski geçişler tarihî kayıt olarak kalır | Kullanıcı kararı (12:59) |

## Sıradaki adım

**Yeni oturum buradan başlar.** 12:50 itibarıyla P0–P4 ve Blok 11 tamam, push yapıldı. Demo teslimi **29 Kasım 14:00**, sunum 15:00–16:00.

1. **Demo öncesi:** Telefonda Nermin oturumu açık; demo için Ayşe ile giriş yapılır. `reset_demo_day()` 12:50'de çalıştırıldı; demodan önce yeni deneme yapılırsa kullanıcı onayıyla tekrar çalıştırılır. Tansiyon dozu işaretlenmemiş kalır (Karar #57). 08:30'dan sonra yapılan reset'te bant hemen görünür, bildirim 5 dakika içinde gelir. "Pirinç" Dikkat maddesi kullanıcı denemesinden geldi ve kullanıcı kalmasını seçti (12:35); reset Dikkat Listesi'ne dokunmaz.

**Ortam ve çalışma notları (yeni oturum için):**
- Supabase CLI komutları `env -u SUPABASE_ACCESS_TOKEN npx supabase … --remote` ile çalışır. Kullanıcı ortamındaki eski token girişi eziyor.
- Yazma yapan `db query` için kullanıcı onayı ve `--yes` gerekir. Edge Function dağıtımı `functions deploy <ad> --use-api --yes` ile yapılır.
- Telefon: M2007J3SG (Android 12, id `22f71afb`). Kurulum `adb install -r` ile yapılır (oturum korunur). MIUI `adb input`'u engelliyor, dokunma testlerini kullanıcı yapıyor; ekran görüntüsü `adb exec-out screencap -p` ile alınabiliyor.
- API testlerinde Git Bash `curl` Türkçeyi bozuyor; Node `fetch` ya da Dart kullan.
- Demo hesapları: `ayse|mehmet|zeynep|nermin|viewer@example.com`, şifre `123` (Karar #69).
- Saatleri her zaman `date` ile ölçerek yaz (Blok 3–6'da tahmin yazılıp düzeltildi).
- Kullanım kotası kısıtlı: alt ajan yok, kısa adımlar, ekran görüntüsü yalnızca kapılarda.

**Bekleyen işler:**
- [x] Blok 8 kapısının kullanıcı tarafından teyidi (07:35)
- [x] `docs/design/screenshots/` (blok 11, 12:50)
- [x] TRD §13: `speech_to_text` Türkçe doğruluğu (blok 9, kullanıcı doğruladı)
- [x] `deadline_reminder` 09:00'da çalıştı (bildirim yok, yaklaşan tarih yok); `missed_dose` 08:30'da bildirim üretti
- [ ] Takvim sekmesinde DESIGN Ek E'deki 7 günlük şerit eklenmedi (yalnızca gün gruplu liste)
- [ ] Doğrulama kuralları için kalıcı birim testi yok (TRD §11; yerelde Deno yok)
- [ ] AI test seti canlı Dikkat Listesi'ne bağlı, sonuç listenin durumuyla değişiyor. Liste, test sırasında sabit bir listeyle verilmeli
- [ ] Plandan açık sorular: %72,3 verisinin kaynak linki · görüşülen aile sayısı ve 3 bulgu · problem slaytındaki hikâye · ekip isimleri ve rolleri · metindeki 11–12. bölümlerin eksikliği
