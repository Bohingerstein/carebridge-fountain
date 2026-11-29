---
paths:
  - "supabase/functions/**"
---

# Edge Function kuralları

- Model `claude-haiku-4-5`. Tarih ekli model ID'si kullanma.
- Claude'u `npm:@anthropic-ai/sdk` ile çağır. Yapılandırılmış çıktı için `client.messages.parse()` + `output_config.format` (Zod şeması) kullan. Eski `output_format` parametresini ve assistant prefill kullanma.
- Yanıtı okumadan önce `stop_reason` değerini kontrol et. `refusal` ya da `max_tokens` gelirse öneri üretme ve kullanıcıya hata döndür.
- Hataları SDK'nın tipli sınıflarıyla yakala (ör. `Anthropic.RateLimitError`, `Anthropic.APIError`). Hata mesajında metin eşleştirme yapma.
- `ANTHROPIC_API_KEY` yalnızca `Deno.env.get` ile okunur. Anahtarı loglama, yanıta koyma.
- İstemciden gelen metne güvenme. Function, `message_id` ile mesajı ve çember üyelerini veritabanından kendisi okur.
- İsteği yapan kullanıcının çember üyesi olduğunu, kullanıcının JWT'si ile kurulan istemci üzerinden doğrula.
- Model çıktısını TRD §6.1 ve §6.2'deki kurallarla doğrula: çember dışı `assignee_member_id` → `null`; mesajda geçmeyen `source_quote` → öğe atılır; girdide olmayan `ref_id` → madde atılır.
- Devir özetinde Dikkat Listesi ve `completed_count` modelden alınmaz, veritabanından okunur.
- `attention` önerisinin başlığındaki her anlamlı kelime mesajda geçmeli; geçmiyorsa öğe atılır. Mesajda doktor geçmiyorsa kaynak `family` olur.
- Prompt'ta: doz, teşhis, tedavi ya da ilaç etkileşimi yorumu yok; mesajda olmayan bilgi uydurulmaz; belirsiz alan `null` olur ve `questions` listesine eklenir.
- Her çağrıda `model`, `latency_ms`, `input_tokens` ve `output_tokens` değerlerini kaydet.
- Prompt ya da şema değiştiyse değerlendirme setini yeniden çalıştır; doğruluk ≥ %85 olmalı.
