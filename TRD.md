# TRD — CareBridge AI Hackathon MVP

> Teknik gereksinimler dokümanı · Sürüm 1.1 · 2026-11-28
> Girdiler: [`docs/intent/mvp.md`](docs/intent/mvp.md) (ne / niye) · [`DESIGN.md`](DESIGN.md) (görünüm) · [`CLAUDE.md`](CLAUDE.md) (kodlama kuralları) · [`MEMORY.md`](MEMORY.md) (kararlar) · İş sırası: [`ROADMAP.md`](ROADMAP.md)
> Bu doküman **nasıl çalışacağını** tanımlar. Kapsam çelişkisinde intent, görünüm çelişkisinde DESIGN.md kazanır.

## 1. Amaç ve kapsam

Aile üyesinin yazdığı ya da söylediği bakım bilgisini AI ile onaylı kayda dönüştüren, ortak panelde gösteren ve bakımı devralan kişiye kaynağı belli bir devir özeti sunan Flutter mobil uygulaması ve Supabase arka ucu.

Demo teslimi: **29 Kasım 2026, 14:00**. Tüm öncelikler bu tarihe göre belirlendi (bkz. §3).

## 2. Sistem mimarisi

```
┌──────────────────────────── Flutter (iOS + Android) ────────────────────────────┐
│  UI (DESIGN.md token'ları) ─ Riverpod ─ go_router ─ speech_to_text (tr_TR)       │
│        │ supabase_flutter: Auth · PostgREST · Realtime · Functions.invoke        │
└────────┼─────────────────────────────────────────────────────────────────────────┘
         ▼
┌──────────────────────────────── Supabase ───────────────────────────────────────┐
│  Auth (e-posta + şifre)                                                          │
│  Postgres + RLS ── tablolar (§4) ── audit tetikleyicileri                        │
│  Realtime ── notifications, tasks, dose_logs, handoffs                           │
│  pg_cron ── missed_dose_check (5 dk) · handoff_scheduler (5 dk) · deadline_reminder (günlük) │
│  Edge Functions (Deno/TS) ── extract-care-info · generate-handoff                │
│        │ ANTHROPIC_API_KEY yalnızca burada (Supabase secret)                     │
└────────┼─────────────────────────────────────────────────────────────────────────┘
         ▼
   Claude API · claude-haiku-4-5 · structured outputs (output_config.format)
```

- İstemci Claude API'yi **asla** doğrudan çağırmaz.
- Zamanlanmış işler saf SQL fonksiyonlarıdır. AI çağırmazlar, Edge Function tetiklemezler.
- AI yalnızca iki noktada kullanılır: mesajdan kayıt çıkarma ve devir özeti.

## 3. Fonksiyonel gereksinimler

Öncelik, intent'teki kesme sırasıdır. Süre daralırsa en alttan kesilir; **P0 her zaman çalışır durumda kalır**.

| ID | Gereksinim | Öncelik | Kabul ölçütü |
| --- | --- | --- | --- |
| FR-01 | E-posta + şifre ile kayıt/giriş, oturum kalıcılığı | P0 | Uygulama yeniden açıldığında oturum sürer |
| FR-02 | Bakım alan kişi profili: ad, yakınlık, yaş, kan grubu, aile hekimi, acil telefon | P0 | Çember ekranında (mockup 7) görünür; "Acil" butonu `tel:` ile arar |
| FR-03 | Dikkat Listesi: kategori (kaçınılacak / alerji / birlikte verilmez / diğer), kaynak (aile / doktor) | P0 | Organizatör ve bakım veren düzenler (Karar #64); panel, devir, sade mod ve profilde en üstte görünür |
| FR-04 | Davet kodu: organizatör rol seçip 6 haneli kod üretir. Kodun süresi dolmaz, tek kullanımlıktır; organizatör kullanılmamış kodu iptal edebilir | P0 | Kodla kayıt olan kişi doğru rolle çembere girer; iptal edilen ya da kullanılmış kod reddedilir |
| FR-05 | Roller: organizatör, bakım veren, görüntüleyici; bakım verende `is_professional` ve `simple_mode` bayrakları | P0 | Yetkiler §5'teki matrise uyar |
| FR-06 | Bakım takvimi: geçiş kayıtları ("hangi gün, saat kaçta, sorumluluk kime geçer"; ör. Pzt 08:00 → Ayşe, Cuma 18:30 → Zeynep) | P0 | Çember ekranındaki 7 günlük şerit geçiş kayıtlarından türetilir |
| FR-07 | Metin mesajı ile bilgi ekleme | P0 | Mesaj `messages` tablosuna yazılır, ardından `extract-care-info` çağrılır |
| FR-08 | AI çıkarımı: görev, randevu, temin, gözlem, ilaç notu, rapor/kontrol tarihi; sorumlu ve tarih | P0 | §6.1 sözleşmesine uyar; ≥ %85 alan doğruluğu (§10) |
| FR-09 | Onay ekranı: her öneri tek tek düzenlenir/onaylanır ya da "Tümünü onayla" | P0 | Onaylanmayan öneri hiçbir kayıt tablosuna yazılmaz |
| FR-10 | Ortak panel: bugünün zaman satırları, Dikkat kartı, bu haftanın sorumlusu | P0 | Realtime ile 2 sn içinde güncellenir |
| FR-11 | Görev detayı: üstlenme ("Ben üstleniyorum"), tamamlama, gelişmeler zaman çizelgesi, kaynak mesaj | P0 | Her durum değişikliği `activity_log`'a düşer |
| FR-12 | İlaç listesi ve doz kaydı: Verildi / Verilmedi / Atlandı | P0 | Panel ve İlaçlar sekmesi aynı `dose_logs` verisini gösterir. İlaçlar sekmesinde iki görünüm: "Günlük program" (dozlar) ve "İlaçlar" (ad, ne ilacı olduğu, kullanımı, saatler). Organizatör ilacı kaldırabilir: `active = false` olur, geçmiş doz kayıtları saklanır |
| FR-13 | Bekleyen ve sahipsiz işler | P0 | `assignee_id IS NULL` olan bekleyen görevler "Sorumlu yok" etiketiyle ayrı listelenir |
| FR-14 | Bakım devri: takvimdeki geçişte otomatik oluşur, organizatör elle de başlatabilir | P0 | Devralan kişi açınca özet üretilir (§6.2) ve saklanır; "Devri kabul et" durumu `accepted` yapar |
| FR-15 | Devir özeti kaynak bağlantısı | P0 | Her madde ilgili kaydı açar; kaynak mesajı yerinde genişler |
| FR-16 | Rapor/kontrol tarihi çıkarımı ve hatırlatma | P1 | Tarihten 7 gün ve 1 gün önce organizatöre bildirim gider |
| FR-21 | Devir özetini "PDF olarak paylaş" | P1 | Saklanan `handoffs.summary` ve Dikkat Listesi'nden istemcide PDF üretilir, sistem paylaşım menüsü açılır. PDF'de Dikkat Listesi en üsttedir; her madde kişi ve zaman bilgisini taşır |
| FR-17 | Takvim sekmesi: randevu, tetkik ve rapor tarihleri gün gruplu | P1 | DESIGN.md Ek E'deki kalıp |
| FR-18 | Bakıcı sade modu: yalnızca bugünün işleri, tek dokunuşla "Yapıldı", not ekleme | P2 | `simple_mode = true` olan üye girişte doğrudan bu ekrana düşer; alt menü yoktur |
| FR-19 | Sesli not: platform konuşma tanıma ile metne çevrilir, kullanıcı düzenleyip gönderir | P3 | Ses kaydı saklanmaz; `messages.input_type = 'voice'` |
| FR-20 | Kaçırılan doz bildirimi: **yalnızca kritik ilaç** (`is_critical`) planlanan saatten 30 dk sonra hâlâ işaretlenmemişse. Kritik olmayan ilaçlar bu aşamada bildirim üretmez | P4 | Organizatör ve görüntüleyicilere uygulama içi bildirim (§7, §8) |

## 4. Veri modeli

Tüm zamanlar `timestamptz`. İş kuralları `Europe/Istanbul` saat dilimine göre çalışır. Birincil anahtarlar `uuid`. Her tabloda `created_at` ve `created_by` alanları bulunur.

| Tablo | Temel alanlar | Not |
| --- | --- | --- |
| `profiles` | `id` (= `auth.users.id`), `full_name`, `color` | Kullanıcı başına bir satır |
| `care_recipients` | `name`, `relation_label`, `birth_year`, `blood_type`, `family_doctor`, `emergency_phone` | MVP'de çember başına bir kişi |
| `circle_members` | `recipient_id`, `user_id`, `role` (`organizer`/`caregiver`/`viewer`), `is_professional`, `simple_mode` | RLS'in temeli |
| `invites` | `recipient_id`, `code` (6 hane, benzersiz), `role`, `used_by`, `used_at`, `revoked_at` | Süresiz. `redeem_invite(code)` ile kullanılır, `revoke_invite(id)` ile organizatör iptal eder |
| `attention_items` | `recipient_id`, `category`, `text`, `source` (`family`/`doctor`), `sort_order`, `source_message_id`, `ai_generated`, `confirmed_by` | AI doğrudan yazamaz; AI önerisi (ekle / güncelle / kaldır) yalnızca organizatör ya da bakım veren onayıyla `confirm_extraction` üzerinden girer (Karar #63, #64) |
| `care_schedule` | `recipient_id`, `weekday` (1 = Pzt … 7 = Paz), `handover_time`, `member_id` | Her satır bir **geçiştir**: o gün o saatte sorumluluk `member_id`'ye geçer. `(recipient_id, weekday, handover_time)` benzersiz. Devir zamanlayıcısının girdisi |
| `messages` | `recipient_id`, `author_id`, `input_type` (`text`/`voice`), `body` | Her kaydın kaynağı |
| `ai_extractions` | `message_id`, `status` (`proposed`/`confirmed`/`discarded`), `proposal` (jsonb), `model`, `latency_ms`, `input_tokens`, `output_tokens` | Onay öncesi tek bekleme alanı |
| `tasks` | `recipient_id`, `type` (`task`/`appointment`/`supply`/`report_deadline`), `title`, `due_at`, `assignee_id`, `status` (`pending`/`done`/`cancelled`), `source_message_id`, `ai_generated`, `confirmed_by`, `completed_by`, `completed_at`, `note` | — |
| `observations` | `recipient_id`, `text`, `observed_on`, `source_message_id`, `ai_generated`, `confirmed_by` | "İştah azalması" gibi gözlemler |
| `medications` | `recipient_id`, `name` (ad + güç, ör. "Amlodipin 5 mg"), `purpose` (ör. "Tansiyon ilacı"), `dose_text`, `instructions` (kullanım metni), `times` (`time[]`), `is_critical`, `active` | Yalnızca kullanıcı girer, AI yazmaz |
| `dose_logs` | `medication_id`, `scheduled_at`, `status` (`given`/`not_given`/`skipped`), `marked_by`, `marked_at`, `note` | `(medication_id, scheduled_at)` benzersiz |
| `handoffs` | `recipient_id`, `from_member`, `to_member`, `scheduled_at`, `window_start`, `status` (`scheduled`/`opened`/`accepted`), `summary` (jsonb), `generated_at`, `accepted_at`, `trigger` (`schedule`/`manual`) | Özet bir kez üretilip saklanır |
| `notifications` | `recipient_id`, `user_id`, `type` (`missed_dose`/`deadline`/`handoff`/`task_claimed`), `payload` (jsonb), `read_at` | Realtime ile dinlenir |
| `activity_log` | `recipient_id`, `entity`, `entity_id`, `action`, `actor_id`, `at`, `diff` (jsonb) | Tetikleyicilerle yazılır, güncellenemez |

## 5. Yetkilendirme (RLS)

Her tabloda RLS açıktır. Temel koşul: kullanıcı, satırın `recipient_id`'si için `circle_members` tablosunda kayıtlı olmalı.

| İşlem | Organizatör | Bakım veren | Görüntüleyici | Edge Function (service role) |
| --- | --- | --- | --- | --- |
| Dikkat Listesi düzenleme | ✓ | ✓ | — | — |
| Profil, ilaç listesi, takvim düzenleme | ✓ | — | — | — |
| Davet kodu üretme ve iptal etme | ✓ | — | — | — |
| Mesaj gönderme | ✓ | ✓ | — | — |
| AI önerisini onaylama | ✓ | ✓ (kendi mesajı) | — | — |
| Görev üstlenme / tamamlama, doz işaretleme | ✓ | ✓ | — | — |
| Panel, devir, geçmiş okuma | ✓ | ✓ | ✓ | — |
| Devri elle başlatma | ✓ | — | — | — |
| `ai_extractions.proposal`, `handoffs.summary` yazma | — | — | — | ✓ |
| `attention_items`, `medications`, `tasks` yazma | — | — | — | **✗** |

- Edge Function'lar service role ile yalnızca öneri ve özet alanlarını yazar.
- Onaylanan öneriyi kayıt tablolarına `confirm_extraction(extraction_id, edited_items)` RPC'si taşır. Bu RPC kullanıcının yetkisiyle (`security invoker`) çalışır. "Onaysız kayıt yok" kuralı veritabanı düzeyinde garanti altındadır.

## 6. AI servisleri

Ortak kurallar:
- **Model:** `claude-haiku-4-5`. 1M token başına $1 girdi / $5 çıktı. Edge Function içinde `npm:@anthropic-ai/sdk` ile çağrılır.
- **Çıktı:** `client.messages.parse()` + `output_config.format` (Zod şeması). Yanıt şemaya uymazsa bir kez yeniden denenir, ardından kullanıcıya "Anlayamadım, tekrar yazar mısın?" gösterilir.
- **Hata yönetimi:**
  - `stop_reason` her zaman kontrol edilir; `refusal` ya da `max_tokens` gelirse öneri üretilmez.
  - 429 ve 5xx hatalarında SDK'nın kendi yeniden denemesi kullanılır (varsayılan 2 deneme).
  - İstek zaman aşımı 15 sn'dir.
- **Önbellek:** Haiku 4.5'te önbellekleme için en az 4096 token'lık önek gerekiyor. Sistem prompt'u bundan kısa olacağı için önbellekleme beklenmez.
- **Tahmini maliyet:** Bir çıkarım ~1.5K girdi + ~0.5K çıktı token ≈ $0.004. Bu bir tahmindir; gerçek değer `ai_extractions` tablosundaki token alanlarından okunur.
- **Prompt kuralları:**
  - Doz, teşhis, tedavi ya da ilaç etkileşimi yorumu yapılmaz.
  - Dikkat Listesi maddesi (`type: attention`) yalnızca mesajda kural olarak söylenen kısıt ya da alerjiden, kullanıcının kendi kelimeleriyle önerilir. Model gerekçe, etkileşim ya da mesajda olmayan yiyecek/ilaç ekleyemez; sunucu başlığın kelimelerini mesajda arar, bulamazsa maddeyi atar. `attention_source` mesajda doktor geçmiyorsa `family`'dir. Mesaj listedeki bir kısıtın kalktığını ya da değiştiğini söylüyorsa model `attention_update` / `attention_remove` önerir (`attention_id` listeden); sunucu id'nin listede olduğunu ve maddenin kelimelerinin mesajda geçtiğini kontrol eder. Listede zaten olan kısıt tekrar eklenmez. İzin veren cümle (`artık yiyebilir`) asla yeni madde olmaz. Yazma organizatör ya da bakım verenin onayıyla olur (Karar #63, #64).
  - Mesajda olmayan bilgi uydurulmaz. Belirsiz alan `null` bırakılır ve `questions` listesine eklenir.

### 6.1 `extract-care-info`

**Girdi** (istemci → function): `{ message_id }`. Function mesajı, çember üyelerini (`member_id`, ad, rol) ve şu anki tarih/saati (`Europe/Istanbul`) kendisi okur. İstemciden gelen metne güvenilmez.

**Çıktı şeması** (özet):

```json
{
  "items": [{
    "type": "appointment | task | supply | observation | report_deadline",
    "title": "string",
    "due_at": "ISO-8601 | null",
    "assignee_member_id": "uuid | null",
    "note": "string | null",
    "source_quote": "mesajdaki ilgili ifade"
  }],
  "questions": ["eksik/belirsiz alan için kullanıcıya sorulacak soru"]
}
```

**Doğrulama** (function, model çıktısından sonra):
- `assignee_member_id` çember üyesi değilse `null` yapılır.
- Geçmişe düşen `due_at` değeri `questions` listesine taşınır.
- `source_quote` mesajda geçmiyorsa öğe atılır.

Sonuç `ai_extractions.proposal` alanına yazılır ve istemciye döner.

### 6.2 `generate-handoff`

**Tetik:** Devralan kişi `handoffs` kaydını ilk kez açtığında (`status = scheduled → opened`). Özet zaten varsa yeniden üretilmez.

**Girdi:** `window_start` ile `scheduled_at` arasındaki görevler, gözlemler, doz kayıtları ve mesajlar. Her biri `id` değeriyle verilir.

**Çıktı:**

```json
{
  "headline": "Hafta sonu bakımı sende",
  "completed_count": 12,
  "pending": [{ "text": "...", "ref_ids": ["uuid"] }],
  "unowned": [{ "text": "...", "ref_ids": ["uuid"] }],
  "notes":   [{ "text": "...", "ref_ids": ["uuid"] }]
}
```

**Uygulamada değişen (2026-11-29):** `headline` takvimden kesin olarak hesaplanır (Cmt+Paz kapsayan dönem → "Hafta sonu bakımı sende"); `pending` ve `unowned` doğrudan veritabanındaki bekleyen görevlerden oluşur. Model yalnızca `notes` üretir. Organizatör `regenerate: true` ile özeti yeniden üretebilir.

**Doğrulama ve birleştirme:**
- Girdide olmayan bir `ref_id` içeren madde atılır. Böylece kaynaksız madde gösterilmez.
- `completed_count` modelden alınmaz, veritabanından sayılır.
- **Dikkat Listesi modelden geçmez.** Function onu `attention_items` tablosundan okuyup özetin başına ekler.

## 7. Zamanlanmış işler (pg_cron)

| İş | Sıklık | Ne yapar |
| --- | --- | --- |
| `generate_dose_slots` | Günlük 00:05 | Aktif ilaçların o günkü `times` değerlerinden `dose_logs` satırlarını (durumsuz) oluşturur |
| `missed_dose_check` | 5 dk | `is_critical` ilacın dozu `scheduled_at + 30 dk` geçtiği hâlde işaretlenmemişse, organizatör ve görüntüleyicilere tek bir `missed_dose` bildirimi yazar. Aynı doz için tekrar yazmaz |
| `handoff_scheduler` | 5 dk | `care_schedule` tablosunda sorumlunun değiştiği geçiş zamanı geldiyse `handoffs` kaydı (`trigger = schedule`) ve devralan kişiye `handoff` bildirimi oluşturur. `window_start` bir önceki devrin zamanıdır |
| `deadline_reminder` | Günlük 09:00 | `report_deadline` ve `appointment` görevleri için 7 ve 1 gün kala bildirim yazar |

Kaçırılan doz bildirimi en geç planlanan saatten 35 dk sonra oluşur (30 dk eşik + 5 dk tarama aralığı).

## 8. Bildirimler

- MVP'de bildirimler **uygulama içidir**. İstemci, `notifications` tablosunu `user_id = auth.uid()` filtresiyle Realtime üzerinden dinler.
- Uygulama açıkken uyarı bandı gösterilir (DESIGN.md: uyarı bandı) ve zil ikonuna rozet düşer.
- Uygulama kapalıyken üretilen bildirimler bir sonraki açılışta okunmamış olarak görünür.
- Push bildirimi (FCM) kapsam dışıdır. Zaman kalırsa `notifications` tablosuna eklenen satır bir Database Webhook ile FCM'e iletilir.

## 9. İstemci gereksinimleri (Flutter)

- **Paketler:** `supabase_flutter`, `flutter_riverpod`, `go_router`, `google_fonts`, `speech_to_text`, `url_launcher`, `pdf`, `share_plus`. PDF'de Türkçe karakterler için Plus Jakarta Sans font dosyası gömülür. Yeni paket eklemek için gerekçesinin `MEMORY.md` karar defterine yazılması gerekir.
- **Tema:** `DESIGN.md` Ek A–C'deki token'lar tek bir tema tanımında toplanır. Widget içinde sabit renk ya da boyut kullanılmaz (CLAUDE.md).
- **Metinler:** Tüm Türkçe arayüz metinleri tek bir strings dosyasındadır.
- **Yönlendirme:**
  - Rol ve `simple_mode` bayrağına göre başlangıç rotası seçilir: sade mod → bakıcı ekranı, diğer roller → panel.
  - Devir bildirimine dokunulduğunda devir ekranı açılır.
- **Modeller:** Supabase ve AI yanıtları tipli Dart modellerine dönüştürülür; `dynamic` kullanılmaz.
- **Bağlantı:**
  - Uygulama çevrimiçi çalışmayı gerektirir.
  - Bağlantı yoksa üst bant gösterilir: "İnternet bağlantısı yok. Değişiklikler kaydedilemez."
  - Yazma butonları bu sırada devre dışı kalır.
- **AI beklemesi:** Öneri kartı yerinde iskelet yükleme gösterir. 6 sn'yi geçerse "Biraz uzun sürüyor…" yazar; 15 sn'de hata durumuna geçer ve mesaj korunur.

## 10. Fonksiyonel olmayan gereksinimler

| Alan | Gereksinim | Ölçüm |
| --- | --- | --- |
| Performans | `extract-care-info` p95 ≤ 6 sn · `generate-handoff` p95 ≤ 10 sn · ekran açılışı (veri hazır) ≤ 1 sn · Realtime yansıma ≤ 2 sn | `ai_extractions.latency_ms`; demo cihazında elle ölçüm |
| AI doğruluğu | 20 Türkçe test mesajında alan bazında ≥ %85 | §11 değerlendirme betiği |
| Güvenlik | Anahtarlar yalnızca Supabase secret'larında; istemcide yalnızca `anon` anahtarı; tüm tablolarda RLS | `.env` repoda yok; RLS testleri |
| Gizlilik | Yalnızca kurgusal demo verisi; ses kaydı saklanmaz; AI'a yalnızca ilgili çemberin verisi gider | Kod incelemesi |
| İzlenebilirlik | Her oluşturma/değişiklik `activity_log`'da; her AI kaydı model, süre ve token bilgisi taşır | Tetikleyici testleri |
| Erişilebilirlik | WCAG AA kontrast; sistem yazı boyutu 1.3x'te taşma yok (DESIGN.md) | Demo cihazında 1.3x ile 7 ekran kontrolü |
| Kod kalitesi | `flutter analyze` sıfır uyarı | Her commit öncesi |

## 11. Test ve doğrulama

- **AI değerlendirme seti:** 20 kurgusal Türkçe mesaj ve beklenen çıktılar. İçerik:
  - Demo mesajı
  - Göreli tarihler ("yarın", "pazartesi", "haftaya")
  - Sorumlusu belirsiz mesajlar
  - Rapor bitiş tarihi
  - Yalnızca gözlem içeren mesajlar
  - AI'dan doz önerisi isteyen tuzak mesajlar
- **Metrik:** Karşılaştırılan alanlar `type`, `due_at` (dakika hassasiyeti, sabit "şimdi" değeriyle) ve `assignee_member_id`. `title` serbest metin olduğu için ölçüme girmez. Doğruluk = doğru alan / toplam beklenen alan. Fazladan üretilen öğeler yanlış sayılır.
- **Ne zaman çalışır:** Tek komutla çalışır. Prompt ya da şema değiştiğinde zorunludur (CLAUDE.md). Her çalıştırma gerçek API çağrısı yapar (~$0.08).
- **Birim testleri:** Çıkarım doğrulama kuralları (§6.1), devir `ref_id` filtresi (§6.2), Dart model dönüşümleri.
- **RLS testleri:** Görüntüleyici yazamaz, çember dışı kullanıcı okuyamaz, `attention_items` tablosuna AI önerisi yalnızca organizatörün `confirm_extraction` çağrısıyla girer.
- **Uçtan uca demo kontrolü:** Intent'teki 3 sahne seed verisiyle sıfırdan oynatılır. Dokunuş sayıları DESIGN.md'deki ölçütlere uyar.

## 12. Ortamlar ve yapılandırma

| Değişken | Nerede | Not |
| --- | --- | --- |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | Flutter, `--dart-define` | Repoda `.env.example` |
| `ANTHROPIC_API_KEY` | Supabase Edge Function secret | Asla istemcide ya da repoda değil |
| `SUPABASE_SERVICE_ROLE_KEY` | Yalnızca Edge Function ortamı | Supabase tarafından sağlanır |

- Tek ortam: hackathon için tek bir **bulut** Supabase projesi. Geliştirme makinesinde Docker olmadığı için yerel Supabase kullanılmaz. Şema `npx supabase db push` ile, Edge Function'lar `npx supabase functions deploy` ile gönderilir.
- AI değerlendirme betiği Dart ile yazılır ve dağıtılmış `extract-care-info` fonksiyonunu çağırır. Böylece yerelde Deno gerekmez.
- Şema, RLS, cron işleri ve seed verisi `supabase/migrations` ve `supabase/seed.sql` dosyalarında tutulur. Veritabanı sıfırdan kurulabilir olmalı.
- Seed verisi: demo ailesi (Fatma Hanım, Ayşe, Mehmet, Zeynep, Nermin), 5 hesap, Dikkat Listesi, 4 ilaç, hafta içi Ayşe / hafta sonu Zeynep takvimi.

## 13. Açık teknik konular

- [x] "PDF olarak paylaş" → MVP'de, P1 (FR-21).
- [x] Kritik olmayan ilaçlar için doz bildirimi → ilk aşamada yok (FR-20).
- [x] Davet kodu → süresiz, tek kullanımlık, organizatör iptal edebilir (FR-04).
- [ ] `speech_to_text` paketi platformun konuşma tanıma servisini kullanır. Android'de bu servis ağ üzerinden çalışabilir. Türkçe doğruluğu demo cihazında denenmeli.
