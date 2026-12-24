# 2D: Colisão, Camadas, Input e UI Adaptável

Regras validadas no Godot 4.7 para evitar hitboxes desalinhadas, `y_sort` quebrado, itens "presos" no drag-and-drop e interfaces que estouram em telas diferentes.

---

## 1. Camadas de Renderização e `y_sort`

Nunca resolva profundidade chutando números arbitrários de `z_index` (`z_index = 999`). Use uma hierarquia limpa:

```text
BattleScene (Node2D)
├── GroundLayer (Node2D, z_index = -10)       # Chão, grid, tapetes, marcas no solo
├── DecalLayer (Node2D, z_index = -5)         # Sombras, áreas de aviso (telegraphs/AoE)
├── WorldSort (Node2D, y_sort_enabled = true) # Unidades, obstáculos, props (TODOS irmãos!)
├── AirborneLayer (Node2D, z_index = 10)      # Projéteis aéreos, golpes por cima
├── VfxLayer (Node2D, z_index = 20)           # Partículas, flashes, números de dano
├── HudLayer (CanvasLayer, layer = 10)        # HUD, cartas, hotbar, tooltips
└── ModalLayer (CanvasLayer, layer = 20)      # Modais/popups (acima de qualquer Sprite2D em UI!)
```

- `y_sort_enabled` ordena apenas **irmãos diretos** (ou subárvores onde os pais também têm `y_sort_enabled = true`) usando a origem `(0, 0)` do nó — por isso o pivô de unidades/props fica nos pés.
- **Armadilha (`Sprite2D` com `z_index > 0` vazando sobre modais):** se telas de UI embutem `Node2D`/`Sprite2D` (ex.: prévia ao vivo de personagem em cards), camadas com `z_index > 0` renderizam **acima** de um modal irmão no mesmo `CanvasLayer`. Sempre monte modais em um `ModalLayer` (`CanvasLayer`, `layer = 20`) separado.

---

## 2. Hitboxes, Hurtboxes e Camadas de Física 2D

Documente no `project.godot` e no `GEMINI.md` do jogo. Exemplo base:

| Layer 2D | Nome | Uso |
|---|---|---|
| 1 | `world` | Paredes e limites da arena |
| 2 | `ally_hurtbox` | Área que recebe dano (aliados) |
| 3 | `enemy_hurtbox` | Área que recebe dano (inimigos) |
| 4 | `ally_hitbox` | Projéteis/golpes aliados (`mask = 3`) |
| 5 | `enemy_hitbox` | Projéteis/golpes inimigos (`mask = 2`) |
| 6 | `interactable` | Cliques, hover, seleção no tabuleiro |

- **Anti-*tunneling* em projéteis rápidos:** se `velocidade * delta > raio_alvo`, faça query de segmento (`PhysicsRayQueryParameters2D` do ponto anterior ao atual) em vez de testar apenas a posição final.
- **Guarda `is_instance_valid(source)` em projéteis:** se o emissor puder morrer ou ser limpo enquanto o projétil ainda voa (troca de sala, limpeza de cadáveres), valide `is_instance_valid(source_body)` em toda callback de colisão, raycast anti-tunneling e AoE para evitar `SCRIPT ERROR: Previously freed`.
- **Armadilha crítica de `CharacterBody2D` em Top-Down 2D (`MOTION_MODE_GROUNDED`):** o `motion_mode` padrão do Godot 4 é `MOTION_MODE_GROUNDED` (plataforma com gravidade). Em jogos Top-Down, isso faz um `CharacterBody2D` tratar outro `CharacterBody2D` encostado abaixo dele como **plataforma móvel** (*moving-platform sticking*), grudando NPCs/cadáveres no jogador! **Regra obrigatória:** defina **`motion_mode = CharacterBody2D.MOTION_MODE_FLOATING`** em todo `CharacterBody2D` Top-Down 2D.
- **Colisão de entidades mortas (`DEAD`):** desativar apenas a `Hurtbox` não impede o corpo físico de travar o jogador. Ao morrer, zere imediatamente `collision_layer = 0`, restrinja `collision_mask = 1` (apenas paredes durante knockback residual), abaixe `z_index = -1` e pare de chamar `move_and_slide()` assim que a velocidade zerar; restaure `collision_layer`/`collision_mask`/`z_index` ao reviver.
- **Contenção de drivers automáticos em zonas delimitadas (treino/idle 2D):** se uma zona circular dispara ações com impulso físico (*backstep*, investidas), contenha o corpo suavemente no raio interno em `_physics_process` apenas enquanto o driver automático estiver ativo (zerando o componente radial externo da velocidade) e direcione saltos atravessando o centro da zona — garantindo liberação instantânea no mesmo frame ao receber input manual (`WASD`).

---

## 3. UI Escalável, `Control` Offset Transforms (4.7) e Tooltips

- **Containers primeiro, nunca pixel hardcoded:** use `MarginContainer`, `VBoxContainer`, `HBoxContainer`, `GridContainer`, `PanelContainer` + `size_flags`.
- **Animação de cartas/botões dentro de `Container` (Godot 4.7):**
  - Use **`Control` Offset Transforms (`offset_transform_enabled`)** para animar *hover*, salto, sacudida ou escala de cartas/botões **sem brigar com o layout do `Container`**!
  - *Atenção ao input:* confirme se o offset é apenas visual; quando houver escalas/rotações em controles arrastáveis, prefira calcular posições em espaço global (`get_global_mouse_position()`) se `at_position` local distorcer.
- **Textos seguros:** defina `autowrap_mode`, `custom_minimum_size` e teste descrições longas (3–4 linhas) em screenshot.
- **Tooltips inteligentes:** sempre em `CanvasLayer` superior com `mouse_filter = MOUSE_FILTER_IGNORE` (evita piscar ao tocar o cursor) e *clamp* dentro de `get_viewport_rect()` para nunca cortar nas bordas da tela.
- **Feedback honesto de progressão longa (barras por nível e texto flutuante):** para maestrias/skills de `1→100`, prefira barras de progresso fracionário até o próximo nível (`0..1`, `Nv.X (Y%)` usando `floorf` para nunca exibir `Nv.1 (100%)`) em vez de barras `0..100` quase vazias no início; em textos flutuantes periódicos, só zere o acumulador de ganho quando o valor atingir o limiar e for realmente exibido.

---

## 4. Drag-and-Drop Nativo sem Bugs (Armadilha do Drag Cancelado!)

Use o ciclo nativo do `Control`: `_get_drag_data(at_position)` → `_can_drop_data(at_position, data)` → `_drop_data(at_position, data)`.

- **Preview centralizado no clique:** no `_get_drag_data`, crie um `Control` wrapper com o ícone filho em `icon.position = -at_position` e passe para `set_drag_preview(wrapper)`.
- **Armadilha clássica (Drop Cancelado):** se o jogador soltar o item no vazio (onde `_can_drop_data` retorna `false`), **`_drop_data` NUNCA é chamado** — deixando o card/slot original travado meio transparente ou invisível!
- **Solução oficial validada (`NOTIFICATION_DRAG_BEGIN` + `NOTIFICATION_DRAG_END`):**
  ```gdscript
  var _cached_drag: Variant = null

  func _notification(what: int) -> void:
  	match what:
  		NOTIFICATION_DRAG_BEGIN:
  			# Cacheie aqui: no DRAG_END o viewport já pode ter limpo os dados!
  			_cached_drag = get_viewport().gui_get_drag_data()
  		NOTIFICATION_DRAG_END:
  			if not get_viewport().gui_is_drag_successful():
  				_on_drag_canceled(_cached_drag)
  			modulate.a = 1.0
  			_cached_drag = null
  ```
- **Isolamento de input:** `_gui_input()` para UI e `_unhandled_input()` para o tabuleiro/mundo, garantindo que clicar num botão da HUD nunca atravesse para o jogo atrás.

---

## 5. Como Validar

- `--ui-test --shots=PASTA`: testa abertura de loja/inventário/tooltips nos 4 cantos da tela, drag-and-drop válido **e** drag cancelado (conferindo restauração visual e de dados), checa que nenhum `Control` importante saiu da viewport e salva capturas em `1280×720` e `1920×1080`.
