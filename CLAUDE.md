# CLAUDE.md — CareBridge AI

## Proje

CareBridge AI: bir yakının bakımını paylaşan aileler için AI destekli bakım koordinasyonu uygulaması. Aile doğal dille yazar ya da konuşur, AI bunu onaylı bakım kaydına dönüştürür, bakımı devralan kişi kaynağı belli bir devir özeti alır. Slogan: *Bakım paylaşılır. Bilgi kaybolmaz.*

Fountain Hackathon 2026 MVP'si. Demo teslimi **29 Kasım 2026, 14:00**. Kodu jüri GitHub'da inceleyecek.

Kaynak dosyalar ve hangi soruda hangisinin geçerli olduğu:

| Soru | Kaynak |
| --- | --- |
| Ne yapıyoruz, ne yapmıyoruz? | [`docs/intent/mvp.md`](docs/intent/mvp.md) |
| Nasıl çalışır? (mimari, veri modeli, AI sözleşmeleri) | [`TRD.md`](TRD.md) |
| Hangi sırayla, ne zamana kadar? | [`ROADMAP.md`](ROADMAP.md) |
| Nasıl görünür, nasıl konuşur? | [`DESIGN.md`](DESIGN.md) + [`docs/design/mockups/`](docs/design/mockups/) |
| Nerede kaldık, niye böyle karar verdik? | [`MEMORY.md`](MEMORY.md) |
| Nasıl kodlanır? | Bu dosya |

## Stack

Flutter (Dart; iOS + Android) · Riverpod · go_router · Supabase (Auth, Postgres + RLS, Edge Functions) · Claude Haiku 4.5 (`claude-haiku-4-5`, structured outputs, yalnızca Edge Function üzerinden) · cihaz üzerinde konuşmadan metne çevirme · google_fonts (Plus Jakarta Sans)

## Kurallar

- Oturumun başında `MEMORY.md`'yi oku ve **Sıradaki adım** bölümünden devam et.
- Her değişiklikten sonra `flutter analyze` sıfır uyarıyla biter. Uyarı varsa adım bitmemiştir.
- Commit mesajları İngilizce ve Conventional Commits biçiminde (`feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`). Her durak ya da çalışan milestone sonunda `git push`.
- Kod, tanımlayıcı ve yorumlar İngilizce. Arayüzdeki tüm metinler Türkçe ve tek bir strings dosyasında toplanır.
- Her adımın sonunda `MEMORY.md`'ye günlük satırı ekle. Yeni bir karar alındığında aynı anda **Karar defteri**ne gerekçesiyle yaz.
- Çelişki olursa: görünüm ve dilde **DESIGN.md kazanır**, kapsamda **intent kazanır**.
- Renkler, yazı stilleri, boşluklar ve yarıçaplar yalnızca `DESIGN.md`'deki token'lardan oluşturulan temadan alınır.
- Mockupta olmayan ekranlar `DESIGN.md` Ek E'deki kalıplardan türetilir.
- AI'ın ürettiği her kayıt önce taslak olarak gösterilir, kullanıcı onaylayınca yazılır. Onaylanan kayıt kim onayladı ve kaynak mesaj bilgisini taşır.
- AI çıktısı JSON şemasına göre doğrulanır. Eksik ya da belirsiz alan kullanıcıya sorulur.
- AI prompt'u ya da JSON şeması değişirse 20 mesajlık test seti yeniden çalıştırılır; doğruluk %85'in altına düşmez.
- Süre daralırsa kesme sırası: çekirdek akış → rapor tarihi + PDF paylaş → sade mod → sesli not → kaçırılan doz. Saat sınırları ve kesim noktaları `ROADMAP.md`'dedir. Çekirdek akış (mesaj → onay → panel → devir) her zaman çalışır durumda kalır.
- Demo verisi kurgusaldır ve demo ailesini kullanır: Fatma Hanım, Ayşe, Mehmet, Zeynep, bakıcı Nermin.

## Yapma

- AI'ın önerdiği kaydı kullanıcı onayı olmadan veritabanına yazma.
- AI'a ilaç dozu, teşhis, tedavi ya da ilaç etkileşimi ürettirme. Dikkat Listesi'ne AI kendi içeriğini yazmasın: AI yalnızca kullanıcının mesajında söylenen kısıtı (ekleme, güncelleme ya da kaldırma), kullanıcının kelimeleriyle taslak olarak önerir; değişiklik organizatör ya da bakım veren onaylayınca yazılır (Karar #63, #64).
- Claude API'yi Flutter uygulamasından doğrudan çağırma. API anahtarı uygulama koduna girmez.
- Secret, `.env` ya da Supabase service role anahtarı commit etme. Repoya yalnızca `.env.example` girer.
- RLS'i kapatma ya da devre dışı bırakan politika yazma.
- Widget içinde sabit renk (`Color(0x…)`, `Colors.*`), sabit font boyutu ya da `DESIGN.md`'de olmayan bir değer kullanma.
- Arayüz metnini widget içine gömme.
- `dynamic` kullanma. Supabase ve AI yanıtları tipli modellere dönüştürülür.
- Mock AI yanıtıyla demo yapma.
- Gerçek kişisel ya da sağlık verisi kullanma.
- Suçlayıcı ya da alarmcı metin yazma ("Verilmedi!" değil, "30 dakikadır işaretlenmedi").
- Intent'teki kapsam dışı maddeleri ekleme: e-Nabız/MHRS entegrasyonu, ödeme ve kota, WhatsApp entegrasyonu, B2B paneli, çoklu profil, karanlık mod, çoklu dil.
- `flutter analyze` uyarı verirken commit atma.
