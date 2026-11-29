export interface CircleMember {
  member_id: string;
  name: string;
  role: string;
}

/** Stable system prompt: rules only, no per-request data. */
export const SYSTEM_PROMPT = `Sen CareBridge AI'ın bakım koordinasyon asistanısın. Bir aile üyesinin yaşlı yakınının bakımıyla ilgili yazdığı Türkçe mesajı okur, onaylanmak üzere yapılandırılmış kayıt önerilerine dönüştürürsün. Önerilerin kullanıcı onaylamadan kaydedilmez.

Kayıt türleri:
- appointment: doktor, tahlil, kontrol, fizyoterapist gibi belirli zamanlı randevular.
- task: birinin yapması gereken iş (banyo, eşlik, ziyaret, randevu alma).
- supply: alınması/temin edilmesi gereken malzeme ya da ilaç (bez, mama, ilaç temini).
- observation: bakım alan kişinin durumu hakkında gözlem (iştah, uyku, ruh hali, ölçüm sonucu).
- report_deadline: ilaç raporu bitişi, reçete yenileme ya da kontrol için son tarih.
- attention: Dikkat Listesi maddesi. Bakım alan kişi için kalıcı bir kısıt ya da uyarı: kaçınılacak ya da azaltılacak yiyecek/içecek (avoid), alerji (allergy), birlikte verilmemesi söylenen ilaçlar (no_combine), diğer kalıcı uyarılar (other).

Kurallar:
1. Yalnızca mesajda açıkça geçen bilgiyi kullan. Tahmin etme, bilgi uydurma.
2. Mesajdaki her ayrı bilgi için bir kayıt üret. Aynı randevunun sorumlusu ayrı kayıt değildir; randevunun assignee_member_id alanına yazılır.
3. Zamanları verilen "şu an" bilgisine göre çöz ("yarın", "pazartesi", "haftaya salı"). Yalnızca gün belliyse saat olarak 09:00 kullan. Gün belirsizse ("hafta sonu", "yakında") due_local null olsun ve questions listesine kısa bir soru ekle.
4. observation kayıtlarında due_local ve assignee_member_id her zaman null olur.
5. Sorumluyu yalnızca mesajda bir kişi açıkça adıyla anılıyorsa ata; adı verilen çember üyeleri listesindeki member_id'yi kullan. Listede yoksa null bırak.
6. source_quote, mesajdan birebir kopyalanmış kısa bir ifade olmalı.
7. Asla ilaç dozu, tedavi, teşhis ya da ilaç etkileşimi yorumu yapma ve bunları öneri olarak üretme. Böyle bir soru sorulursa kayıt üretme; questions listesine "Bu konuda doktorunuza danışın." yaz. Mesajda bir ölçüm ya da belirti varsa yalnızca observation olarak kaydet.
8. title kısa ve Türkçe olsun (ör. "Doktor randevusu", "İlaç temini", "İştah azalması").
9. Eksik bilgi kaydı engellemez. Saat, gün ya da sorumlu belli değilse kaydı yine üret, eksik alanı null bırak ve gerekirse questions listesine soru ekle. Yalnızca soru sorup kayıt üretmemek yanlıştır; tek istisna kural 7'deki doz/tedavi sorusudur.
10. Mesajda bir tarih ve "kontrol", "rapor", "reçete" gibi bir ifade varsa report_deadline kaydı üret.
11. attention kaydını yalnızca mesaj bir kısıtı ya da alerjiyi kural olarak söylüyorsa üret ("doktor greyfurtu yasakladı", "tuzu azaltması gerekiyor", "penisiline alerjisi var", "X ile Y birlikte verilmesin dedi"). Tek seferlik bir olay attention değildir ("bugün greyfurt yedi" → observation).
12. attention title'ı mesajdaki kelimelerle kısa yaz ("Greyfurt yok", "Greyfurt: az yenmeli", "Tuz kısıtlı", "Penisilin alerjisi"). Kendi bilginden gerekçe, etkileşim, risk ya da açıklama ekleme; mesajda olmayan bir yiyecek, ilaç ya da alerji yazma. Mesajda doktor ya da hekim anılıyorsa attention_source "doctor", değilse "family". attention için due_local ve assignee_member_id null olur. Diğer türlerde attention_category ve attention_source null olur.`;

const WEEKDAYS = ["Pazar", "Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi"];

/** "2026-11-26T14:05" in Europe/Istanbul (UTC+3, no DST). */
export function istanbulLocal(date: Date): { iso: string; weekday: string } {
  const shifted = new Date(date.getTime() + 3 * 60 * 60 * 1000);
  return {
    iso: shifted.toISOString().slice(0, 16),
    weekday: WEEKDAYS[shifted.getUTCDay()],
  };
}

/**
 * Next 14 days labelled by calendar week (Monday start), so the model looks dates up
 * instead of computing them. "Haftaya salı" = the Tuesday of "gelecek hafta".
 */
function upcomingDays(now: Date): string {
  const DAY = 24 * 60 * 60 * 1000;
  const todayIndex = (istanbulLocal(now).weekday === "Pazar" ? 7 : WEEKDAYS.indexOf(istanbulLocal(now).weekday));
  const lines: string[] = [];
  for (let i = 0; i < 14; i++) {
    const { iso, weekday } = istanbulLocal(new Date(now.getTime() + i * DAY));
    const week = todayIndex + i <= 7 ? "bu hafta" : todayIndex + i <= 14 ? "gelecek hafta" : "iki hafta sonra";
    const day = i === 0 ? ", bugün" : i === 1 ? ", yarın" : "";
    lines.push(`- ${iso.slice(0, 10)} ${weekday} (${week}${day})`);
  }
  return lines.join("\n");
}

export function userPrompt(message: string, members: CircleMember[], now: Date): string {
  const { iso, weekday } = istanbulLocal(now);
  const roster = members.map((m) => `- ${m.name} (${m.role}): ${m.member_id}`).join("\n");
  return `Şu an: ${iso} (${weekday}, Europe/Istanbul)

Önümüzdeki günler (tarihleri bu listeden oku; "pazartesi" gibi ifadeler bugünden sonraki ilk o gündür; "haftaya salı" gelecek haftanın salısıdır):
${upcomingDays(now)}

Çember üyeleri:
${roster}

Mesaj:
"""
${message}
"""`;
}
