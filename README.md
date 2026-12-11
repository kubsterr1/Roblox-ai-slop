# Roblox Game

Gra na Robloxa pisana w Luau. Kod jest tutaj, a Rojo synchronizuje go z Roblox Studio.

- **Instalacja:** [SETUP.md](SETUP.md)
- **Zasady dla Claude:** [CLAUDE.md](CLAUDE.md)

## Plan działania
1. **Środowisko** (ten PR): Studio, Git, VS Code, Rokit, Rojo, opcjonalnie Claude ↔ Studio (MCP). Cel: widzisz `[Server] ... uruchomiony` w Output.
2. **Wybór gatunku:** horror z historią (Lanternfall) albo clicker „steal a…”. Jedna decyzja, potem się jej trzymamy.
3. **Szary prototyp (1–2 tyg.):** sama pętla rozgrywki na klockach, bez grafiki. Pytanie: czy to jest fajne przez 5 minut?
4. **MVP (4–6 tyg.):** zapis danych graczy, waluta, ulepszenia, pierwsza mapa, proste UI, dźwięki.
5. **Testy:** Studio → Test → kilku graczy lokalnie, potem znajomi na prywatnym serwerze. Zbieramy uwagi.
6. **Publikacja:** ikona, miniatury, opis, ustawienia (ankieta wiekowa, ceny), wydanie jako publiczne.
7. **Po premierze:** analityka w Creator Hub, aktualizacje co 1–2 tygodnie, eventy.

## Struktura
```
src/server/   -> ServerScriptService.Server       (logika serwera)
src/client/   -> StarterPlayerScripts.Client      (logika gracza, UI)
src/shared/   -> ReplicatedStorage.Shared         (wspólne moduły, Config)
```
