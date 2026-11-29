# ROADMAP.md — CareBridge AI

> Gece planı: **28 Kasım 23:50 → 29 Kasım 08:00** (8 saat 10 dk) · Tek geliştirici + Claude Code
> Ne yapılacağı [`TRD.md`](TRD.md)'de (FR numaraları), nasıl görüneceği [`DESIGN.md`](DESIGN.md)'de, kurallar [`CLAUDE.md`](CLAUDE.md)'de. Bu dosya yalnızca **sırayı, saati ve kesim noktalarını** belirler.
> Demo teslimi 29 Kasım 14:00. 08:00 sonrası bu planın dışındadır.

## Nasıl okunur

- Her bloğun bir **bitiş saati** ve bir **kapısı** var. Kapı geçilmeden sonraki bloğa başlanmaz.
- Blok uzarsa sonraki blokları kaydırmak yerine **en alttaki öncelik kesilir**: P4 → P3 → P2 → P1. P0 asla kesilmez.
- Her kapıdan sonra: `flutter analyze` sıfır uyarı → commit (Conventional Commits) → `MEMORY.md`'ye bir satır. ⬆ işaretli kapılarda ayrıca `git push`.

## Ön koşullar (senin yapman gerekenler, 23:50–00:05)

Bunlar Claude Code'un yapamayacağı, hesap gerektiren adımlar:

- [ ] github.com'da boş bir repo aç (`gh` kurulu değil) ve URL'ini ver
- [ ] supabase.com'da bulut proje aç (Docker olmadığı için yerel Supabase yok). Proje URL'i, `anon` anahtarı ve veritabanı şifresini hazır tut
- [ ] console.anthropic.com'dan bir API anahtarı al. Repoya değil, yalnızca Supabase secret'ına girecek
- [ ] Demo cihazı: USB hata ayıklaması açık bir Android telefon ya da emülatör (`flutter devices` ile görünmeli)

## Gece planı

| # | Saat | Blok | İçerik (FR) | Kapı |
| --- | --- | --- | --- | --- |
| 0 | 23:50–00:15 | Kurulum + `.claude/rules` | `git init`, `.gitignore`, `.env.example`, GitHub remote · `flutter create` + paketler (TRD §9) · `npx supabase init` + `link` · **Durak 7:** `.claude/rules` dosyaları | `flutter run` boş uygulamayı açar · ilk commit ⬆ |
| 1 | 00:15–01:15 | Veritabanı | 15 tablo, enum'lar, RLS, `activity_log` tetikleyicileri · RPC'ler: `redeem_invite`, `revoke_invite`, `confirm_extraction` · seed: demo ailesi + 5 hesap | `db push` başarılı · RLS kontrolü: görüntüleyici yazamaz, çember dışı kullanıcı okuyamaz |
| 2 | 01:15–01:45 | Tema + iskelet | DESIGN.md token'larından tema · strings dosyası · go_router + 4 sekmeli alt menü · giriş ekranı (FR-01) · rol/sade moda göre başlangıç rotası | Seed hesapla giriş yapılır, panel iskeleti açılır |
| 3 | 01:45–02:45 | AI çıkarım | `extract-care-info` (FR-07, FR-08) · Zod şeması + doğrulama kuralları (TRD §6.1) · 20 mesajlık test seti + Dart değerlendirme betiği | Demo mesajından 4 öneri çıkar · **değerlendirme ≥ %85** ⬆ |
| 4 | 02:45–04:00 | Çekirdek ekranlar | Mockup 2: onay ekranı (FR-09) · Mockup 1: panel + Dikkat kartı + mesaj alanı (FR-03, FR-10) · Mockup 3: görev detayı, üstlenme, gelişmeler, kaynak mesaj (FR-11, FR-13, FR-15) · Realtime | **Demo sahne 1–2** uçtan uca çalışır |
| 5 | 04:00–04:45 | İlaçlar + çember | Mockup 6: ilaç programı, Verildi/Verilmedi/Atlandı (FR-12) · `generate_dose_slots` cron · Mockup 7: profil, Dikkat Listesi tablosu, takvim şeridi, Acil, davet kodu üret/iptal et (FR-02, FR-04, FR-05, FR-06) | Panelde doz durumu ilaç ekranıyla aynı |
| 6 | 04:45–05:45 | Bakım devri | `generate-handoff` (TRD §6.2) · `handoff_scheduler` cron + elle başlatma (FR-14) · Mockup 5: devir ekranı, kaynak bağlantıları, "Devri kabul et" | **Demo sahne 3** çalışır → **P0 tamam** ⬆ |
| 7 | 05:45–06:30 | P1 | **Önce** PDF paylaş (FR-21, demo sahne 3'te görünüyor) · rapor/kontrol hatırlatması + `deadline_reminder` cron (FR-16) · Takvim sekmesi (FR-17) | PDF Türkçe karakterlerle açılır ve paylaşılır |
| 8 | 06:30–07:00 | P2 · Sade mod | Mockup 4: bakıcı ekranı, tek dokunuş "Yapıldı", not (FR-18) | Nermin girişte doğrudan sade moda düşer |
| 9 | 07:00–07:25 | P3 · Sesli not | `speech_to_text` (tr_TR) → düzenlenebilir metin → aynı çıkarım akışı (FR-19) | Demo mesajı sesle söylendiğinde 4 öneri çıkar |
| 10 | 07:25–07:45 | P4 · Kaçırılan doz | `missed_dose_check` cron (yalnızca kritik ilaç) · uyarı bandı + zil rozeti (FR-20) | Seed'deki kritik doz 30 dk geçince bildirim düşer |
| 11 | 07:45–08:00 | Kapanış | `flutter analyze` · değerlendirme betiği · 7 ekranın görüntüsü → `docs/design/screenshots/` · README (kurulum + demo hesapları) · `MEMORY.md` | Temiz depo, tüm kapılar işaretli ⬆ |

## Kesim noktaları

Saat geldiğinde blok bitmemişse:

| Saat | Durum | Karar |
| --- | --- | --- |
| 02:45 | AI doğruluğu < %85 | Prompt'u 20 dk daha iyileştir. Hâlâ altındaysa sonucu `MEMORY.md`'ye yaz ve devam et; demo mesajı doğru çalışıyorsa demo korunur |
| 04:00 | Sahne 1–2 çalışmıyor | Blok 5'teki çember ekranı yalnızca okunur hale gelir (davet ve takvim düzenleme sonraya kalır) |
| 05:45 | P0 bitmedi | **P1–P4'ün tamamı kesilir.** Kalan süre P0 ve kapanışa gider |
| 06:30 | P1 bitmedi | Takvim sekmesi kesilir; PDF ve rapor hatırlatması korunur |
| 07:00 | Sade mod bitmedi | P3 ve P4 kesilir |
| 07:45 | — | Ne durumda olursa olsun kapanışa geçilir |

Kesilen her madde `MEMORY.md` karar defterine "neden kesildi" gerekçesiyle yazılır.

## 08:00'e sığmazsa (bu planın dışında)

Kesilen maddeler, 08:00–14:00 arasında zaman ayrılırsa bu sırayla ele alınır: P1 → P2 → P3 → P4. Demo videosu, pitch deck ve kullanıcı görüşmeleri bu roadmap'in kapsamında değildir.

## İlerleme

| Blok | Durum | Bitiş | Not |
| --- | --- | --- | --- |
| 0 · Kurulum + rules | ✅ | 00:40 | Telefon: M2007J3SG (Android 12); boş uygulama açıldı |
| 1 · Veritabanı | ✅ | 00:55 | 4 migration + seed; 9 RLS kontrolü geçti; güvenlik denetleyicisinde anon uyarısı yok |
| 2 · Tema + iskelet | ✅ | 00:55 | Ayşe girişte panele düşüyor; Dikkat Listesi Supabase'den geliyor; 4 test geçiyor |
| 3 · AI çıkarım | ✅ | ~01:05* | Değerlendirme: 64/64 (%100), p95 3.0 sn; ara çalıştırmalar %84–94 |
| 4 · Çekirdek ekranlar | ✅ | ~01:15* | Sahne 1–2 telefonda kullanıcı tarafından doğrulandı; veritabanı kontrolü geçti |
| 5 · İlaçlar + çember | ✅ | ~01:25* | Doz işaretleme panel ile tutarlı (kullanıcı doğruladı); aile ekranı, davet, kayıt |
| 6 · Bakım devri (P0 ✓) | ✅ | ~01:36* | Sahne 3 telefonda kullanıcı tarafından doğrulandı → **P0 tamam** |
| 7 · P1 | ✅ | 01:45 | PDF (Türkçe font gömülü) kullanıcı tarafından doğrulandı; bildirim zili, Takvim; 09:00 hatırlatma cron'u kuruldu, henüz tetiklenmedi |
| 8 · P2 Sade mod | ✅ | 07:35 | Kod 01:52'de bitti; not ekleme ve "Yapıldı" 07:35'te telefonda kullanıcı tarafından doğrulandı |
| 9 · P3 Sesli not | ✅ | 07:35 | Panel, Bilgi ekle ve sade modda sesli not; Türkçe tanıma ve sesli mesajdan AI önerisi kullanıcı tarafından telefonda doğrulandı |
| 10 · P4 Kaçırılan doz | ✅ | 07:27 | `missed_dose_check` (5 dk) geri alınan bir işlemde 20:00 için denendi: 2 bildirim, ikinci çalıştırmada 0. Uyarı bandı + 3 birim testi. Canlı bildirim 08:30'da bekleniyor |
| 11 · Kapanış | 🟡 | 12:25 | Analyze temiz, 8 test, değerlendirme %90,8; README (kurulum + demo hesapları), repo düzeni, push ⬆. Ekran görüntüleri kullanıcıyla alınacak |

* Blok 3–5 için önce tahmini saatler (01:35, 02:20, 02:55) yazılmıştı; gerçek saat ölçülünce (01:33) düzeltildi. Blok 6 için de ölçmeden 01:45 yazılmıştı; doğrusu ~01:36. Yıldızlı saatler yaklaşıktır.
