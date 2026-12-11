# CLAUDE.md

Roblox game, solo dev (Kuba, beginner). Reply to Kuba in Polish, short and concrete. Code comments may be Polish; identifiers in English.

## Stack
- Luau, synced into Roblox Studio with Rojo 7 (`default.project.json`). Tools pinned in `rokit.toml` (rojo, selene, stylua).
- Studio is the runtime: the filesystem holds code only. Maps, models, UI layouts and assets live in the Studio place file (published to Roblox), not in git.
- Optional: Roblox Studio MCP server (Studio > Assistant > Manage MCP Servers). When connected, use it to inspect/edit the open place and run playtests instead of asking Kuba to copy things by hand.

## Layout (Rojo mapping)
| Folder | In Studio | Runs on |
|---|---|---|
| `src/server/` | ServerScriptService.Server | server |
| `src/client/` | StarterPlayer.StarterPlayerScripts.Client | each player |
| `src/shared/` | ReplicatedStorage.Shared | both (ModuleScripts) |

File suffixes: `*.server.luau` = Script, `*.client.luau` = LocalScript, `*.luau` = ModuleScript. `init.*.luau` makes the folder itself that script.

## Conventions
- `--!strict` at the top of every file. Use `game:GetService(...)`, never `game.Workspace` style.
- One feature = one ModuleScript returning a table; entry scripts (`init.server.luau`, `init.client.luau`) only require and start modules.
- Server is authoritative: currency, inventory, damage, rewards are decided on the server. Client only sends requests via RemoteEvents/RemoteFunctions and the server validates every argument (type, range, cooldown, distance).
- Remotes are created by the server in `ReplicatedStorage.Remotes` (folder), named in PascalCase.
- Tunable numbers go in `src/shared/Config.luau`.
- Data saving: DataStoreService wrapped in pcall, with retries and session locking (or ProfileStore if added later). Never save on every change; save on leave + autosave.
- Use `task.wait/spawn/delay`, not legacy `wait/spawn/delay`.
- Follow Roblox Community Standards and monetization rules (no paid random items without shown odds, etc).

## Checks (run before committing)
```
stylua src
selene src
rojo build -o build/test.rbxl
```
`selene` needs internet the first time to download the Roblox API definitions.

## Token-saving rules for Claude
- Don't re-read files you already have; read only the module you change.
- Prefer small focused modules over big files.
- Game design notes live in the project memory/concept doc, not in this repo.
