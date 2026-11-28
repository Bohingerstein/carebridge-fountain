---
paths:
  - "supabase/migrations/**"
  - "supabase/seed.sql"
---

# Veritabanı kuralları

- Şema değişikliği yalnızca yeni bir migration dosyasıyla yapılır. Gönderilmiş bir migration'ı düzenleme; düzeltme için yeni migration yaz.
- Her tabloda `alter table … enable row level security` ve en az bir politika olur. Politikasız tablo bırakma.
- İzinleri açıkça yaz: `revoke all on <tablo> from anon;` ve yalnızca gereken işlemler için `grant … to authenticated;`. `anon` rolüne hiçbir tabloda izin verme.
- Zaman alanları `timestamptz`. İş kuralları `Europe/Istanbul` saat dilimine göre hesaplanır.
- Birincil anahtarlar `uuid default gen_random_uuid()`. Her tabloda `created_at` ve `created_by` alanları bulunur.
- Çember erişimi tek bir yardımcı fonksiyonla kontrol edilir (ör. `is_circle_member(recipient_id)`). Politikalarda aynı alt sorguyu tekrarlama.
- `attention_items`, `medications` ve kayıt tabloları (`tasks`, `observations`) service role tarafından yazılmaz. AI önerisi bu tablolara yalnızca kullanıcı yetkisiyle çalışan `confirm_extraction` RPC'si üzerinden girer (`security invoker`).
- `security definer` fonksiyonlarda `set search_path = ''` kullan ve tablo adlarını şemayla yaz (`public.tasks`).
- `activity_log` yalnızca tetikleyicilerle yazılır. İstemciye `insert/update/delete` izni verme.
- Seed verisi yalnızca kurgusal demo ailesini içerir: Fatma Hanım, Ayşe, Mehmet, Zeynep, Nermin. Gerçek kişi verisi kullanma.
- Tablo ve alan adları `TRD.md` §4 ile birebir aynıdır. Yeni alan gerekiyorsa önce TRD'yi güncelle.
