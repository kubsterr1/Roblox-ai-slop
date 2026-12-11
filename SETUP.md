# Instalacja krok po kroku (Windows)

Robisz to raz. Zajmie ok. 30–45 minut. Wersje sprawdzone 11.12.2026.

## 1. Roblox Studio
1. Wejdź na https://create.roblox.com i zaloguj się kontem Roblox.
2. Kliknij **Start Creating** / **Download Studio** i zainstaluj.
3. Otwórz Studio, utwórz nowe miejsce z szablonu **Baseplate**.

## 2. Git
1. Pobierz z https://git-scm.com/download/win i zainstaluj (domyślne opcje są OK).
2. Otwórz **PowerShell** i ustaw swoje dane:
   ```powershell
   git config --global user.name "Kuba"
   git config --global user.email "twoj@email"
   ```

## 3. Visual Studio Code
1. Pobierz z https://code.visualstudio.com i zainstaluj. Zaznacz opcję **Add "Open with Code"**.
2. Sklonuj repo (w PowerShell):
   ```powershell
   cd $HOME\Documents
   git clone https://github.com/kubsterr1/Roblox-ai-slop.git
   cd Roblox-ai-slop
   code .
   ```
   Przy pierwszym pushu Git poprosi o zalogowanie do GitHuba w przeglądarce.
3. VS Code pokaże okienko **"Do you want to install the recommended extensions?"** → kliknij **Install**. Dostaniesz: Luau LSP (podpowiedzi kodu), StyLua (formatowanie), Selene (wykrywanie błędów), Rojo i Claude Code.

## 4. Rokit (instaluje Rojo, Selene i StyLua jednym poleceniem)
1. Wejdź na https://github.com/rojo-rbx/rokit/releases, pobierz z najnowszej wersji (1.2.0) plik `rokit-...-windows-x86_64.zip`.
2. Rozpakuj i **kliknij dwa razy `rokit.exe`**. Zainstaluje się sam.
3. Zamknij i otwórz ponownie PowerShell / VS Code (żeby odświeżyć PATH).
4. W folderze projektu (terminal w VS Code: `` Ctrl+` ``):
   ```powershell
   rokit install
   ```
   Na pytanie o zaufanie narzędziom odpowiedz **y**. Sprawdź: `rojo --version` powinno pokazać `Rojo 7.7.1`.

## 5. Plugin Rojo w Studio
1. Zamknij Studio.
2. W terminalu:
   ```powershell
   rojo plugin install
   ```
3. Otwórz Studio. W zakładce **Plugins** pojawi się przycisk **Rojo**.

## 6. Połączenie VS Code ↔ Studio
1. W terminalu VS Code:
   ```powershell
   rojo serve
   ```
   (zostaw to okno włączone)
2. W Studio otwórz swoje miejsce → **Plugins → Rojo → Connect**.
3. Kliknij **Play**. W **Output** (View → Output) zobaczysz:
   `[Server] Roblox Game v0.0.1 uruchomiony` i `[Client] Cześć ...!`
4. Od teraz edytujesz kod w VS Code, a Studio aktualizuje się samo po zapisaniu pliku.

> Mapę, modele i UI budujesz w Studio. Zapisuj miejsce przez **File → Publish to Roblox** (to Twoja kopia zapasowa świata). Kod jest w GitHubie.

## 7. (Opcjonalnie, polecam) Claude połączony ze Studio (MCP)
Dzięki temu Claude może sam podglądać i zmieniać Twoje miejsce w Studio i uruchamiać testy.
1. Zainstaluj **Claude Desktop** (https://claude.ai/download) i/lub Claude Code.
2. W Studio: **Assistant → … → Manage MCP Servers** → włącz **Enable Studio as MCP server**.
3. W tym samym oknie rozwiń **Quick connect** i włącz **Claude Desktop** lub **Claude Code**.
   Jeśli ich nie widać, zainstaluj klienta i uruchom Studio ponownie.
4. Uruchom ponownie Studio i Claude. Zielona kropka w **Manage MCP Servers** = połączone.

Gdyby Quick connect nie działał, w Claude Code wpisz:
```powershell
claude mcp add Roblox_Studio -- cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat
```
Uwaga: podłączony klient może zmieniać każde miejsce, które otworzysz w Studio. Podłączaj tylko Claude.

Źródło: https://create.roblox.com/docs/studio/mcp

## Codzienna praca (ściąga)
```powershell
rojo serve          # start synchronizacji, potem Connect w Studio
stylua src          # sformatuj kod (VS Code robi to przy zapisie)
selene src          # znajdź błędy
git add -A; git commit -m "Co zrobiłem"; git push
```

## Problemy
- **`rojo` nie jest rozpoznawane** → zamknij i otwórz terminal / VS Code; jeśli dalej nie, uruchom ponownie komputer.
- **Rojo Connect nie działa** → sprawdź, czy `rojo serve` dalej działa i pokazuje port 34872.
- **Skrypty się dublują** → w Studio nie twórz ręcznie skryptów w `ServerScriptService.Server`, `StarterPlayerScripts.Client` ani `ReplicatedStorage.Shared`; tymi folderami zarządza Rojo.
