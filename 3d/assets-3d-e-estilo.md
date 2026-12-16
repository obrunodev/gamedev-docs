# 3D: Assets, Contrato de Modelos, glTF e Estilo Visual

Regras validadas na documentação oficial do Godot 4 sobre pipeline `.glb`/Blender, otimização de renderização e estética estilizada/cozy performática.

---

## 1. Código vs. Assets Externos (Abordagem Híbrida)

**Desmistificando performance:** montar um carro ou uma casa em código com 25 `BoxMesh` separados **não** é mais performático que 1 arquivo `.glb` *low-poly* — geralmente gera mais *draw calls*, faces internas invisíveis e scripts gigantes difíceis de manter.

Performance real em 3D vem de:
- **Poucos draw calls:** `MultiMeshInstance3D` para árvores/grama/pedras/cercas, merge/batching de geometria estática e materiais compartilhados.
- **LOD e Visibilidade:** geração automática de LOD na importação de malhas, `visibility_range_begin/end` (+ `margin` de fade) para HLOD e `distance_fade` em `Decal` e luzes secundárias.
- **Colliders primitivos:** `BoxShape3D` / `CapsuleShape3D` / `ConvexPolygonShape3D` — nunca a malha visual detalhada inteira como collider sem necessidade.

| O que construir | Melhor abordagem |
|---|---|
| Terreno, estradas/splatmap, água, distribuição de floresta, iluminação | **Código / Procedural** (`SurfaceMask` + `MultiMesh`) |
| Protótipo inicial (*greyboxing* de escala e mecânica) | **Caixas simples em `.tscn`** (trocáveis depois) |
| Veículos, trailers, personagens, animais, móveis, barracas, fogueiras, árvores | **Assets `.glb`/`.gltf` consistentes** (Kenney, KayKit, Quaternius, Poly Pizza) OU **cenas `.tscn` modulares pequenas** (estilo blocos/Roblox-like organizados em cena, nunca 4.000 linhas num `.gd`) |

---

## 2. Contrato Obrigatório de Assets 3D e Sufixos glTF/Blender

Todo asset `.glb` importado (ou cena `.tscn` wrapper) **deve** obedecer a este contrato:

1. **Escala real (`1 u = 1 m`):** pessoa `~1.75 m`, carro `~4.2 × 1.8 × 1.5 m`, van/motorhome `~5.8–7.0 × 2.2 × 2.7 m`, porta `>= 1.2 × 2.2 m`.
2. **Pivô padronizado:** origem `(0, 0, 0)` no **centro da base tocando o chão (`y = 0`)** (exceção: rodas no centro do eixo; portas na dobradiça).
3. **Orientação padrão:** frente voltada para **`-Z`** (`Vector3.FORWARD` nativo do Godot, compatível com `look_at()`).
4. **Wrapper `.tscn` obrigatório:** nunca instancie `.glb` cru direto no gameplay sem uma cena wrapper `.tscn` que centralize escala corrigida, collider simples na camada certa e âncoras `Marker3D` (assento, engate, ponto de interação, fogueira, faróis).
5. **Sufixos oficiais de importação glTF/Blender do Godot 4** (case-insensitive, com `-`, `_` ou `$`):
   - `-colonly`: converte a malha auxiliar em colisão estática simplificada e **remove** o visual (ideal para caixas de colisão desenhadas no Blender em volta de móveis/prédios).
   - `-convcolonly`: igual ao `-colonly`, mas força forma **convexa** (ideal para props móveis / `RigidBody3D`).
   - `-col`: mantém o visual e adiciona filho `StaticBody3D` com `ConcavePolygonShape3D` exato (use apenas em cenários estáticos complexos indispensáveis).
   - `-noimp`: remove completamente o nó/helper na importação (referências de escala, luzes de estúdio do Blender).
6. **Materiais compartilhados:** reutilize materiais cacheados (`WorldMaterials` ou `res://assets/materials/`) em vez de instanciar cópias idênticas em runtime.

---

## 3. Estética Estilizada / Cartunesca / Roblox-Like (Jogos Cozy)

- **Consistência acima de detalhe:** nunca misture texturas fotorrealistas 4K com blocos estilizados. Mantenha o mesmo nível de detalhe em terreno, árvores, veículo, cidade e UI.
- **Silhueta legível:** proporções limpas (teto chanfrado, janelas recuadas, caixa de roda, copas em 2–3 camadas) entregam muito mais charme que excesso de micro-detalhes.
- **Paleta e *roughness*:** evite cores puras neon em natureza (`Color(0, 1, 0)`). Use tons naturais/quentes e `roughness` alto (`0.8–0.95`) em madeira, terra, grama e lona; reserve brilho (`0.15–0.35`) para água, vidro e lataria.
- **Silhueta atrás de árvores/paredes (Godot 4.5+):** use o **Stencil Buffer** nativo para destacar o personagem atrás de folhagem densa sem precisar deixar árvores transparentes.
- **Letreiros (`Label3D`):** afaste o texto `>= 0.05–0.12 m` da placa para eliminar *z-fighting* e ajuste `pixel_size` proporcional à placa.
- **Anti-*z-fighting* em modelos procedurais e de blocos (`BoxMesh` / `SurfaceTool`):**
  - **Zero faces *same-facing* coplanares:** peças acopladas (cabelo/cabeça, cinto/tronco, alça/bolso, poste/corrimão, pé/grelha) devem ter degrau mínimo `>= 1 cm` em avatares/props e `>= 1.5–2 cm` em estruturas.
  - **Cantos em L e molduras (decks, guarda-corpos, bordas):** encurte a peça perpendicular para topar sem sobrepor o canto, ou rebaixe a moldura `>= 1.2 cm` abaixo da superfície do piso.
  - **Junções e cruzamentos:** use raios distintos em tubos que se encontram (quadro de bicicleta, hastes de barraca), desloque levemente a altura em cruzamentos (arcos de iglu, cabos diagonais de varal) e nunca gere duas instâncias idênticas no ponto compartilhado (ex.: lâmpada central de varal em X ou mourão de canto de cerca).
  - **Espessura real em abas/lonas:** nunca emita dois *quads* frente/verso nos mesmos vértices (`0 mm` de espessura); dê espessura física `>= 2 cm`.
- **Cosméticos em 1ª pessoa (`layers`):** todo acessório anexado em `HeadPivot`/`TorsoPivot` (chapéu, capuz, capa de chuva, mochila) deve copiar a mesma máscara `layers` do corpo oculto em 1ª pessoa (preservando sombra real) para nunca tampar a câmera.
- **Câmeras secundárias temporárias (tripé / time-lapse / cutscene):** sempre chame `reset_physics_interpolation()` ao entrar e ao voltar para a câmera do jogador, e garanta **3 saídas seguras** (`Esc`, distância máxima do jogador, abertura de menu/abrigo).

---

## 4. Como Validar

- **Galeria de Assets (`--gallery=PASTA`):** cena isolada com grade de `1 m` no chão instanciando jogador, veículos, barraca, árvores e props lado a lado com fotos frontais e laterais — revela imediatamente escala errada, pivô flutuando (`y != 0`), frente invertida (`+Z` vs `-Z`), *z-fighting* entre peças acopladas ou collider desalinhado. Adicione `check()` de regressão para folgas críticas (ex.: cabeça vs. cabelo) e **screenshot obrigatório em 1ª pessoa** vestindo chapéu/capuz/capa para validar ausência de *clipping*.
