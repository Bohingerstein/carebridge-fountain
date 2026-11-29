# CareBridge AI

**Bakım paylaşılır. Bilgi kaybolmaz.**

Bir yakının bakımını paylaşan aileler için AI destekli bakım koordinasyonu. Aile doğal dille yazar ya da konuşur, AI bunu onaylı bakım kaydına dönüştürür, bakımı devralan kişi kaynağı belli bir devir özeti alır.

Fountain Hackathon 2026 · Fountain of Life

## Ne yapıyor

- **Mesajdan kayda:** "Annemin kontrolü perşembe 10:30'da, Mehmet götürecek" gibi bir mesajdan AI görev, randevu, ilaç ve Dikkat Listesi önerileri çıkarır. Hiçbir şey kullanıcı onaylamadan yazılmaz. Onaylanan her kayıt, onaylayan kişiyi ve kaynak mesajı taşır.
- **Panel ve ilaçlar:** Günün planı, doz işaretleme, kritik doz 30 dakika işaretlenmezse sakin bir uyarı ve bildirim.
- **Bakım devri:** Devralan kişiye, her maddesi kaynağına bağlı bir özet sunulur. Özet PDF olarak da paylaşılabilir.
- **Sade mod:** Profesyonel bakıcı için büyük dokunma alanları, tek dokunuşla "Yapıldı" ve sesli not.

## Ekranlar

| Panel | AI ile ekle | Görev | Sade mod |
| --- | --- | --- | --- |
| <img src="docs/design/screenshots/01-panel.png" width="200"> | <img src="docs/design/screenshots/02-ai-ekle.png" width="200"> | <img src="docs/design/screenshots/03-gorev.png" width="200"> | <img src="docs/design/screenshots/04-bakici.png" width="200"> |

| Devir | İlaçlar | Aile |
| --- | --- | --- |
| <img src="docs/design/screenshots/05-devir.png" width="200"> | <img src="docs/design/screenshots/06-ilac.png" width="200"> | <img src="docs/design/screenshots/07-aile.png" width="200"> |

## Demo hesapları

Kurgusal demo ailesi (Fatma Hanım'ın bakımı). Tüm hesapların şifresi `CareBridge2026!`.

| E-posta | Kişi | Rol |
| --- | --- | --- |
| `ayse@example.com` | Ayşe | Organizatör |
| `mehmet@example.com` | Mehmet | Bakım veren |
| `zeynep@example.com` | Zeynep | Bakım veren |
| `nermin@example.com` | Nermin | Profesyonel bakıcı, sade mod |
| `viewer@example.com` | Can | Görüntüleyici |

## Stack

Flutter · Riverpod · go_router · Supabase (Auth, Postgres + RLS, Realtime, Edge Functions, pg_cron) · Claude Haiku 4.5 (yalnızca Edge Function üzerinden) · cihaz üzerinde Türkçe konuşma tanıma

## Kurulum

**Uygulama**

```bash
cp .env.example .env   # Supabase URL ve publishable key
flutter pub get
flutter run --dart-define-from-file=.env
```

**Backend** (Supabase bulut projesi)

```bash
npx supabase link --project-ref <project-ref>
npx supabase db push                                  # migration'lar + pg_cron işleri
npx supabase db query --remote -f supabase/seed.sql   # demo ailesi
npx supabase secrets set ANTHROPIC_API_KEY=<anahtar>
npx supabase functions deploy extract-care-info
npx supabase functions deploy generate-handoff
```

API anahtarı yalnızca Supabase secret'ında durur; uygulama koduna girmez.

## Doğrulama

```bash
flutter analyze                         # sıfır uyarı
flutter test                            # birim testleri
dart run tool/eval/extract_eval.dart    # 28 mesajlık AI test seti, canlı fonksiyona karşı (eşik %85)
```

RLS kontrolleri: [`supabase/tests/rls_outsider.sql`](supabase/tests/rls_outsider.sql).

## Repo yapısı

```
lib/
  core/        tema (DESIGN.md token'ları), router, Türkçe metinler (strings.dart), ortak bileşenler
  data/        tipli modeller ve Supabase repository'leri
  features/    ekran başına bir klasör (panel, add_info, task, medications, handoff, caregiver, ...)
supabase/
  migrations/  şema, RLS, RPC'ler, cron işleri
  functions/   extract-care-info (mesaj → öneri), generate-handoff (devir özeti)
tool/eval/     AI test seti ve değerlendirme betiği
docs/          intent ve tasarım mockupları
```

## Dokümanlar

| Dosya | İçerik |
| --- | --- |
| [`docs/intent/mvp.md`](docs/intent/mvp.md) | Ne yapıyoruz, ne yapmıyoruz |
| [`DESIGN.md`](DESIGN.md) | Tasarım sözleşmesi, token'lar, [mockuplar](docs/design/mockups/sade/) |
| [`TRD.md`](TRD.md) | Mimari, veri modeli, AI sözleşmeleri |
| [`ROADMAP.md`](ROADMAP.md) | İş sırası ve kesim noktaları |
| [`MEMORY.md`](MEMORY.md) | Yol günlüğü ve karar defteri |
| [`CLAUDE.md`](CLAUDE.md) · [`.claude/rules/`](.claude/rules/) | Kodlama kuralları (Claude Code ile geliştirildi) |
