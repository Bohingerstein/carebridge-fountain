# DESIGN.md — CareBridge AI

> Ürünün tasarım sözleşmesi. Bu dosya ile CLAUDE.md ya da kod arasında çelişki olursa **DESIGN.md kazanır.**
> Niyet: [`docs/intent/mvp.md`](docs/intent/mvp.md) · Mockuplar: [`docs/design/mockups/sade/`](docs/design/mockups/sade/) (geçerli, "Sade yön · Günün zaman çizelgesi", Claude Design canvas) · eski PNG set [`docs/design/mockups/`](docs/design/mockups/) yalnızca arşiv
>
> **v2 (29 Kasım, Karar #60):** Palet ve font değişmedi. Yerleşim sade yöne geçti: halka özeti, dikey zaman çizelgesi, zemine eriyen header, 22–28 yarıçap, yumuşak gölge. Aşağıdaki eklerde v2 ile gelen satırlar **(v2)** etiketlidir.

## Problem

Bir yakının bakımını birden fazla kişi paylaştığında bilgi WhatsApp mesajlarına, telefon görüşmelerine ve kişisel notlara dağılıyor. Bakımı devralan kişi durumu öğrenmek için herkesi tek tek arıyor. Hangi ilacın verildiği bilinmiyor; alerji, tuz kısıtı ya da birlikte verilmemesi gereken ilaçlar yeni bakan kişiye ulaşmıyor. Bazı işler iki kez yapılırken bazıları sahipsiz kalıyor.

Tasarımın çözmesi gereken soru: **"Şu an ne durumdayız, kim neyi yaptı, bana ne kaldı?"** sorusunun cevabı tek bakışta görülmeli.

## Hedef kullanıcı

| Kişi (demo) | Rol | Ekranı | İhtiyacı |
| --- | --- | --- | --- |
| Ayşe | Organizatör, hafta içi bakım | Ana panel, AI ile bilgi ekleme | Konuştuğu şeyin kayda dönüşmesi, kontrolün elinde kalması |
| Mehmet | Bakım veren (doktor randevuları) | Görev detayı | Neyin sahipsiz olduğunu görüp tek dokunuşla üstlenmek |
| Nermin | Profesyonel bakıcı | Bakıcı sade modu | Yalnızca bugünün işleri; büyük, tek dokunuşla "Yapıldı" |
| Zeynep | Bakım veren, hafta sonu | Bakım devri | Kimseyi aramadan devri tek ekrandan almak |
| Fatma Hanım | Bakım alan kişi | (Kullanıcı değil, tüm ekranların öznesi) | Güvenli ve kesintisiz bakım |

Uygulamayı genellikle telefonda, kısa aralıklarla, başka bir işin ortasında kullanan aile üyeleri. Teknolojiyle rahat olmayan bakıcılar da var.

## Çözüm yaklaşımı

Flutter mobil uygulaması (iOS + Android), tek açık tema. Üç adım, üç görsel dil:

1. **Topla:** Her ana ekranın altında sabit "Mesaj yaz ya da konuş" alanı ve mikrofon butonu. Giriş her zaman bir dokunuş uzakta.
2. **Organize et:** AI mesajı kayıt kartlarına böler. Her kart tek tek ya da "Tümünü onayla" ile kesinleşir. Onaylanmayan hiçbir şey kaydedilmez.
3. **Devret:** Devir ekranı sabit bir sırayla okunur: Dikkat Listesi → Tamamlananlar → Bekleyenler → Önemli notlar → "Devri kabul et".

Navigasyon: alt menüde 4 sekme (Panel · Takvim · İlaçlar · Aile). Bakıcı sade modunda alt menü yoktur.

## Tasarım prensipleri

1. **Dikkat Listesi her zaman en üstte.** Fatma Hanım'ı gösteren her ekranda (panel, devir, sade mod, profil) Dikkat Listesi ilk kart olarak ve amber renkte görünür. Kaydırmadan görülür, gizlenemez. Yalnızca katlanabilir (panel: "3 madde ⌄").
2. **Onaysız kayıt yok, AI her zaman etiketli.** AI'ın ürettiği her içerik mor "✦ AI önerisi" rozeti taşır. Onaylanınca kayıtta iz kalır: "AI önerisi, Ayşe onayladı". Onay ekranının altında sabit not durur: "Onaylamadığınız hiçbir şey kaydedilmez."
3. **Kaynak ve zaman her yerde.** Her kayıt `Kişi · zaman` alt satırı taşır (ör. "Nermin · 08:04", "Ayşe, Çar 14:05"). Devirdeki her madde 🔗 ile kaynak mesajına bağlanır.
4. **"Denetim" değil, "birlikte bakmak".** Suçlayıcı ya da alarmcı dil kullanılmaz. Yazılan şey olgudur: "Verilmedi!" yerine "08:00 tansiyon ilacı 30 dakikadır işaretlenmedi". Sahipsiz iş "Sorumlu yok" olarak gösterilir, kimse işaret edilmez.
5. **Etken ve samimi dil.** Kullanıcıya "sen" diye seslenilir. Butonlar fiil ve birinci tekil şahısla yazılır: "Ben üstleniyorum", "Devri kabul et", "4 kayıt hazırladım", "Hafta sonu bakımı sende".
6. **WCAG AA kontrast.** Tüm metin/zemin çiftleri en az 4.5:1, büyük metin (≥ 19px kalın ya da ≥ 24px) en az 3:1. Ekteki tablo her çifti doğrular.
7. **Sistem yazı boyutuna uyum.** Telefonda yazı 1.3x'e kadar büyütüldüğünde metin kesilmez, butonlar taşmaz. Satırlar sarılır, sabit yükseklik yalnızca ikonlarda kullanılır. Kelime ortasından bölünme yoktur: kısa etiketler (rol hapı, ikincil buton) tek satırda kalır ve gerekirse küçülür. Sade modda yazı zaten büyük olduğundan sistem ölçeği 1.15x ile sınırlanır (Karar #68).
8. **Yeni ekran tasarlanmaz, kalıptan türetilir.** Mockupta olmayan ekranlar (Takvim, giriş/davet, kaynak mesaj) ekteki kalıplardan kurulur. Yeni renk, yeni bileşen ya da yeni yazı boyutu eklenmez.

## Başarı ölçütleri

| # | Ölçüt | Hedef | Nasıl ölçülür |
| --- | --- | --- | --- |
| 1 | Mesajdan onaylı kayda | Metni yazmak ya da söylemek hariç ≤ 3 dokunuş (gönder → Tümünü onayla) | Demo sahnesi 1'i elle sayma |
| 2 | Bakıcının bir işi işaretlemesi | 1 dokunuş ("Yapıldı") | Sade mod, demo sahnesi 2 |
| 3 | Devri açıp kabul etmek | ≤ 2 dokunuş (devir kartı → Devri kabul et) | Demo sahnesi 3 |
| 4 | Mockup sadakati | 7 ekran mockupla yan yana konduğunda renk, sıra ve hiyerarşi birebir tutar. Tek bilinçli sapma header gradyanı (bkz. Renk) | `docs/design/screenshots/` altındaki Flutter ekran görüntüleri, `docs/design/mockups/` ile eşleştirilir |

---

## Ek A — Renk

Tüm değerler mockuplardan piksel olarak okundu.

| Token | Değer | Rol | Niye bu renk? |
| --- | --- | --- | --- |
| `primary` | `#2C5BD0` | Birincil buton, kullanıcı mesaj balonu, mikrofon, aktif kart kenarlığı | Güven ve sakinlik veren mavi. Sağlıkta yaygın, alarm çağrıştırmaz |
| `primaryText` | `#2552C4` | Saat, link, aktif sekme, "Bekliyor" metni | `primary`'nin metin için koyulaştırılmış hali (beyaz zeminde 6.81:1) |
| `primarySoft` | `#EAF0FD` | Aktif sekme hapı, "Bekliyor" ve "Bu hafta: Ayşe" çipleri | Mavinin vurgu gerektirmeyen bilgi tonu |
| `ink` | `#16213A` | Başlıklar, gövde metni | Saf siyah yerine lacivert-siyah, mavi paletle uyumlu |
| `inkMuted` | `#5B6579` | `Kişi · zaman` satırları, açıklamalar, pasif sekme | Kaynak bilgisi her yerde var. Okunur kalmalı ama başlıkla yarışmamalı |
| `background` | `#F2F5FA` | Sayfa zemini | Beyaz kartların ayrışması için gölgeye gerek bırakmayan soğuk gri |
| `surface` | `#FFFFFF` | Kartlar, ikincil butonlar | — |
| `border` | `#D7D9DD` | İkincil buton kenarlığı ("+ İlaç ekle", "PDF olarak paylaş") | — |
| `attention` / `attentionInk` | `#FFF4E2` / `#7A4A00` | Dikkat Listesi, "Önemli notlar" başlığı | Amber "dikkat et" der ama kırmızı gibi "tehlike" demez. Her ekranda sabit durduğu için yorucu olmamalı |
| `success` / `successInk` | `#E3F6EC` / `#1C6E48` | Verildi, Tamamlandı, Yapıldı, Tamamlananlar | — |
| `successSolid` | `#2FA36B` | Tamamlananlar kartındaki dolu onay ikonu | — |
| `danger` / `dangerInk` | `#FDEBE5` / `#A63D24` | Bekleyenler, "Sorumlu yok", Verilmedi, kaçırılan doz uyarısı, Acil | Yalnızca aksiyon gerektiren durumlar için. Yumuşak zemin + koyu metin; alarm değil uyarı |
| `neutralSoft` / `neutralInk` | `#F0F3F8` / `#46506A` | Atlandı | Ne iyi ne kötü bir durum, nötr gri |
| `ai` / `aiInk` | `#EEEFFF` / `#4044B8` | "✦ AI önerisi" rozeti, "Nasıl: AI önerisi" satırı | AI içeriği, kullanıcı içeriğinden renkle ayrışır (Prensip 2) |
| `headerGradient` | `#2C5BD0` → `#8ABAE0` | Panel, görev, devir, çember ekranlarının üst alanı | **Bilinçli sapma:** mockupta alt yazılar `#5285E6–#5F92E5` zemine düşüyor (beyazla 3.2–3.6:1, AA altı). Gradyanın açılması alt yazının **altından**, kartın arkasında başlar. Metnin arkası en açık `#3C6DDA` olur (4.78:1) |
| `headerGradient` **(v2)** | `#2C5BD0` → `#3C6DDA` → `#4F82E6` → `#A9D9E0` → `background` | Aynı ekranlar | Header zemine erir, ayrı bir bant gibi durmaz. Metnin bittiği yere kadar `#2C5BD0 → #3C6DDA` düz kalır; `#4F82E6` (beyazla 3.4:1) ve sonrası yalnızca kartların arkasına düşer. Alt yazı `headerSubtle #EEF3FF` |
| `dangerSolid` **(v2)** | `#B23F25` | "Üstlen" butonu, sahipsiz işin kesik halkası, sayı rozeti | Beyaz metinle 5.78:1. Sahipsiz iş dolu kırmızı değil, kesik çizgiyle gösterilir: "henüz kimse almadı", suçlama yok |
| `ringStart` / `ringEnd` / `ringTrack` **(v2)** | `#C8F08F` → `#4FC3A1` / `#EDF1F7` | Günün ilerleme halkası (panel 3/5, sade mod 2/4, ilaç 1/4) | Taze, olumlu bir yeşil. Halkanın ortasındaki sayı `ink`; renk tek başına anlam taşımaz |
| `doneStart` / `doneEnd` / `doneInk` **(v2)** | `#D9F7B8` → `#8EDDBE` / `#145A3A` | Zaman çizelgesinde tamamlanan noktası (✓) | Yapılanlar sakin bir yeşil daireyle geçmişe çekilir |
| `line` / `outline` / `divider` / `handle` **(v2)** | `#E3E8F0` / `#DCE2EC` / `#EEF1F6` / `#CBD3E1` | Çizelge çizgisi · ikincil buton kenarı ve gelecek noktası · ayraç · çekmece tutamağı | Hepsi dekoratif; metin taşımaz |
| `upcomingInk` **(v2)** | `#8A93A6` | Gelecek noktasındaki ikon | Yalnızca ikon (3:1 yeterli) |
| `primaryHalo` **(v2)** | `#DCE6FB` | "Şimdi" noktasının ve mikrofonun çevresindeki hale | Odak noktası renk + şekille vurgulanır |
| `segmentTrack` **(v2)** | `#E4E9F2` | İki parçalı seçicinin zemini; seçili parça beyaz | — |
| `shadow` **(v2)** | `ink` %6–8 · `primary` %28 | Kartlar (0 12 30) · birincil buton (0 10 24) | Ek C'deki "gölge yok" kuralını değiştirir: kart zeminden yine renkle ayrışır, gölge yalnızca derinlik verir |

**Üye renkleri** (avatar zemini, takvim günü): Ayşe `#FFD9C2` · Mehmet `#D7ECFF` · Zeynep `#D3F1DF` · Nermin `#E4DBFF`. Bugünün günü `#FFD9C2` + `#7A3A16` metin. Avatar harfi her zaman `ink` ya da üyenin koyu tonudur (ör. Nermin `#4A2F9E`).

**Kontrast tablosu (AA ≥ 4.5:1):** `ink`/`surface` 16.0 · `ink`/`background` 14.64 · `inkMuted`/`background` 5.36 · beyaz/`primary` 5.98 · `primaryText`/`primarySoft` 5.96 · `attentionInk`/`attention` 6.87 · `successInk`/`success` 5.53 · `dangerInk`/`danger` 5.49 · `aiInk`/`ai` 6.73 · `neutralInk`/`neutralSoft` 7.22 · beyaz/`#3C6DDA` 4.78. Hepsi geçer.

## Ek B — Tipografi

**Plus Jakarta Sans** (`google_fonts` paketi). Türkçe karakterleri tam destekler. Geometrik ama yumuşak; mockuplara en yakın font. Boyutlar mockuptaki büyük harf yüksekliğinden türetildi (±1px).

| Token | Boyut / ağırlık | Kullanım |
| --- | --- | --- |
| `display` | 28 / 800 | Görev başlığı ("İlaç temini") |
| `title` | 24 / 800 | Ekran başlığı ("Hafta sonu bakımı sende", "İlaçlar", "Günaydın Nermin") |
| `titleSm` | 22 / 800 | Header selamlaması ("Merhaba Ayşe"), sade mod görev adı |
| `heading` | 18 / 700 | Bölüm başlığı ("Bugün", "Bugünkü program"), kişi adı |
| `body` | 16 / 600 | Liste öğesi adı, saat, buton |
| `bodyRegular` | 16 / 400 | Mesaj balonu, açıklama |
| `meta` | 13 / 500 | `Kişi · zaman`, alt satırlar |
| `label` | 12 / 600 | Alt menü etiketi, rozet |
| `display` **(v2)** | 30 / 800 | Görev başlığı (28'in yerine) |
| `titleLg` **(v2)** | 26 / 800 | "Hafta sonu sende", "Günaydın Nermin" |
| `bodyLg` **(v2)** | 20 / 700–800 | Sade mod satırları ve saatleri |
| `bodySm` **(v2)** | 15 / 700 | Kutucuk metni, Dikkat şeridi, ikincil buton |
| `caption` **(v2)** | 14 / 600 | Header alt yazısı, "Aç / Kapat" |

Saatler (`08:00`) `body` ağırlığında ve `primaryText` renginde, tablo rakamlarıyla (`FontFeature.tabularFigures`) yazılır. Böylece alt alta hizalanır.

## Ek C — Boşluk, şekil, yükseklik

| Token | Değer | Ölçüldüğü yer |
| --- | --- | --- |
| Sayfa kenar boşluğu | 20 | Tüm kartlar x=20–370 |
| Kart iç boşluğu | 16 | Dikkat kartı, panel kartının 16px içinde |
| Kartlar arası | 12 | Sade mod görev kartları |
| Kart köşe yarıçapı | 24 | Panel kartı |
| İç kart / çip / buton yarıçapı | 16 / tam yuvarlak / 14 | Dikkat kartı, çipler, butonlar |
| Birincil tam genişlik buton | 56 yükseklik | "Tümünü onayla", "Ben üstleniyorum", "Devri kabul et" |
| Satır içi buton | 48 yükseklik | "Onayla", düzenle ✎ |
| Sade mod "Yapıldı" | 64 yükseklik | Sade mod aktif kart |
| Gölge | Yok ya da çok hafif | Kartlar zeminden renkle ayrışır |
| **(v2)** Büyük kart / çekmece yarıçapı | 28 | Panel özet kartı, AI öneri kartı, alt çekmece |
| **(v2)** Kutucuk yarıçapı | 22 | Bilgi kutucukları, çember üye kartları |
| **(v2)** Buton yarıçapı | 18 (56'lık) · 22 (64'lük) · 14 (48'lik) | "Devri kabul et" · "Ben üstleniyorum" · "Üstlen" |
| **(v2)** Çizelge noktası | 40 (sade mod 56, özet şeridi 36) | Dikey çizgi noktaların merkezinden geçer |
| **(v2)** İlerleme halkası | 112 çap, 12 kalınlık (sade mod 88 / 10) | Panel, İlaçlar, sade mod |

## Ek D — Bileşenler

- **Dikkat kartı:** `attention` zemin, kalkan ikonu + "Dikkat Listesi" başlığı, beyaz çipler (Tuz kısıtlı · Penisilin alerjisi · +1). Profil ekranında etiket–değer tablosu olarak açılır (Kaçınılacak / Alerji / Birlikte verilmez). Doktor kaynaklı satırda "(doktor notu)" yazar.
- **Zaman satırı:** solda saat (`primaryText`), ortada ad + `Kişi · zaman`, sağda durum hapı.
- **Durum hapı:** ikon + metin, asla yalnızca renk değil. ✓ Verildi/Tamamlandı (success) · ◷ Bekliyor (primarySoft) · ✕ Verilmedi (danger) · ⏭ Atlandı (neutral).
- **İlaç işaretleme üçlüsü:** bekleyen dozda satırın altında eşit genişlikte üç buton: Verildi · Verilmedi · Atlandı.
- **AI öneri kartı:** üstte "✦ AI önerisi · N kayıt hazırladım". Her satırda tür ikonu, tür etiketi, değer, ✎ ve "Onayla". Altta sabit kilit notu ve "Tümünü onayla".
- **Mesaj balonu:** kullanıcı mesajı sağda, `primary` zemin, beyaz metin. Altında "🎙 Ayşe · sesli not · 14:05".
- **Mesaj giriş alanı:** alt menünün hemen üstünde yüzen beyaz hap, sağda `primary` mikrofon dairesi.
- **Uyarı bandı (kaçırılan doz):** `danger` zemin, beyaz kutuda zil ikonu, olgu cümlesi + "Aileye bildirim gitti · 08:30".
- **Bölüm kartı (devir):** başlık ikonu + renkli başlık + sayı ("Bekleyenler · 2"), satırlarda 🔗 kaynak linki.
- **Avatar:** daire, üye rengi zemin, baş harf. Devir başlığında `A → Z` geçişi.
- **Header:** `headerGradient` üzerinde beyaz başlık ve alt yazı, sağda yarı saydam beyaz ikon butonu. Kart, header'ın üstüne biner.
- **(v2) Zaman çizelgesi:** dikey `line` çizgisi üzerinde durum noktaları: tamamlandı (`done` gradyanı + ✓), şimdi/sıradaki (`primary` kenar ya da dolu + `primaryHalo` hale), gelecek (beyaz + `outline` kenar), gözlem/not (`attention`), sahipsiz (`danger` + `dangerSolid` kesik kenar). Satırda üstte `meta` (saat · tür), altta ad; sağda kişi avatarı ya da eylem. Panelde "Şimdi" çizgisi.
- **(v2) İlerleme halkası:** `ringTrack` üzerinde `ring` gradyanı, ortada "3/5" ve altında "bugün". Yanında ikon + sayı + kelime lejantı (tamam · bekliyor · sahipsiz).
- **(v2) Alt çekmece (panel):** kapalıyken "Bugünün planı" + yatay 5 noktalı özet; açılınca çizelgenin tamamı ve "YARIN" satırı.
- **(v2) Bilgi kutucukları:** 3'lü ızgara, ikon dairesi + kısa metin ("Ayşe ekledi · Bugün 14:05 · AI · onaylı"; devirde "12 tamam · 2 bekliyor · 2 not").
- **(v2) Dikkat şeridi:** tek satırlık `attention` şerit, kalkan ikonu + "Tuz · Penisilin" + ›. Dikkat kartının kompakt hali; dokununca açılır. Prensip 1 geçerli.
- **(v2) Onay dairesi:** AI öneri satırının sağında 48'lik daire; boşken `outline` kenar, onaylıyken `successSolid` dolu + ✓.

## Ek E — Ekranlar ve türetme kuralları

| # | Ekran | Geçerli mockup (v2) |
| --- | --- | --- |
| 1 | Ana panel | [`sade/01-panel.html`](docs/design/mockups/sade/01-panel.html) |
| 2 | AI ile bilgi ekleme | [`sade/02-ai-ekle.html`](docs/design/mockups/sade/02-ai-ekle.html) |
| 3 | Görev detayı | [`sade/03-gorev.html`](docs/design/mockups/sade/03-gorev.html) |
| 4 | Bakıcı sade modu | [`sade/04-bakici.html`](docs/design/mockups/sade/04-bakici.html) |
| 5 | Bakım devri | [`sade/05-devir.html`](docs/design/mockups/sade/05-devir.html) |
| 6 | İlaç programı | [`sade/06-ilac.html`](docs/design/mockups/sade/06-ilac.html) |
| 7 | Bakım çemberi ve profil | [`sade/07-aile.html`](docs/design/mockups/sade/07-aile.html) |

İlk tasarımın PNG mockupları arşiv olarak [`docs/design/mockups/v1/`](docs/design/mockups/v1/) altında durur; uygulama onlara göre değil, v2'ye göre kurulur (Karar #60).

Veri modelinde karşılığı olmayan öğeler uygulanmaz: ilaç kutusu stok çubuğu, "Hangi hastane?" seçenek kutucukları (AI soruları metin olarak kalır), ses dalgası/oynatma (ses saklanmaz, FR-19; yerine metin). "Acil" butonu, acil telefon kayıtlıysa görünür. Devir ekranında Dikkat şeridi özet sayılarının üstündedir (Prensip 1).

**Mockupta olmayanlar (Prensip 8):**
- **Takvim sekmesi:** İlaçlar ekranının iskeleti. Başlık + tarih, gün gruplu zaman satırları (randevu, tetkik, rapor/kontrol tarihi), durum hapları. Üstte çember ekranındaki 7 günlük şerit ile gün seçimi.
- **Giriş / davet:** `background` zemin, tek beyaz kart, `title` başlık, alanlar, birincil tam genişlik buton. Davet edilen kişiye çember adı ve davet eden avatarı gösterilir.
- **İlaçlar sekmesi görünümleri:** Başlığın altında iki parçalı seçici: "Günlük program" (mockup 6, varsayılan) · "İlaçlar". Seçici `pill` yarıçaplı, seçili parça `primarySoft` zemin + `primaryText`. "İlaçlar" görünümü programdaki beyaz kartı kullanır: her ilaç bir satır; ad `body`, ne ilacı olduğu `meta`, "Kullanımı" etiketi + metin, saatler `time` renginde. Kritik ilaçta zil ikonu + "Kritik ilaç" metni (`dangerInk`); renk tek başına anlam taşımaz. Organizatör her satırın sağında `inkMuted` renkli kaldır ikonunu görür; dokununca onay penceresi açılır ("Vazgeç" · "Kaldır", kaldır `dangerInk`). Kaçırılan doz bandı iki görünümde de en üstte kalır.
- **Kaynak mesaj:** Görev detayındaki "Kaynak mesaj ⌄" satırı yerinde açılır ve AI ekranındaki mesaj balonunu gösterir. Ayrı ekran yoktur.

## Kapsam dışı

Karanlık mod · tablet ve yatay düzen · özel animasyon sistemi (Flutter varsayılan geçişleri yeterli) · çoklu dil · illüstrasyon üretimi (mockuptaki avatar illüstrasyonu tek varlık olarak kullanılır).
