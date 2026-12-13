# 3D: Terreno, Água e Máscaras (Zero Grama no Concreto)

Regras nascidas diretamente dos problemas de geração de mapa do *Cidade Livre*. O objetivo é tornar **matematicamente impossível** grama nascer no concreto, estrada ficar serrilhada ou chão abrir buracos.

---

## 1. Fonte Única de Verdade: `SurfaceMask`

Nunca deixe dois sistemas decidirem separadamente onde tem estrada, água, acampamento ou mata.

Crie uma grade/mapa central (`SurfaceMask` — ex.: `PackedByteArray` ou textura de máscara alinhada ao terreno) com tipos claros:
- `0 = NATURAL_GRASS`
- `1 = FOREST_FLOOR`
- `2 = DIRT_ROAD`
- `3 = ASPHALT / CONCRETE`
- `4 = SAND / BANK`
- `5 = WATER`
- `6 = CAMP_PAD / BUILDING`

**Todos os consumidores leem essa mesma máscara:**
1. **Shader / pintura do terreno** (define textura e cor do chão).
2. **Spawner de vegetação e props** (`MultiMesh` de grama, arbustos, pedras, árvores).
3. **Física / áudio de passos e pneus** (som de asfalto vs. cascalho vs. grama vs. água; aderência do carro).
4. **Validador de construção/acampamento** (onde pode armar barraca, fogueira ou estacionar).

**Regra anti-vazamento de vegetação:**
- Antes de colocar qualquer grama/arbusto/árvore em `(x, z)` com raio `r`, teste **centro + 4 pontos cardeais a distância `r + margem`** contra `SurfaceMask`. Se **qualquer** ponto cair em estrada, concreto, água ou área construída, **rejeite o spawn**.

---

## 2. Relevo (`HeightMapShape3D`) e Terraplanagem em Ordem Fixa

O pipeline de geração de terreno deve seguir sempre esta ordem estrita:

1. **Relevo base contínuo** (`FastNoiseLite` / zonas de bioma) → gera `h[]`.
2. **Hidrografia (rios e lagos):**
   - Esculpe a calha com **largura e `bank_blend` confinados à margem** — confira que a rampa da margem não invade estradas vizinhas (lição da Beira-Rio no *Cidade Livre*).
   - Marca `WATER` e `SAND/BANK` na `SurfaceMask`.
3. **Estradas e trilhas (SDF):**
   - Suavize o perfil longitudinal de altura (`smooth_profile`) limitando a rampa máxima (ex.: `<= 10–12%` em estradas de carro).
   - Esculpe o terreno via SDF (`carve_road`: faixa plana `half_flat` + transição `smoothstep` até `half_blend`) e marca `DIRT_ROAD` ou `ASPHALT` na `SurfaceMask`.
   - Use **Catmull-Rom centrípeta** em splines de estradas/trilhas para evitar laços (*overshoot*) em curvas fechadas.
4. **Platôs de cidade, construções e áreas de acampamento:**
   - Nivela cada platô (`carve_obb` / `carve_pad`) com `blend` suave para o terreno natural **antes** de posicionar qualquer estrutura.
   - Em seguida, re-aplica/preserva a altura das estradas de acesso para não criar degrau na entrada.
5. **Vegetação e props (`MultiMesh`):**
   - Gerados **por último**, consultando `SurfaceMask`, inclinação (`slope_at`) e distância mínima das estruturas.

---

## 3. Regras Contra Buracos, Serrilhado e Z-Fighting

- **NUNCA recorte triângulos da malha do terreno (`cut_ground`) perto de áreas caminháveis:** em grades de `2–4 m`, remover células arranca triângulos grandes e abre buracos fora da área desejada.
- **Estradas/calçadas sem borda serrilhada nem grama atravessando:**
  - **Opção A (mais limpa para natureza/cozy):** pintar estradas de terra, clareiras e trilhas diretamente no **shader/splatmap do terreno** (0 z-fighting, 0 degrau, 0 grama atravessando se a vegetação respeitar a máscara).
  - **Opção B (malha de pista/calçada sobre o terreno):** exigir nivelamento SDF prévio com largura `>= largura_pista + 1 célula`, manter a malha da pista `2–4 cm` acima do terreno **com saia/meio-fio descendo `15–25 cm` para dentro do terreno** (evita frestas laterais) e validar todos os vértices da célula contra a pista.
- **Lagos e rios sem grama furando a água:**
  - O fundo do lago/rio precisa ficar claramente abaixo de `water_y` (`bed_y <= water_y - 0.6 m` na área central), com borda de areia/pedra cobrindo a transição até acima do nível da água.
- **Pisos de interiores e estruturas em terreno inclinado:**
  - **Com interior caminhável:** o terreno **precisa** estar nivelado pelo platô na altura da porta; o piso interno entra com folga de `2–3 cm` acima da calçada/solo externo e sem recorte destrutivo.
  - **Apenas decorativo em aclive:** use fundação/embasamento sólido descendo até o ponto mais baixo do terreno sob a base (amostrando centro, 4 cantos e 4 meios de aresta), para o prédio nunca flutuar nem ser engolido pelo morro atrás.
- **Anti-z-fighting:** superfícies sobrepostas nunca ficam na mesma coordenada `Y`; mantenha separação mínima explícita (`>= 0.015–0.03 m`, ou `polygon_offset`/shader).

---

## 4. Invariantes Obrigatórios de Teste (`--map-test`)

Todo mapa 3D gerado ou editado precisa validar automaticamente:
1. `0` instâncias de grama/árvore/pedra sobre células `DIRT_ROAD`, `ASPHALT`, `CONCRETE`, `WATER` ou `CAMP_PAD/BUILDING`.
2. Diferença entre chão visual e colisão (`raycast` em `terrain`) `<= 0.05 m` ao longo de estradas, pontes e entradas de acampamento/cidade.
3. Inclinação longitudinal de todas as estradas dirigíveis `<= 12–14%`.
4. Áreas de acampamento com inclinação `<= 8–10%` e livres de obstáculos na caixa de estacionamento.
5. **Screenshots obrigatórios (`--shots`)** em close de: borda de estrada curva/diagonal, beira de rio/lago, entrada da cidade e clareira de acampamento.
