# 3D: Terreno, Água e Máscaras (Zero Grama no Concreto)

Regras nascidas das lições do *Cidade Livre* e validadas com a documentação oficial do Godot 4 + Jolt Physics. O objetivo é tornar **matematicamente impossível** nascer grama no concreto, estrada ficar serrilhada ou chão abrir buracos.

---

## 1. Fonte Única de Verdade: `SurfaceMask` (CPU-Side)

Nunca deixe dois sistemas decidirem separadamente onde há estrada, água, acampamento ou mata.

Mantenha uma grade/máscara central em RAM (`SurfaceMask`: `PackedByteArray` alinhado ao terreno) com tipos explícitos:
- `0 = NATURAL_GRASS` · `1 = FOREST_FLOOR` · `2 = DIRT_ROAD` · `3 = ASPHALT / CONCRETE` · `4 = SAND / BANK` · `5 = WATER` · `6 = CAMP_PAD / BUILDING`

**Todos os sistemas consomem essa mesma máscara:**
1. **Shader / splatmap do terreno** (cor e textura do chão).
2. **Spawner de vegetação e props (`MultiMeshInstance3D`)**.
3. **Física e áudio de pneus/passos** (aderência de lama vs. terra vs. asfalto; som de passos).
4. **Validador de acampamento/construção** (onde pode armar barraca, fogueira ou estacionar).

**Regras críticas de performance e anti-vazamento:**
- **Zero GPU→CPU readback:** nunca chame `Image.get_pixel()` em uma textura comprimida da GPU a cada frame por roda ou pé. Converta `(x, z)` direto para índice da `SurfaceMask` em `PackedByteArray` na RAM (ou consulte a cada 4–5 frames para efeitos de pneu/poeira).
- **Footprint completo antes de plantar vegetação:** para colocar grama/arbusto/árvore em `(x, z)` com raio `r`, valide **centro + 4 pontos cardeais a distância `r + margem`**. Se **qualquer** ponto tocar `DIRT_ROAD`, `ASPHALT`, `WATER` ou `CAMP_PAD/BUILDING`, **rejeite o spawn**.

---

## 2. Pipeline de Relevo (`HeightMapShape3D`) em Ordem Fixa

Para terrenos customizados (ou plugins como **Terrain3D** em GDExtension):

1. **Relevo base contínuo** (`FastNoiseLite` / zonas de bioma) → gera `h[]`.
2. **Hidrografia (rios e lagos):**
   - Calha confinada à faixa da margem (`bank_blend` controlado) — nunca deixe a calha do rio rebaixar estradas marginais vizinhas.
   - Marca `WATER` e `SAND/BANK` na `SurfaceMask`.
3. **Estradas e trilhas (SDF):**
   - Suavize o perfil longitudinal (`smooth_profile`) limitando a rampa máxima (`<= 10–12%` em estradas de veículo).
   - Esculpa via SDF (`carve_road`: faixa plana `half_flat` + `smoothstep` até `half_blend`) e marque a `SurfaceMask`.
   - Use **Catmull-Rom centrípeta** em splines para evitar laços (*overshoot*) em curvas fechadas.
4. **Platôs de cidade, construções e áreas de acampamento:**
   - Nivela cada platô (`carve_obb` / `carve_pad`) com transição suave **antes** de colocar estruturas; depois preserve a altura das entradas de estrada para evitar degraus.
5. **Vegetação e props (`MultiMesh`):**
   - Gerados **por último**, respeitando `SurfaceMask`, inclinação (`slope_at`) e distância mínima de estruturas.

---

## 3. Regras Contra Buracos, Serrilhado e Z-Fighting

- **Buracos no `HeightMapShape3D` (`@GDScript.NAN`):** tanto o Godot Physics quanto o Jolt suportam nativamente atribuir `NAN` a vértices de um `HeightMapShape3D` para abrir um buraco na colisão. **Porém**, em áreas caminháveis contínuas, **nunca** recorte triângulos grandes da malha (`cut_ground` de 4 m) — isso arranca triângulos fora do retângulo e cria buracos invisíveis (lição do *Cidade Livre*). Só use buraco `NAN` quando visual e colisão forem gerados juntos para um módulo fechado encaixado exatamente no vão.
- **Estradas, trilhas e clareiras sem grama vazando nem z-fighting:**
  - **Opção A (ideal para floresta/cozy):** pintar estradas de terra, clareiras e beiras de rio direto no **splatmap/shader do terreno** + usar nós **`Decal`** (com `distance_fade`) para marcas de pneu, poças, manchas de fogueira e trilhas finas — zero z-fighting e zero degrau!
  - **Opção B (malha de asfalto/calçada sobre o terreno):** nivelamento SDF prévio com largura `>= pista + 1 célula`, malha `2–4 cm` acima do solo **com saia/meio-fio descendo `15–25 cm` para dentro do terreno**, validando todos os vértices da célula contra a pista.
- **Lagos e rios:** fundo claramente abaixo da lâmina d'água (`bed_y <= water_y - 0.6 m` no centro) e borda de areia/pedra subindo acima de `water_y` para nunca aparecer grama furando o lago.
- **Estruturas em aclive:** interiores caminháveis exigem terreno nivelado pelo platô; construções apenas decorativas recebem embasamento/fundação descendo até o ponto mais baixo sob os 9 pontos da base (centro + 4 cantos + 4 meios de aresta).
- **Anti-z-fighting:** superfícies sobrepostas nunca compartilham a mesma coordenada `Y` (mínimo `1.5–3 cm` de separação ou uso de `Decal`/splatmap).

---

## 4. Invariantes Obrigatórios de Teste (`--map-test`)

1. `0` instâncias de grama/árvore/pedra sobre células proibidas na `SurfaceMask`.
2. Delta entre chão visual e colisão (`raycast` em `terrain`) `<= 0.05 m` ao longo de estradas, pontes e entradas.
3. Inclinação longitudinal de estradas dirigíveis `<= 12–14%`; áreas de acampamento com inclinação `<= 8–10%`.
4. **Screenshots obrigatórios (`--shots`)** em close de: borda de estrada curva/diagonal, beira de rio/lago, entrada de cidade e clareira de acampamento.
