# 3D: Física (Jolt), Camadas e Veículos

Padrões para evitar carros enroscados em degraus, trailers capotando, colisores fantasmas em pools e física instável no Godot 4.7.

---

## 1. Motor e Tabela Padrão de Camadas 3D

Use **Jolt Physics** em `project.godot` (`3d/physics_engine="Jolt Physics"`). Defina os nomes das camadas no dia 1 e documente no `GEMINI.md` do jogo:

| Layer | Bitmask | Nome sugerido | O que entra aqui |
|---|---|---|---|
| 1 | `1` | `world_solid` | Paredes, construções, rochas, troncos, guarda-corpos |
| 2 | `2` | `terrain` | Relevo (`HeightMapShape3D`), estradas, pontes, pisos internos |
| 3 | `4` | `actors` | Jogador, NPCs, animais |
| 4 | `8` | `vehicles` | Carros, trailers, motorhomes |
| 5 | `16` | `camera_only` | Copas de árvore ou barreiras exclusivas de câmera |
| 6 | `32` | `props_low` | Bancos, fogueiras, caixas, cercas baixas |
| 7 | `64` | `interactables` | `Area3D` de interação (`monitorable = true`, nunca bloqueio sólido) |

- **Proibido usar números mágicos** espalhados nos scripts (`collision_mask = 5`). Centralize constantes em um único módulo (ex.: `PhysicsLayers.WORLD_SOLID | PhysicsLayers.TERRAIN`).

---

## 2. Escolha Consciente de Física de Veículo

Não existe um único modelo de carro ideal — escolha conforme o papel do veículo no jogo:

### A. Veículo Protagonista (ex.: dirigir carro, trailer ou motorhome no jogo cozy)
Quando **dirigir e estacionar é parte central da experiência**:
- Use **física real unificada** no Jolt: `VehicleBody3D` bem calibrado ou `RigidBody3D` com suspensão por 4 raycasts, colidindo de verdade com `terrain | world_solid | props_low`.
- **Regras de estabilidade obrigatórias:**
  - **Centro de massa baixo:** `center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM` com `center_of_mass.y` próximo ao eixo das rodas (evita capotar em curvas suaves!).
  - **Amortecimento (damping) controlado** na suspensão e `angular_damp` leve para não ficar quicando infinitamente em estrada de terra.
  - **Freio de mão real:** ao estacionar em ladeira, aplique travamento real (`freeze = true` quando velocidade `<= 0.05 m/s` e freio de mão puxado, ou freio forte nas 4 rodas) para o motorhome não escorregar sozinho enquanto o jogador acampa!
  - **Reboque/Trailer engatado:** use junta física com limites angulares explícitos (`Generic6DOFJoint3D` no ponto do engate com limite de *yaw* ~`65°–75°`, *pitch* ~`20°`, *roll* ~`15°` e leve amortecimento angular) para evitar *jackknife* descontrolado ou explosão de física ao dar ré.

### B. Trânsito NPC em Massa (dezenas de carros)
- `AnimatableBody3D` seguindo rede viária + `height_at()` é válido para economizar CPU.
- **Armadilha (lição do *Cidade Livre*):** se o jogador puder sair de um carro em movimento, **nunca** desligue a colisão enquanto ainda houver velocidade; continue freando com `move_and_collide()` até parar completamente.

---

## 3. Personagem (`CharacterBody3D`), Rampas e Degraus

- **Escala da cápsula:** raio `0.32–0.35 m`, altura `1.75 m` (compatível com escala real `1 u = 1 m`).
- **Configuração base:** `floor_max_angle = deg_to_rad(46.0)`, `floor_snap_length = 0.25`, `wall_min_slide_angle = deg_to_rad(15.0)`.
- **Rampas e degraus sem enroscar:**
  - Qualquer rampa (acesso de ponte, entrada de acampamento, escada de trailer) precisa acompanhar a subdivisão real do chão (nunca ligar apenas dois extremos em linha reta sobre um terreno curvo).
  - Estenda a base da rampa `0.10–0.15 m` abaixo da superfície do piso inferior para eliminar qualquer beirada/degrau invisível.
- **Combate e Interação em 3D:** nunca valide só distância 2D/3D — sempre valide **diferença de altura (`|dy|`)** e **linha de visão (`raycast` em `world_solid`)** para não interagir nem acertar através de paredes ou pontes acima/abaixo.

---

## 4. Pools Seguros e Verificação de Espaço Livre

- **Zero colisores fantasmas em pools:** toda entidade reaproveitável implementa um método único `set_pooled(pooled: bool)`:
  ```gdscript
  func set_pooled(pooled: bool) -> void:
      visible = not pooled
      process_mode = Node.PROCESS_MODE_DISABLED if pooled else Node.PROCESS_MODE_INHERIT
      collision_layer = 0 if pooled else _default_layer
      collision_mask = 0 if pooled else _default_mask
      # Também desligar monitoring/monitorable de qualquer Area3D filha!
  ```
- **Checar se cabe estacionar / montar barraca / spawnar objeto:**
  - **NUNCA** use apenas um raio esférico aproximado (bloqueia vagas vizinhas ou aceita lugares atravessando parede).
  - Use `PhysicsShapeQueryParameters3D` com `BoxShape3D` orientado pelo `Transform3D` exato do objeto **+** verificação de inclinação máxima do terreno nos 4 cantos (`slope <= 0.15`) **+** consulta à `SurfaceMask`.

---

## 5. Como Validar

- `--drive-test`: dirige em reta, subida de `10%`, curva fechada, freio de mão em ladeira (confere deslocamento `< 0.05 m` após `3 s`), engate/desengate de trailer (se houver) e colisão contra parede (sem atravessar nem capotar).
- `--pool-test`: ativa e devolve entidades ao pool, executando shape query no local antigo para garantir `0` colisões fantasmas.
