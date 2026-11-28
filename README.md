# CareBridge AI

**Bakım paylaşılır. Bilgi kaybolmaz.**

Bir yakının bakımını paylaşan aileler için AI destekli bakım koordinasyonu. Aile doğal dille yazar ya da konuşur, AI bunu onaylı bakım kaydına dönüştürür, bakımı devralan kişi kaynağı belli bir devir özeti alır.

Fountain Hackathon 2026 · Fountain of Life

> 🚧 Hackathon süresince geliştiriliyor. Güncel durum: [`ROADMAP.md`](ROADMAP.md) · [`MEMORY.md`](MEMORY.md)

## Dokümanlar

| Dosya | İçerik |
| --- | --- |
| [`docs/intent/mvp.md`](docs/intent/mvp.md) | Ne yapıyoruz, ne yapmıyoruz |
| [`DESIGN.md`](DESIGN.md) | Tasarım sözleşmesi, token'lar, [mockuplar](docs/design/mockups/) |
| [`CLAUDE.md`](CLAUDE.md) · [`.claude/rules/`](.claude/rules/) | Kodlama kuralları |
| [`TRD.md`](TRD.md) | Mimari, veri modeli, AI sözleşmeleri |
| [`ROADMAP.md`](ROADMAP.md) | İş sırası ve kesim noktaları |
| [`MEMORY.md`](MEMORY.md) | Yol günlüğü ve karar defteri |

## Stack

Flutter · Riverpod · go_router · Supabase (Auth, Postgres + RLS, Realtime, Edge Functions, pg_cron) · Claude Haiku 4.5

## Çalıştırma

```bash
cp .env.example .env   # Supabase URL ve publishable key
flutter pub get
flutter run --dart-define-from-file=.env
```
