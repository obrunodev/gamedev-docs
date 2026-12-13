# 2D: Arte, Animações, VFX e Câmera

Regras para manter alta qualidade visual em 2D (sprites elaborados, animações fluidas, shaders e efeitos) sem que a IA quebre alinhamento, legibilidade ou desempenho.

---

## 1. Contrato Obrigatório de Sprites e Animações

Antes de importar ou gerar qualquer arte 2D, defina e registre no `GEMINI.md` do jogo:

- **Pivô padronizado:**
  - Personagens/unidades: **centro-inferior (pés)** em `(0, 0)` local do `Node2D`. Isso garante que `y_sort`, sombra no chão, barras de vida e escala de *squash & stretch* funcionem sem deslocamento mágico.
  - Projéteis: centro geométrico em `(0, 0)`, apontando originalmente para `+X` (direita, `rotation = 0`).
- **Nomenclatura padrão de animações:** `idle`, `move`, `attack_windup`, `attack`, `cast`, `hit`, `death` (usando `StringName`: `&"idle"`).
- **Filtro de textura:**
  - *Pixel art:* `CanvasItem.TEXTURE_FILTER_NEAREST` (e `snap_2d_transforms_to_pixel = true` no `project.godot`).
  - *Arte ilustrada / vetorial / HD:* `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` com resolução consistente (evite escalar sprites a `0.15x` ou `4.0x` aleatoriamente).
- **Nó visual separado do nó lógico:**
  ```text
  UnitRoot (Node2D — posição lógica no mundo)
  ├── Shadow (Sprite2D — elipse suave sob os pés)
  ├── VisualPivot (Node2D — recebe squash/stretch, flip_h, recuo)
  │   └── BodySprite / Skeleton2D / AnimatedSprite2D
  ├── VfxAnchor (Marker2D — peito/centro para impactos e auras)
  ├── WeaponAnchor (Marker2D — origem de projéteis)
  └── OverheadUI (Node2D/Control — barra de HP/mana/status acima da cabeça)
  ```
  **NUNCA** aplique `scale` de animação ou *flip* diretamente no `UnitRoot` (isso vira barras de HP, texto e colisores de ponta-cabeça!).

---

## 2. Shaders 2D e *Juice* Sem Bugs Clássicos

- **Armadilha do Material Compartilhado:** no Godot, alterar um `shader_parameter` em um `ShaderMaterial` compartilhado faz **todas** as unidades piscarem em branco ao mesmo tempo!
  - **Solução:** use `instance uniform` no shader (preferido, mantém batching) ou marque `resource_local_to_scene = true` / `.duplicate()` apenas quando necessário.
- **Shaders 2D de alto impacto e baixo custo:**
  - *Hit flash* (branco rápido `60–90 ms` ao levar dano);
  - *Outline* sutil de seleção/time/raridade;
  - *Dissolve* por ruído na morte ou teleporte;
  - Brilho (*glow* via `WorldEnvironment` com `glow_enabled` em Canvas ou aditivo sutil) para magias e críticos.
- **VFX com orçamento e legibilidade:**
  - Use `GPUParticles2D` (com `one_shot = true` e pooling ou limpeza segura via sinal `finished`).
  - Em combates com muitas unidades, **nunca** cubra o campo inteiro com partículas opacas grandes: priorize *silhueta clara*, sombras sob os pés, projéteis de alto contraste e efeitos curtos/nítidos.
- **Micro-feedback (*juice*) controlado:**
  - *Squash & stretch* rápido no ataque/salto via `Tween` em `VisualPivot` (sempre matando o `Tween` anterior antes de iniciar outro para não acumular distorção!).
  - *Hitstop* curto (`20–50 ms` em golpes críticos, nunca abusar em auto-battler frenético).
  - *Screen shake* com decaimento suave e opção de desligar em `GameSettings` (acessibilidade).
  - Números de dano flutuantes em **pool** com leve espalhamento horizontal para não empilharem ilegíveis.

---

## 3. Câmera 2D e Resolução

- **Configuração padrão recomendada (`project.godot`):**
  - `window/stretch/mode = "canvas_items"`
  - `window/stretch/aspect = "expand"` (mantém nitidez e aproveita telas 16:9, 16:10 e ultrawide sem esticar) ou `"keep"` se o enquadramento do tabuleiro precisar ser fixo.
- **Evitar *jitter*:** mova a `Camera2D` no mesmo ciclo de atualização do alvo (`_physics_process` ou `_process` consistente) e use amortecimento exponencial independente do FPS: `lerp(a, b, 1.0 - exp(-speed * delta))`.
- **Limites da câmera:** configure `limit_left/right/top/bottom` a partir do retângulo real do mapa/arena, nunca hardcoded.

---

## 4. Validação Visual Obrigatória (`--shots`)

Sempre que alterar sprites, animações, shaders ou VFX:
- Capture screenshots em: estado de repouso (`idle`), meio de combate intenso (múltiplas habilidades + números de dano), morte/dissolve e duas proporções (`1280×720` e ultrawide ou `1920×1080`).
- Inspecione visualmente as imagens: confira se nenhuma unidade está flutuando fora da sombra, se nenhum `ShaderMaterial` afetou unidades erradas e se barras de vida/status permanecem legíveis sobre os efeitos.
