# 3D: Física (Jolt), Camadas e Veículos

Padrões validados na documentação oficial do **Jolt Physics (padrão no Godot 4.6/4.7)** para evitar bugs silenciosos de `Area3D`, joints quebradas, veículos capotando e colisores fantasmas em pools.

---

## 1. Tabela Padrão de Camadas 3D

Defina os nomes das camadas em `project.godot` no dia 1 e centralize as constantes em código (`PhysicsLayers.WORLD_SOLID | PhysicsLayers.TERRAIN`) — nunca use números mágicos espalhados.

| Layer | Bitmask | Nome sugerido | O que entra aqui |
|---|---|---|---|
| 1 | `1` | `world_solid` | Paredes, construções, rochas, troncos, guarda-corpos |
| 2 | `2` | `terrain` | Relevo (`HeightMapShape3D`), estradas, pontes, pisos internos |
| 3 | `4` | `actors` | Jogador, NPCs, animais |
| 4 | `8` | `vehicles` | Carros, trailers, motorhomes |
| 5 | `16` | `camera_only` | Copas de árvore ou barreiras exclusivas de câmera |
| 6 | `32` | `props_low` | Bancos, fogueiras, caixas, cercas baixas |
| 7 | `64` | `interactables` | `Area3D` de interação (`monitorable = true`, sem bloqueio sólido) |

---

## 2. Armadilhas Oficiais do Jolt Physics (CRÍTICO!)

Essas diferenças oficiais entre Jolt e o antigo GodotPhysics derrubam agentes de IA desavisados:

1. **`Area3D` NÃO detecta `StaticBody3D` por padrão no Jolt!**
   - Também não detecta `RigidBody3D` congelado com `FREEZE_MODE_STATIC` nem `GridMap`.
   - **Exemplo real onde a IA cai:** colocar um `Area3D` no "fantasma" de uma barraca ou fogueira para testar se encosta em pedra/árvore/prédio estático — `get_overlapping_bodies()` **retorna vazio silenciosamente**!
   - **Solução recomendada (melhor performance):** use consulta localizada direta via `get_world_3d().direct_space_state.intersect_shape(query)` com `PhysicsShapeQueryParameters3D`. Só ligue `physics/jolt_physics_3d/simulation/areas_detect_static_bodies` globalmente se for indispensável (e filtre estritamente as máscaras para não degradar performance em terrenos grandes).
2. **Propriedades de *soft limits* em Joints são ignoradas pelo Jolt:**
   - Jolt ignora (e emite warning para) `bias`, `damping`, `softness`, `relaxation`, `restitution` e `erp` em `PinJoint3D`, `HingeJoint3D`, `SliderJoint3D`, `ConeTwistJoint3D` e `Generic6DOFJoint3D`. Deixe essas propriedades no padrão e controle amortecimento no próprio `RigidBody3D` (`angular_damp` / `linear_damp`) ou via forças em `_physics_process`.
3. **Normais/triângulos precisos em terrenos acidentados:**
   - Ative `physics/jolt_physics_3d/queries/enable_ray_cast_face_index = true` quando raycasts de rodas/personagem em heightmaps ou malhas côncavas precisarem de normais/índices de face consistentes.
4. **Collision Margins no Jolt:**
   - Diferente de outros motores, o Jolt **encolhe a forma internamente** antes de aplicar o raio convexo — ou seja, a margem arredonda cantos sem aumentar o tamanho físico real, escalando automaticamente via `collision_margin_fraction`. Não fique ajustando `margin` na mão sem necessidade.
5. **Escala em formas e corpos:** o Jolt suporta corretamente escala (inclusive não-uniforme) em shapes e rigid bodies, e `solver_priority` em joints apenas ordena a resolução sem multiplicar custo de CPU.
6. **3D Physics Interpolation:** ative `physics/common/physics_interpolation = true` para movimento suave em monitores 120–240 Hz; sempre chame `reset_physics_interpolation()` ao teleportar ou tirar entidades do pool.

---

## 3. Física de Veículos: `VehicleBody3D` vs. Custom Raycast Vehicle

Escolha conforme o papel do veículo no jogo:

| Tipo | Quando usar | Prós e cuidados |
|---|---|---|
| **`VehicleBody3D` + `VehicleWheel3D`** (no Jolt) | Protótipo rápido ou direção simples | No Jolt ficou muito mais estável que no GodotPhysics antigo, porém ainda limita ajuste fino de curvas de aderência e pode capotar se mal calibrado. |
| **Custom Raycast Vehicle** (`RigidBody3D` + 4 `RayCast3D`/`ShapeCast3D` aplicando mola/amortecedor $F = kx - cv$ via `apply_force_at_position()`) | **Recomendado** quando dirigir carro/trailer/motorhome é o coração do jogo (*cozy*, estrada de terra, sim-cade) | Controle absoluto sobre suspensão macia, aderência por `SurfaceMask` (asfalto/terra/lama), barra anti-rolagem e **zero capotamentos bizarros**. |
| **`AnimatableBody3D`** seguindo spline/estrada | Trânsito NPC em massa (dezenas de carros) | Muito leve em CPU. Nunca desligue colisão de um carro abandonado em movimento — continue freando com `move_and_collide()`. |

**Regras de estabilidade para carro/trailer/motorhome protagonista:**
- **Centro de massa baixo:** `center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM` com `center_of_mass.y` próximo ao eixo das rodas.
- **Freio de mão real em ladeira:** quando `speed <= 0.05 m/s` com freio de mão puxado/acampado, aplique travamento real (`freeze = true` com `FREEZE_MODE_KINEMATIC` ou freio alto nas 4 rodas) para o motorhome não escorregar enquanto o jogador acampa.
- **Reboque/Trailer engatado:** conecte no ponto do engate com `Generic6DOFJoint3D` usando limites angulares rígidos (ex.: *yaw* `±70°`, *pitch* `±20°`, *roll* `±15°`), mantendo as propriedades não suportadas pelo Jolt no padrão e amortecendo o balanço via `angular_damp` no trailer.

---

## 4. `CharacterBody3D`, Rampas, Pools e Verificação de Espaço

- **Cápsula padrão (`1 u = 1 m`):** raio `0.32–0.35 m`, altura `1.75 m`; `floor_max_angle = deg_to_rad(46.0)`, `floor_snap_length = 0.25`.
- **Rampas sem degrau:** acompanham a subdivisão real do chão (nunca ligam só dois extremos em linha reta sobre relevo curvo) e descem `0.10–0.15 m` abaixo do piso inferior.
- **Interação/Combate 3D:** valide sempre distância + diferença de altura (`|dy|`) + `raycast` em `world_solid`.
- **Pools sem colisores fantasmas:**
  ```gdscript
  func set_pooled(pooled: bool) -> void:
  	visible = not pooled
  	process_mode = Node.PROCESS_MODE_DISABLED if pooled else Node.PROCESS_MODE_INHERIT
  	collision_layer = 0 if pooled else _default_layer
  	collision_mask = 0 if pooled else _default_mask
  	if not pooled:
  		reset_physics_interpolation()
  	# Desligar também monitoring/monitorable de qualquer Area3D filha!
  ```
- **Checar espaço livre (estacionar / armar barraca):** use `direct_space_state.intersect_shape()` com `BoxShape3D` orientado pelo `Transform3D` exato + inclinação nos 4 cantos (`slope <= 0.15`) + `SurfaceMask` (nunca `Area3D` contra estáticos no Jolt nem raio esférico grosseiro!).

---

## 5. Como Validar

- `--drive-test`: reta, subida `10%`, curva fechada, freio de mão em ladeira (`deslocamento < 0.05 m` em `3 s`), engate/ré de trailer (se houver) e colisão contra parede sem atravessar nem capotar.
- `--pool-test`: ativa e devolve entidades ao pool, confirmando `0` hits em `intersect_shape` no ponto antigo.
