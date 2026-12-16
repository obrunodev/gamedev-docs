# Lições Aprendidas — Cozy Nomad (Fase 1)

Post-mortem do marco da Fase 1 (**Issues `#1`–`#17`**, *Camping Recanto do Pinhal*), o primeiro jogo 3D (*cozy-survival*, Godot 4.7, Forward Plus, Jolt Physics) desenvolvido do zero aplicando as regras consolidadas em `gamedev-docs`.

---

## 1. Comparativo: Cidade Livre vs. Cozy Nomad

| Métrica / Aspecto | Cidade Livre | Cozy Nomad (após `#17`) |
|---|---|---|
| Maior script `.gd` | **4.737 linhas** (`urban_blocks.gd`) | **595 linhas** (`player_controller.gd`) |
| Scripts acima de 600 linhas | Vários (2.000–4.700 linhas) | **0 / 134 scripts** (34.697 linhas no total) |
| Terreno & vegetação | Cortes no heightmap + grama vazando | `SurfaceMask` em RAM + `MultiMesh` (`0` vazamento) |
| Validação automatizada | ~20 modos adicionados após bugs | **15 modos** desde a Issue `#1` (`Testar.ps1 todos`) |
| Áudio em camadas | Soluções manuais | `AudioStreamSynchronized` + `LowPassFilter` em abrigo |
| Contexto / execução IA | Sessões longas acumuladas | **1 conversa limpa por issue** (via conversa coordenadora) |

---

## 2. O Que Deu Muito Certo (Promovido a Padrão)

1. **Orquestração "1 conversa coordenadora + 1 conversa por issue":**
   - As issues `#11`–`#17` (previsão/agenda/diário, VibeTube 2.0, fauna/noite mágica, coleta/cozinha/bicos, pesca, campistas/mascote e cantinho/tripé/avatar) foram planejadas em grafo de dependências e executadas em conversas separadas, partindo sempre da `main` limpa com branch dedicada (`feat/*`).
   - Resultado: zero mistura de escopo e zero *context rot* acumulado entre features grandes.
2. **Injetar contagem de linhas no prompt inicial:**
   - Antes de abrir cada issue, conferir `git show --stat` e a contagem atual de linhas dos arquivos críticos (`game_session.gd` em `595`, `bicycle_controller.gd` em `590`, `player_avatar_rig.gd` em `588`) levou o agente a extrair helpers **proativamente** antes de estourar o teto de 600 linhas.
3. **Padrões de extração que mantiveram `0` monolitos:**
   - Separar `*Meshes`, `*AudioBank`, `*PoseHelper` e `*PersistenceHelper` (`session_persistence_helper.gd` manteve `game_session.gd` enxuto mesmo com 17 issues).
   - **Catálogo declarativo (`CampPropCatalog`)** em vez de cadeias `if kind == ...`.
   - **UI coordenadora + painéis irmãos (`*Panel` / `*Modal`)** em `vibetube_ui.gd` + 5 subpainéis.
   - **Submódulos `*_checks.gd`** quando uma suíte de teste em `scripts/tools/` encostou em `~550` linhas (`wardrobe_drive_checks.gd`, `tripod_economy_checks.gd`).
4. **Lógica pura em `RefCounted` com `RNG` injetável:**
   - `WeatherForecast`, `CampingSchedule`, `NomadJournal`, `VibeTubeSimulator`, `VibeTubeTrends`, `VibeTubeComments`, `CookingBuffs`, `FishingSystem` e `VisitorSchedule` rodaram em segundos no modo headless, com determinismo por seed e zero dependência de `SceneTree`.
5. **Reaproveitamento de infraestrutura e barramentos:**
   - `RelaxSpot` nasceu na `#13` (bancos/redário/mirante) com `occupant: Node`, foi reutilizado pelos NPCs visitantes na `#16` (reservando sempre 1 banco livre) e pela Cadeira Dobrável na `#17`.
   - O Rádio Portátil 3D (`#17`) foi roteado no barramento `Ambience`, herdando automaticamente o `AudioEffectLowPassFilter` abafado dentro da barraca sem código extra.
   - Partículas noturnas (vagalumes, estrelas, fagulhas) usaram apenas material `UNSHADED` emissivo (zero `OmniLight3D`), preservando FPS no `--bench`.
6. **Save leve e seguro em estados transitórios:**
   - Thumbnails reais (`256×144` JPG) foram salvos em `user://thumbnails/` com política **LRU**, gravando apenas o caminho no JSON (zero `base64` no `save.json`).
   - Salvar durante estados transitórios (sentado, pescando, tripé) sempre serializa como `"ON_FOOT"` na âncora segura de saída (`ExitAnchor`).
7. **Inspeção visual (`--shots`) pegou bugs de UI reais:**
   - Sobreposição de painel com o HUD superior (`WardrobeUI`), barras de rolagem horizontais indesejadas (`VillageUI`, `CampUI`) e confirmação de ausência de *clipping* em 1ª pessoa vestindo chapéu + capa de chuva foram todos verificados e corrigidos pelos PNGs.

---

## 3. Atritos Encontrados (e Como Foram Resolvidos)

1. **`Dictionary[String, Variant]` vs. `.duplicate(true)` no Godot 4.7:**
   - Atribuir um `Dictionary` não tipado (`raw.duplicate(true)`) a `Dictionary[String, Variant]` gerou `SCRIPT ERROR: Trying to assign a dictionary of type "Dictionary" to a variable of type "Dictionary[String, Nil]"` em `save_system.gd`. Resolvido declarando `var out: Dictionary[String, Variant] = {}` e copiando chave a chave (documentado em [core/godot-4-7-e-gdscript.md](../core/godot-4-7-e-gdscript.md)).
2. **Chamada direta de `godot` fora do `PATH` e falta de fail-fast no `Testar.ps1`:**
   - Com Godot instalado via WinGet, `godot --headless --editor --import` falhava direto no shell, mesmo com `Testar.ps1` já encontrando o binário. Além disso, quando `rapido` ou `ferramentas` falhava com erro de parse, o loop continuava rodando todos os outros modos. Resolvido adicionando `-Importar` e *fail-fast* em [templates/Testar.ps1](../templates/Testar.ps1).
3. **Guardas `headless` em GPU/input/SFX de UI:**
   - Foram necessários 22 pontos com `DisplayServer.get_name() != "headless"` (captura de viewport para thumbnail, `Input.mouse_mode`, `Input.is_mouse_button_pressed()`, SFX curtos em UI) para manter os testes headless 100% livres de erro.
4. **PowerShell 5.1 (UTF-8 e globs):**
   - `gh issue create` precisou de `--body-file` e `Invoke-RestMethod` precisou de `[System.Text.Encoding]::UTF8.GetBytes($json)` para não corromper acentos. `Get-ChildItem -Filter` falhou com múltiplos padrões (`*.gd,*.tscn`) — o correto é `-Include` com `-Recurse`.
5. **Issue mergeada sem `Closes #N`:**
   - A Issue `#10` foi mergeada (`dbb481e`), mas permaneceu aberta porque faltou `Closes #10` na mensagem. Passou a ser padrão incluir `Closes #N` tanto no commit final quanto no merge `--no-ff`.
