# 2D: Colisão, Camadas, Input e UI Adaptável

Regras para eliminar os erros mais comuns da IA em jogos 2D: hitboxes desalinhadas, ordem de desenho quebrada e interfaces que cortam texto ou fogem da tela.

---

## 1. Camadas de Renderização e `y_sort`

Nunca resolva ordem de desenho chutando números aleatórios de `z_index` (`z_index = 99`, `z_index = 1000`). Organize a hierarquia de forma determinística:

```text
BattleScene (Node2D)
├── GroundLayer (Node2D, z_index = -10)       # Chão, grid, tapetes, marcas no solo
├── DecalLayer (Node2D, z_index = -5)         # Sombras, áreas de aviso (telegraphs/AoE)
├── WorldSort (Node2D, y_sort_enabled = true) # Unidades, obstáculos, props (TODOS irmãos!)
├── AirborneLayer (Node2D, z_index = 10)      # Projéteis aéreos, golpes por cima
├── VfxLayer (Node2D, z_index = 20)           # Partículas, flashes, números de dano
└── HudLayer (CanvasLayer, layer = 10)        # HUD, cartas, loja, tooltips, modais
```

**Regras críticas do `y_sort_enabled`:**
- O `y_sort` só ordena corretamente **irmãos diretos** (ou subárvores onde os pais também têm `y_sort_enabled = true`).
- O ponto de ordenação é a origem `(0, 0)` do nó — por isso o pivô de toda unidade/prop **precisa estar nos pés**.

---

## 2. Hitboxes, Hurtboxes e Camadas de Física 2D

Defina os nomes das camadas em `project.godot` desde o começo e documente no `GEMINI.md` do jogo. Exemplo base:

| Layer 2D | Nome | Uso |
|---|---|---|
| 1 | `world` | Paredes e limites da arena |
| 2 | `ally_hurtbox` | Área que recebe dano (aliados) |
| 3 | `enemy_hurtbox` | Área que recebe dano (inimigos) |
| 4 | `ally_hitbox` | Projéteis/golpes aliados (`mask = 3`) |
| 5 | `enemy_hitbox` | Projéteis/golpes inimigos (`mask = 2`) |
| 6 | `interactable` | Cliques, hover, arrastar/soltar no tabuleiro |

**Armadilhas comuns:**
- **Projétil rápido atravessando alvo (*tunneling*):** se `velocidade * delta > raio_alvo`, use `PhysicsRayQueryParameters2D` (segmento do ponto anterior até o próximo) em vez de só checar sobreposição no ponto final.
- **Alinhamento hitbox vs. sprite:** em testes visuais de debug, desenhe opcionalmente o contorno das hitboxes para confirmar que casam com a arte.

---

## 3. UI Escalável, Tooltips e Drag-and-Drop

Em jogos táticos/roguelike, metade da experiência é UI (loja, inventário, ficha de herói, sinergias, tooltips).

- **Use `Container` e âncoras, nunca coordenadas absolutas:** `MarginContainer`, `VBoxContainer`, `HBoxContainer`, `GridContainer`, `PanelContainer` + `size_flags_horizontal/vertical`.
- **Texto que não estoura nem quebra feio:** configure `autowrap_mode`, `custom_minimum_size` e `clip_text` onde aplicável; teste com textos longos (nomes grandes, descrições de habilidades com 3–4 linhas) e valide em screenshot.
- **Tooltips inteligentes:**
  - Sempre vivem em uma camada superior (`CanvasLayer` dedicado, `mouse_filter = MOUSE_FILTER_IGNORE` para não piscarem ao encostar no cursor!).
  - Sempre faça *clamp* da posição do tooltip dentro de `get_viewport_rect()` — se o item estiver na borda direita/inferior da tela, o tooltip vira para a esquerda/cima automaticamente.
- **Drag-and-drop robusto (formação de equipe / equipar itens):**
  - Mantenha máquina de estados explícita (`IDLE → DRAGGING → DROP/CANCEL`).
  - Destaque slots válidos ao arrastar; cancelar (botão direito, `Esc` ou soltar fora) sempre restaura o estado anterior sem duplicar nem apagar item/unidade.
- **Isolamento de Input:**
  - Use `_unhandled_input()` para atalhos de gameplay e `_gui_input()` para UI, garantindo que clicar num botão da HUD nunca dispare clique no tabuleiro atrás dele.
  - Respeite uma trava central quando algum campo de texto ou modal estiver aberto.

---

## 4. Como Validar

- Teste automatizado `--ui-test --shots=PASTA`: abre loja/inventário/tooltip nas 4 bordas da tela, testa arrastar/soltar (válido e cancelado), verifica se nenhum `Control` importante ficou fora da viewport e gera fotos em `1280×720` e `1920×1080` para inspeção visual.
