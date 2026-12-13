# 3D: Estruturas, Interiores, Pontes e Túneis

Regras para eliminar paredes "passáveis", túneis fechados pelo relevo e problemas de câmera/física em interiores (incluindo trailers e motorhomes).

---

## 1. Regra do Módulo Sólido (Visual + Colisão Nascem Juntos)

O erro de "parede visual fechada, mas passável" acontece quando malha visual e colisão são definidas em lugares separados.

- **Fonte única de geometria:** cada parede, teto, ponte, porta ou prop nasce **uma única vez** — numa cena `.tscn` modular (com `MeshInstance3D` + `CollisionShape3D` irmãos), num `.glb` com sufixo de importação (`-colonly` / `-convcolonly`), ou numa função única (`add_solid_wall(xf, size)`) que cria visual e collider do **mesmo `Transform3D` e `size`**.
- **Espessura física real:** nunca use planos 0-espessura (`QuadMesh` / `PlaneMesh`) como parede ou piso de estrutura fechada. Use espessura mínima `0.15–0.25 m` (casas/túneis) ou `0.08–0.12 m` (paredes finas de trailer/barraca) para evitar *tunneling* de jogador e câmera.
- **Faces inferiores fechadas:** tetos, marquises, varandas, toldos e fundos de ponte vistos de baixo precisam de face inferior real (ou serem blocos fechados).
- **Colliders primitivos:** prefira múltiplos `BoxShape3D` / `ConvexPolygonShape3D` no mesmo `StaticBody3D` em vez de malha visual detalhada como `ConcavePolygonShape3D`.
- **Occlusion Culling (`OccluderInstance3D`):** em cidades, lojas ou interiores fechados, adicione `OccluderInstance3D` simplificados em paredes estáticas grandes e ative `rendering/occlusion_culling/use_occlusion_culling = true` (não mova occluders em runtime).

---

## 2. Regra Anti-Hack para Túneis, Cavernas e Pontes

`HeightMapShape3D` é **estritamente 2.5D** (não representa balanços nem cavernas com duas alturas no mesmo `(x, z)`).

- **NUNCA faça isso (anti-padrão do *Cidade Livre*):** esconder células na boca do túnel por distância aproximada (`_at_mouth`) e empilhar uma tampa `ConcavePolygonShape3D` solta com paredes geradas em outro módulo. A rampa do corte fecha a entrada e as paredes dessincronizam da colisão.
- **Jeito certo para Túnel ou Caverna:**
  1. Esculpa uma **trincheira aberta** no heightmap até o nível da pista/piso interno (ou, se necessário, abra um vão exato com `@GDScript.NAN` na colisão sincronizado com a malha visual).
  2. Encaixe um **módulo 3D fechado autossuficiente** (piso + paredes laterais + teto em `BoxShape3D` + portais nas duas bocas — visual e colisão juntos).
  3. Cubra o topo da trincheira com **malhas de morro/rocha sólidas** sobrepondo as bordas da trincheira. A entrada fica 100% aberta e toda parede é garantidamente intransponível.
- **Jeito certo para Ponte (sem *z-fighting* nas cabeceiras):**
  1. O rio/vale passa livre por baixo; a ponte é um módulo único com tabuleiro (`terrain`), guarda-corpos (`world_solid`) e pilares descendo abaixo do leito.
  2. **Rebaixe o heightmap sob 100% da projeção do tabuleiro** (`>= 0.15–0.35 m` abaixo de `BRIDGE_DECK_Y`, incluindo as bordas extremas) — nunca deixe vértices do terreno na mesma cota do tabuleiro sob as pontas da ponte, senão a grade do terreno cria triângulos piscantes na entrada.
  3. **Transição com rampa sólida curta (`3–5°`):** eleve o tabuleiro ~`0.02 m` (visual + colisão juntos) e feche cada cabeceira com uma rampa inclinada curta mergulhando na estrada plana — sem degrau, sem fresta e com ângulo diedro nítido (zero coplanaridade).
  4. **Guarda-corpos sem faces coplanares:** embuta meios-fios no tabuleiro e faça os postes terminarem claramente acima (`+5–6 cm`) ou dentro do corrimão superior — nunca na mesma cota `Y`.

---

## 3. Interiores Caminháveis (Casas, Lojas, Trailers e Motorhomes)

- **Dimensões ergonômicas mínimas** (para cápsula raio `0.35 m` / altura `1.75 m`):
  - Vão livre de porta: largura `>= 1.2 m`, altura `>= 2.2 m`.
  - Corredor interno livre entre móveis: `>= 0.9–1.0 m`.
  - Pé-direito: `>= 2.2 m` em trailers/motorhomes compactos; `>= 2.8–3.2 m` em casas/lojas (folga para câmera em terceira pessoa).
- **Câmera em espaços compactos (trailer/motorhome/barraca):**
  - Câmera longa de terceira pessoa bate nas paredes em espaços de `2×5 m`. Use transição suave para **primeira pessoa**, **câmera interna dedicada** ou parede/teto com corte/fade.
- **Padrão validado para Trailer / Motorhome (Dirigir ↔ Acampar):**
  - **Modo Dirigindo:** o veículo usa collider externo simplificado (1–2 `BoxShape3D`); jogador acoplado ao assento sem colisão própria; todos os móveis/itens internos são estáticos/travados. **Nunca** deixe `RigidBody3D` soltos dentro de um veículo em movimento (causa explosão de física no Jolt).
  - **Modo Estacionado / Acampado:** o veículo trava o freio/estabiliza (`freeze = true` quando parado), ativa o collider interno oco (piso + paredes + teto com vão real na porta) e libera entrada e interações internas (cama, fogão, geladeira, armário).

---

## 4. Como Validar (`--structure-test`)

- **Paredes intransponíveis:** raycasts de dentro para fora contra todas as paredes de túneis, casas e trailers → **100% precisam colidir**.
- **Portais livres:** sweeps de cápsula através de toda porta, boca de túnel e ponte → **100% precisam passar sem bloqueio**.
- **Cabeceira de ponte sem coplanaridade:** validar via `check()` que `terrain.height_at()` sob as bordas do tabuleiro da ponte fique estritamente abaixo de `deck_y - 0.10 m`.
- **Screenshots (`--shots`):** entrada de túnel/ponte, vista interna olhando para a porta e vista externa conferindo encaixe com o terreno.
