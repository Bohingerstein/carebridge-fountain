# Git kuralları

- Commit mesajları İngilizce ve Conventional Commits biçiminde: `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`. Kapsam eklenebilir: `feat(handoff): …`.
- Commit öncesi `flutter analyze` sıfır uyarı vermeli.
- Commit öncesi `git status` ile kontrol et: `.env`, `supabase/.env`, anahtar ya da şifre içeren dosya sahnelenmemiş olmalı.
- `git add -A` ya da `git add .` kullanma. Dosyaları adıyla ekle.
- Push yalnızca ROADMAP'te ⬆ ile işaretli kapılarda yapılır. `--force` kullanma.
- Her commit bir ROADMAP bloğuna ya da tek bir düzeltmeye karşılık gelir. Birbirinden bağımsız değişiklikleri aynı commit'e koyma.
