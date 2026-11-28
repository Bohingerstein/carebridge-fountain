---
paths:
  - "*.md"
  - "docs/**"
---

# Doküman kuralları

- `MEMORY.md` yalnızca eklenir. Günlükte ve karar defterinde eski satırı silme ya da değiştirme. Değişen karar için yeni satır yaz: "↻ #N'yi değiştirir".
- Yeni bir karar alındığı anda `MEMORY.md` karar defterine gerekçesiyle eklenir. İş bitince değil, karar anında.
- Her ROADMAP bloğu bittiğinde: `ROADMAP.md` İlerleme tablosu, `MEMORY.md` yol günlüğü ve "Sıradaki adım" bölümü güncellenir.
- Kapsam değişirse önce `docs/intent/mvp.md`, sonra `TRD.md` güncellenir. Görünüm değişirse `DESIGN.md` güncellenir. Kodu dokümandan önce değiştirme.
- `docs/intent/mvp.md` bir sayfayı geçmez.
- Dokümanlar Türkçe yazılır. Kod, dosya ve tablo adları İngilizce kalır.
