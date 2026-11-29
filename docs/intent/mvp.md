# Intent: CareBridge AI — Hackathon MVP

> Fountain Hackathon 2026 · Fountain of Life · Demo teslimi: 29 Kasım 2026, 14:00
> Kaynak: ekibin ortak plan ve pitch dokümanı (`CareBridge AI — Ortak Plan ve Pitch Yapısı.md`; yerel, repoda yok)

## Bağlam

Bir yakının bakımını kardeşler, eşler ve profesyonel bakıcılar sırayla üstleniyor. Bilgi WhatsApp mesajlarına, telefon görüşmelerine ve kişisel notlara dağılıyor. Bakımı devralan kişi durumu öğrenmek için herkesi tek tek arıyor. Hangi ilacın verildiği belli olmuyor, dikkat edilecekler (alerji, böbrek, ilaç etkileşimi) yeni bakan kişiye ulaşmıyor, bazı işler iki kez yapılırken bazıları sahipsiz kalıyor. Kod tabanı sıfırdan başlıyor.

## Hedef

Aile üyesinin doğal dille yazdığı ya da söylediği bilgiyi AI ile onaylı bir bakım kaydına dönüştüren, bakımı devralan kişiye kaynağı belli bir devir özeti sunan, çalışan bir Flutter mobil uygulaması.

Çekirdek akış: **mesaj / sesli not → AI taslağı → kullanıcı onayı → ortak panel → Care Handoff özeti**

Teknik çerçeve: Flutter (iOS + Android) · Supabase (Auth, Postgres + RLS, Edge Functions) · AI çağrıları Edge Function üzerinden Claude Haiku 4.5 ile (Türkçe metinden yapılandırılmış JSON için maliyet/performans dengesi en iyi seçenek) · sesli not cihaz üzerinde metne çevrilir.

## Kullanıcı

| Rol | Kim | MVP'de ne yapar |
| --- | --- | --- |
| Organizatör | Çemberi kuran, genelde ödemeyi yapan çalışan yetişkin çocuk | Profil ve Dikkat Listesi oluşturur, üye davet eder, rol atar, ilaç listesini girer |
| Bakım veren | O dönem bakan kardeş ya da profesyonel bakıcı | Mesaj/sesli not ekler, görev tamamlar; bakıcı **sade modda** büyük butonlarla "yapıldı / verildi" işaretler |
| Görüntüleyici | Diğer aile üyeleri | Paneli ve devir özetini görür, kaçırılan doz bildirimi alır |

Demo ailesi: Ayşe (hafta içi), Mehmet (doktor), Zeynep (hafta sonu), profesyonel bakıcı.

## Başarı kriteri

1. **Demo akışı uçtan uca çalışır.** Gerçek uygulamada, mock veri kullanılmadan:
   - Ayşe'nin demo mesajından AI **4 kayıt** önerir (randevu yarın 10.00, sorumlu Mehmet, ilaç temini, gözlem: iştah azalması). Ayşe onaylayınca kayıtlar panele düşer.
   - Mehmet görevi üstlenir, bakıcı sade modda görevi tamamlayıp not ekler. Panelde kimin neyi yaptığı ve neyin beklediği görünür.
   - Zeynep giriş yapınca devir özetini görür: en üstte Dikkat Listesi, altında tamamlanan, bekleyen, sahipsiz işler ve önemli gelişmeler. Her maddeden kaynağına (mesaj, kişi, zaman) gidilebilir.
   - Aynı akış sesli notla başlatıldığında da çalışır.
2. **AI çıkarım doğruluğu ≥ %85.** Repodaki 20 Türkçe test mesajında (görev, tarih, sorumlu, gözlem, ilaç, rapor/kontrol tarihi alanları) alan bazında en az %85 doğruluk. Test seti ve ölçüm betiği repoda bulunur, tek komutla çalışır.
3. **Ek maddeler çalışır:** mesajdan rapor/kontrol tarihi çıkarılıp hatırlatma oluşur; devir özeti "PDF olarak paylaş" ile Dikkat Listesi başta olacak şekilde paylaşılır; kritik ilaç belirlenen sürede işaretlenmezse organizatör ve görüntüleyiciler bildirim alır (kritik olmayan ilaçlar bu aşamada bildirim üretmez).

## Kapsam dışı

- İlaç etkileşimi ya da doz kontrolü, doz önerme, teşhis, tedavi kararı, hastalık tahmini
- AI'ın Dikkat Listesi'ne içerik üretmesi (yalnızca aile ya da doktor girer)
- Hastane/e-Nabız/MHRS entegrasyonu, otomatik randevu alma
- WhatsApp entegrasyonu (mesajlar uygulamaya yazılır ya da yapıştırılır)
- Ödeme, abonelik ve AI kota altyapısı (gelir modeli yalnızca sunumda)
- B2B kurum paneli, vardiya yönetimi, bakıcı pazaryeri, sensör bağlantısı, gelişmiş stok sistemi
- Çoklu bakım profili (MVP tek bakım alan kişiyle çalışır), çoklu dil

## Riskler

| Risk | Azaltma |
| --- | --- |
| AI yanlış tarih, sorumlu ya da ilaç çıkarır | Onaysız kayıt yok; eksik/belirsiz alan kullanıcıya sorulur, tahminle doldurulmaz; her kayıt kaynak mesajına bağlı |
| Repo herkese açık; API anahtarı sızabilir | Anahtarlar yalnızca Supabase Edge Function ortam değişkenlerinde; `.env` repoya girmez, `.env.example` girer |
| Sağlık verisi (KVKK özel nitelikli veri) | Yalnızca kurgusal demo verisi; RLS ile profil yalnızca davetli üyelere açık; gerçek kullanıcı verisi hackathon'da toplanmaz |
| Kapsam, 2 günlük süreye sığmaz (5 ek madde) | Öncelik sırası: çekirdek akış → rapor tarihi + PDF paylaş → sade mod → sesli not → kaçırılan doz. Zaman kalmazsa son ikisi kesilir, çekirdek akış korunur. Saatlik sıra: `ROADMAP.md` |
| Push bildirimi Supabase'de hazır gelmez | Kaçırılan doz için önce uygulama içi bildirim; FCM entegrasyonu zaman kalırsa |
| Demo sırasında ağ ya da AI gecikir | Demo videosu önceden çekilir; canlı denemede seed edilmiş aile verisi hazır |
