---
paths:
  - "lib/**"
  - "test/**"
---

# Flutter kuralları

- Renk, yazı stili, boşluk ve yarıçap yalnızca tema token'larından gelir (`DESIGN.md` Ek A–C). Widget içinde `Color(0x…)`, `Colors.*`, sabit `fontSize` ya da sayısal boşluk yazma.
- Ekrandaki her Türkçe metin strings dosyasından gelir. Widget içine metin gömme.
- `dynamic` kullanma. Supabase satırları ve AI yanıtları tipli modellere `fromJson` ile dönüştürülür.
- State yalnızca Riverpod provider'larıyla tutulur. Yönlendirme yalnızca go_router ile yapılır; `Navigator.push` kullanma.
- Supabase istemcisine yalnızca repository/servis katmanından erişilir. Widget doğrudan `Supabase.instance.client` çağırmaz.
- Claude API'yi istemciden çağırma. AI işlemleri `supabase.functions.invoke(...)` ile Edge Function üzerinden yapılır.
- Yapılandırma `String.fromEnvironment('SUPABASE_URL')` ve `String.fromEnvironment('SUPABASE_ANON_KEY')` ile okunur. Uygulama `flutter run --dart-define-from-file=.env` ile çalışır.
- Durum hapları her zaman ikon + metin taşır, yalnızca renk değil (`DESIGN.md` Ek D).
- Metinler sistem yazı boyutunun 1.3 katında taşmamalı. Sabit yükseklik yalnızca ikonlarda kullanılır.
- Mockupu olan ekranı yazarken önce `docs/design/mockups/sade/` altındaki mockupa bak (`v1/` yalnızca arşiv). Mockupu olmayan ekranı `DESIGN.md` Ek E'deki kalıptan türet.
- Değişiklikten sonra `flutter analyze` sıfır uyarıyla biter.
