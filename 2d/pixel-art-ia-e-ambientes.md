# 2D: Pixel Art com IA, Pipelines Híbridos e Ambientes Modernos

Guia validado (2025–2026) para romper o "teto visual" de jogos 2D em pixel art feitos com IA e Godot 4.7+, evitando tanto a aparência amadora de difusão crua quanto a rigidez geométrica de sprites 100% desenhados em código.

---

## 1. Diagnóstico: Por Que Jogos Pixel Art com IA Costumam Travar

Existem **duas armadilhas opostas** que mantêm jogos 2D com IA presos abaixo do padrão indie moderno (*Dead Cells*, *Sea of Stars*, *Eastward*, *Hyper Light Drifter*, *Katana Zero*):

| Armadilha | Causa Técnica | Sintoma no Jogo |
|---|---|---|
| **A. Difusão Genérica Crua ("Fake Pixel Art")** | Modelos contínuos pintam "fotos de pixels" em `1024×1024`, gerando **mixels** (blocos irregulares), **color bloat** (centenas de tons anti-aliased e halos semitransparentes) e zero coerência temporal entre frames. | Sprites "derretem" ao animar, bordas sujas sobre o mapa, downscale bilinear destrói linhas de `1 px` e células desalinhadas quebram o recorte do spritesheet. |
| **B. 100% Procedural em Código (`Image.set_pixel`)** | Primitivas geométricas (elipses, retângulos, polígonos) dão determinismo e alinhamento perfeito de rig, mas atingem um **teto artístico rígido** em formas orgânicas. | Mapas parecem planos/xadrez, copas/rochas/telhados parecem blocos, rostos e dobras de tecido perdem expressividade e ataques carecem de *smears* orgânicos. |

**Regra de ouro (Divisão Híbrida de Trabalho):** use **IA de código + GDScript/Shaders** para arquitetura, rigs, iluminação, VFX, pós-processamento e automação; use um dos **3 pipelines híbridos validados** abaixo para elevar a fidelidade visual de personagens, props e tilesets.

---

## 2. Os 3 Pipelines Híbridos Validados para Pixel Art

### Pipeline A — IA Nativa em Grid + *Style Anchor* + Limpeza Determinística
Indicado para tilesets orgânicos, props arquiteturais, ícones, biomas e rascunhos rápidos de personagens 4/8 direções.
1. **Trave o *Style Anchor* antes do 2º asset:** gere 1 personagem-herói + 1 tile de chão que fiquem ótimos na escala real do jogo. Trave **resolução de grid** (`32×32`, `48×64`), **paleta fixa** (`16–32` cores) e **direção de luz** (ex.: topo-esquerda). Nunca peça assets soltos sem referência visual do âncora.
2. **Use modelos nativos de pixel art (nunca difusão genérica crua):**
   - **PixelLab** (web, plugin Aseprite e **PixelLab MCP**): personagens multi-direção (4/8 views), animações baseadas em esqueleto e tilesets Wang/isométricos.
   - **Retro Diffusion** (`RD-Fast`, `RD-Plus`, `RD-Tile` para autotiles Wang, `RD-Animation`, API Replicate ou extensão **offline local no Aseprite**): grid verdadeiro e trava estrita de paleta.
3. **Pós-processamento determinístico obrigatório (nunca importe PNG cru):**
   - **Detecção de grid oculto + voting downscale:** se o asset vier upscaled, detecte o passo de bloco via perfil de gradiente e reamostre por moda/mediana (nunca bilinear/bicúbico).
   - **Quantização perceptual em Oklab:** reduza para a paleta do jogo em espaço **Oklab** (nunca RGB euclidiano, que esmaga sombras azuis e suja tons médios), protegendo acentos/brilhos.
   - **Aseprite CLI + Lua headless:** automatize limpeza em lote (`aseprite -b in.png --script clean.lua --save-as out.png`) para **alpha hard-threshold** (`alpha < 128 → 0`, `>= 128 → 255` eliminando halos), remoção de *orphan pixels* e exportação de spritesheet + JSON.

### Pipeline B — 3D-to-2D Pixel Art + Normal Maps (Padrão *Dead Cells* / *t3ssel8r*)
Indicado para jogos de ação com **muitas animações, armas, direções e equipamentos modulares** (onde desenhar frame a frame não escala).
- **Fluxo:** modele low-poly limpo (manual no Blender ou prototipado via **Meshy / Tripo AI** com quad-retopo) → rig/animação (**Mixamo** ou Blender pose-to-pose sem suavização excessiva) → render em **Câmera Ortográfica** sem anti-aliasing (ex.: addon **Mesh2Sprite** com *Shared Batch Framing* para manter escala/enquadramento idênticos entre clips) **OU** render ao vivo no Godot dentro de um `SubViewport` atualizado em passos de **12–16 FPS** (`UPDATE_ONCE` via timer).
- **Superpoder dos Normal Maps automáticos:** renderize **Albedo + Normal Map 2D (tangent-space)** simultaneamente no Blender. No Godot 4, junte ambos num `CanvasTexture` — seus sprites passam a reagir em tempo real a tochas, golpes elementais, raios e ciclo dia/noite com volume real!
- **Armaduras/Armas acopladas no esqueleto 3D:** trocar uma espada, capa ou elmo propaga automaticamente para todas as direções e ataques sem redesenhar um único pixel.

### Pipeline C — Pixel Art UV-Mapped (Padrão *Aarthificial*)
Indicado quando há **Paperdoll com dezenas de roupas/armaduras/paletas** sobre o mesmo conjunto de animações.
- Os frames de animação não guardam cores finais: os canais `R` e `G` codificam coordenadas `(U, V)` que apontam para uma única textura-mestre de pele/roupa/armadura.
- Um shader `canvas_item` no Godot lê o mapa UV do frame e amostra a textura do traje equipado — permitindo trocar estampas, padrões complexos e materiais sem duplicar spritesheets inteiros (evolução direta de `palette_swap.gdshader` de 14 cores fixas).

---

## 3. Mapas e Ambientes 2D que Saltam aos Olhos

Um mapa pixel art parece "plano/amador" quase sempre por **quebra de hierarquia de valores** e **falta de vida ambiental**, não por falta de resolução.

### A. Hierarquia de Valores e Legibilidade (*Saint11 / Slynyrd*)
- **Teste da Escala de Cinza (obrigatório):** converta uma captura do mapa para preto e branco. Chão, paredes/precipícios, props e personagens devem se separar instantaneamente sem depender da cor!
- **3 Planos de Valor e Contraste:**
  1. **Chão (Background):** valores médios-escuros, **baixo contraste interno** e saturação contida. **NUNCA** use ruído aleatório "sal-e-pimenta" (*orphan pixels*) ou contornos pretos no piso — agrupe pixels em **clusters** limpos.
  2. **Estruturas e Props (Midground):** valores médios, sombras projetadas no chão para ancorar profundidade e silhuetas claras. Paredes/falésias verticais precisam de gradiente vertical claro no topo → escuro na base.
  3. **Combate e Interativos (Foreground Focal):** maior contraste de valor e saturação reservado a personagens, armas, projéteis, telegraphs e itens interativos. Copas/telhados acima do jogador usam *fade* ao passar por baixo.

### B. `TileMapLayer` Moderno com Autotile 47-Tile Blob / Wang (Godot 4.3+)
- Use múltiplos **`TileMapLayer` empilhados** (nunca o `TileMap` legado): `GroundBase` → `GroundTransitions` (terrenos 47-tile *Match Corners and Sides* para bordas orgânicas de grama/terra/pedra/água em vez de quadrados secos) → `Decals/Shadows` → `PropsYsort` (com `y_sort_enabled = true` e `Y-sort origin` ajustado na base do tronco/parede).
- Automatize a fiação dos bitmasks 47-tile em `.tres` (ex.: geradores/plugins de Wang/Blob) em vez de clicar 376 peering bits manualmente.

### C. Iluminação 2D Real-Time que Respeita Pixel Art (*Sea of Stars / Eastward*)
- **Profundidade por Normal Map (`CanvasTexture`):** associe normal maps gerados no Blender ou no **Laigter** (open-source, gera normal/specular a partir de sprites 2D) em pisos de pedra, prédios, árvores e personagens.
- **Atmosfera + Contraste:** use `CanvasModulate` em azul/índigo suave (nunca preto `0.0`) + `PointLight2D` em lanternas, tochas, jutsus e impactos com **`height > 0`** (eleva a luz no eixo Z para raspar os normal maps) e **`shadow_filter = NONE`** (sombras duras que preservam a estética pixel art, nunca borradas).
- **Luz *Stepped* (Cel-Quantized):** para evitar que `PointLight2D` crie gradientes lisos que brigam com pixel art, quantize `NdotL` em 3–4 degraus discretos na função `light()` do `canvas_item` shader.

### D. Shaders Ambientais de Baixo Custo e Altíssimo Impacto Visual
1. **Sombras de Nuvens em Movimento (*Overworld*):** `ColorRect` em `CanvasLayer` abaixo da HUD com `NoiseTexture2D` *seamless* (`repeat_enable, filter_nearest`), `smoothstep` suave e multiplicação de `alpha` (`0.12–0.24`) deslizando lentamente em coordenadas de mundo.
2. **Vento em Folhagem, Grama e Bandeiras:** vertex shader deslocando `VERTEX.x` proporcional a `(1.0 - UV.y)` (raízes/bases fixas, pontas balançando) com fase variada pela posição global (`WORLD_MATRIX` / `MODEL_MATRIX`) para árvores vizinhas não balançarem sincronizadas.
3. **Água com Reflexo e Ondulação:** `hint_screen_texture, filter_nearest` + `wave_noise` (`filter_nearest`) distorcendo `SCREEN_UV` e misturando com `water_tint` + espuma nas margens.

---

## 4. Câmera Pixel-Perfect Lisa (Sem *Shimmer* nem *Stutter*)

Em pixel art, mover a `Camera2D` em `float` causa *pixel swimming* (pixels mudando de largura); dar `floor()` seco na câmera causa engasgo visível em monitores `120–240 Hz`.

- **Opção A (Padrão Moderno Godot 4.7 — Mais Simples):** `window/stretch/mode = "canvas_items"`, `TEXTURE_FILTER_NEAREST`, `snap_2d_transforms_to_pixel = true` + **`physics/common/physics_interpolation = true`** com `Camera2D` em `CAMERA2D_PROCESS_PHYSICS`.
- **Opção B (Padrão Ultra-Nítido *t3ssel8r* — `SubViewport` + `subpixel_offset`):** renderize o mundo num `SubViewport` de resolução inteira fixa (ex.: `640×360` + `2 px` de margem), faça a `Camera2D` dar `floor()` na posição do `CamProxy` suave e passe o resto fracionário `subpixel_error = target_pos - snapped_pos` para um shader no `SubViewportContainer` deslocando `UV` na resolução nativa da janela. Entrega **100% pixel lock** no mundo com rolagem perfeitamente fluida em qualquer Hz!

---

## 5. Stack de IA + Godot 4.7 e Referências Validadas

- **Tooling Agêntico (2025–2026):**
  - **Godot MCP** (inspeção/edição de árvores `.tscn`, nós e logs ao vivo) + harness fechado `Testar.ps1` com `--shots` (visão real do agente).
  - **PixelLab MCP** / **Retro Diffusion API** + **Aseprite CLI/MCP** (geração em grid verdadeiro + limpeza Lua automatizada antes de importar no Godot).
  - **Regra de prompts para IA no Godot 4.7:** exija sintaxe Godot 4 (`hint_screen_texture`, `TileMapLayer`, `CanvasTexture`, `ShaderMaterial`, tipagem estática) e inspecione visualmente todo shader/sprite gerado via `--shots`.
- **Referências Curadas (Artigos, Vídeos e Cursos Validados):**
  - *Arquitetura Godot 4 2D:* **GDQuest**, **HeartBeast** (Action RPG / State Machines / Hitbox-Hurtbox), **Brackeys** (Godot 4 2D).
  - *Arte, Tilesets & Animação Pixel Art:* **Pedro Medeiros (Saint11)** (hierarquia de valores, clusters, partículas), **Slynyrd (*Pixelblog*)** (tilesets top-down, paletas, animação), **Adam C Younis (*Pixel Art Class*)** (combate ARPG, *smear frames*, *sub-pixel animation*).
  - *Pipelines Técnicos & Shaders:* **Motion Twin** (*Dead Cells* — artigo Gamedeveloper sobre 3D-to-2D + normal maps), **Aarthificial** (UV-mapped pixel art e normal maps), **t3ssel8r** (3D-to-pixel, câmera subpixel e animação procedural com molas), **The Book of Shaders** / **FencerDevLog** (GDShader).
  - *Game Feel & Combate:* **Masahiro Sakurai on Creating Games** (*hitstop*, exagero legível, antecipação), **Jan Willem Nijman** (*The Art of Screenshake*).

---

## 6. Como Validar

1. **Auditoria de Mixels e Paleta:** gere um *contact sheet* `2×–3×` de personagens + tilesets + props lado a lado; verifique zero halos semitransparentes, largura uniforme de pixel (1 texel = mesmo tamanho entre personagens, chão e props) e paleta coesa.
2. **Teste em Escala de Cinza (`--shots`):** inspecione capturas reais de dia, noite e meio de combate convertidas mentalmente/programaticamente para luminosidade — jogador, inimigos e projéteis devem se destacar imediatamente do piso.
3. **Validação de Shaders e Iluminação:** capture `--shots` em biomas com água, folhagem, sombra de nuvem e luzes dinâmicas (`PointLight2D`), conferindo que FPS permanece estável (`--bench`) e nenhum sprite/VFX sofre *pixel shimmer*.
