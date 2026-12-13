# 2D: Arte, Animações, VFX e Câmera

Regras validadas na documentação oficial do Godot 4 para manter alta qualidade visual 2D (sprites elaborados, shaders, partículas e fluidez) sem quebrar alinhamento, batching ou desempenho.

---

## 1. Contrato Obrigatório de Sprites e Hierarquia Visual

Defina no `GEMINI.md` do jogo desde o dia 1:
- **Pivô padronizado:**
  - Personagens/unidades: **centro-inferior (pés)** em `(0, 0)` local do `Node2D`. Faz `y_sort`, sombra no chão, barras de vida e *squash & stretch* funcionarem sem offsets mágicos.
  - Projéteis: centro geométrico em `(0, 0)`, apontando originalmente para `+X` (`rotation = 0`).
- **Nomenclatura padrão de animações (`StringName`):** `&"idle"`, `&"move"`, `&"attack_windup"`, `&"attack"`, `&"cast"`, `&"hit"`, `&"death"`.
- **Filtro de textura:**
  - *Pixel art:* `CanvasItem.TEXTURE_FILTER_NEAREST` + `snap_2d_transforms_to_pixel = true`.
  - *Arte ilustrada / HD / vetorial:* `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` com escala consistente (evite sprites em `0.15x` ou `4x`).
- **Nó visual filho separado do nó raiz** (nunca dê `scale` ou `flip_h` no nó raiz que segura HUD/hitboxes!):
  ```text
  UnitRoot (Node2D — posição lógica no mundo)
  ├── Shadow (Sprite2D — elipse suave sob os pés)
  ├── VisualPivot (Node2D — squash/stretch, flip, recuo)
  │   └── BodySprite / AnimatedSprite2D / CanvasGroup (se multi-peças)
  ├── VfxAnchor (Marker2D — peito/centro para impactos e auras)
  ├── WeaponAnchor (Marker2D — origem de projéteis)
  └── OverheadUI (Node2D/Control — barra de HP/mana/status)
  ```

---

## 2. Shaders 2D: `instance uniform` e `CanvasGroup`

- **Armadilha do Material Compartilhado:** chamar `material.set_shader_parameter()` num `ShaderMaterial` compartilhado faz **todas** as unidades piscarem em branco juntas!
- **Solução oficial no Godot 4 (`instance uniform` em `canvas_item`):** suportado nativamente em 2D! Mantém batching e evita duplicar materiais:
  ```glsl
  shader_type canvas_item;
  instance uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

  void fragment() {
      vec4 tex = texture(TEXTURE, UV);
      COLOR = vec4(mix(tex.rgb, vec3(1.0), flash_amount), tex.a);
  }
  ```
  ```gdscript
  # Altera apenas ESTA unidade sem afetar as demais
  sprite.set_instance_shader_parameter(&"flash_amount", 1.0)
  ```
- **Personagens compostos (múltiplas peças/equipamentos/Skeleton2D) — `CanvasGroup`:**
  - Quando uma unidade tem corpo + armadura + arma como sprites separados, aplicar opacidade ou *outline* em cada sprite gera costuras visíveis nas sobreposições.
  - Agrupe as peças sob um **`CanvasGroup`** para renderizá-las como uma única textura antes do shader de *outline*/dissolve/fade.
  - **Cuidado de performance:** cada `CanvasGroup` usa um buffer intermediário e quebra o *2D batching* — use apenas onde realmente há multi-peças com shader unificado, nunca em dezenas de props simples.

---

## 3. Partículas, Batching, *Juice* e Interpolação 2D

- **2D Batching automático:** o Godot 4 agrupa desenhos sequenciais que compartilham textura e material. Evite alternar materiais/shaders diferentes desnecessariamente entre irmãos no mesmo nível.
- **`GPUParticles2D` vs. `CPUParticles2D`:**
  - `GPUParticles2D` é o padrão recomendado para efeitos pesados (magias, fogo, auras, chuva), sempre com `one_shot = true` + pool ou limpeza via sinal `finished`.
  - **Nota de interpolação:** com **2D Physics Interpolation** ligada (`physics/common/physics_interpolation = true`), corpos e nós em `_physics_process` ficam lisos em monitores 120–240 Hz, mas `GPUParticles2D` não recebe a mesma interpolação de física de `CPUParticles2D`. Para rastro acoplado a corpo físico em alta taxa, avalie `CPUParticles2D` ou atualização em `_process`.
  - **Ao reutilizar um nó do pool ou teleportar:** chame `reset_physics_interpolation()`.
- **Legibilidade em batalhas intensas:** priorize silhueta forte, sombras no chão, projéteis de alto contraste e efeitos curtos/nítidos (nunca nuvens opacas escondendo barras de vida).
- ***Juice* controlado:**
  - *Squash & stretch* via `Tween` em `VisualPivot` (sempre mate o `Tween` anterior antes de iniciar outro).
  - *Hitstop* breve (`20–50 ms` em críticos) e *screen shake* amortecido com opção de desligar em `GameSettings`.
  - Números de dano flutuantes em **pool** com leve espalhamento horizontal.

---

## 4. Múltiplas Resoluções e Câmera 2D

- **Configuração oficial recomendada (`project.godot`):** defina uma resolução base clara (ex.: `1920×1080` ou `1280×720`), `window/stretch/mode = "canvas_items"` e `window/stretch/aspect = "expand"` (aproveita ultrawide sem barras pretas) ou `"keep"` (se o enquadramento do tabuleiro precisar ser fixo).
- **Câmera sem *jitter*:** amortecimento exponencial independente de FPS (`lerp(a, b, 1.0 - exp(-speed * delta))`) e `limit_left/right/top/bottom` derivados do retângulo real da arena.

---

## 5. Validação Visual Obrigatória (`--shots`)

Capture screenshots em: repouso (`idle`), meio de combate intenso (habilidades + `instance uniform` hit-flash em 1 unidade só + números de dano), morte/dissolve e duas proporções (`1280×720` e `1920×1080`). Inspecione todas as imagens geradas antes de concluir.
