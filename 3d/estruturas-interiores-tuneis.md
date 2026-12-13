# 3D: Estruturas, Interiores, Pontes e Túneis

Regras para garantir que paredes nunca sejam "passáveis", túneis nunca fiquem fechados pelo terreno e interiores (incluindo trailers/motorhomes) funcionem sem travar jogador ou câmera.

---

## 1. Regra do Módulo Sólido (Visual + Colisão Nascem Juntos)

O bug de "parede visual fechada, mas passável" (ou colisão invisível no meio do nada) acontece quando visual e colisão são criados em lugares separados ou com coordenadas duplicadas.

- **Regra obrigatória:** cada parede, teto, ponte, porta ou prop é definido **uma única vez** — seja numa cena `.tscn` modular (com `MeshInstance3D` + `CollisionShape3D` irmãos no mesmo nó) ou numa função única (`add_solid_wall(transform, size)`) que gera visual e collider a partir do **mesmo `Transform3D` e `Vector3` de tamanho**.
- **Espessura física real:** nunca use planos sem espessura (`QuadMesh` / `PlaneMesh`) como paredes ou pisos sólidos de estruturas fechadas. Use espessura mínima de `0.15–0.25 m` (para paredes de casa/túnel) ou `0.08–0.12 m` (para paredes finas de trailer/barraca). Isso evita *tunneling* de câmera e jogador.
- **Faces visíveis por dentro e por baixo:** qualquer teto, marquise, varanda, toldo ou fundo de ponte visto de baixo precisa ter face inferior fechada (ou ser uma caixa sólida fechada). Nunca use malha unilateral aberta olhando só para cima.
- **Colliders primitivos em vez de malha complexa:** prefira múltiplos `BoxShape3D` / `ConvexPolygonShape3D` simples no mesmo `StaticBody3D`. Reserve `ConcavePolygonShape3D` apenas para geometria estática irregular indispensável (e sempre de baixa densidade).

---

## 2. Regra Anti-Hack para Túneis, Cavernas e Pontes

`HeightMapShape3D` é **estritamente 2.5D** (só representa uma única altura `Y` para cada `(x, z)`).

- **NUNCA faça isso (anti-padrão do *Cidade Livre*):**
  - Tentar "furar" o heightmap escondendo células na boca do túnel por distância aproximada e colocar uma tampa `ConcavePolygonShape3D` avulsa em cima com paredes geradas em outro script. Isso tampa a boca com a rampa do terreno e dessincroniza paredes da colisão.
- **Jeito certo para Túnel ou Caverna:**
  1. Esculpa uma **trincheira aberta** no heightmap até a altura do piso interno.
  2. Encaixe um **módulo 3D fechado e autossuficiente** (`.tscn` ou construtor único): piso + parede esquerda + parede direita + teto (todos `BoxShape3D` sólidos) + moldura/portal nas duas bocas.
  3. Cubra o topo da trincheira com **malhas de morro/rocha** (também com colisão) sobrepondo as bordas da trincheira — o portal fica 100% livre e toda parede é garantidamente sólida.
- **Jeito certo para Ponte:**
  1. O terreno/rio passa livremente por baixo da ponte (sem levantar o leito).
  2. A ponte é um módulo único com: tabuleiro caminhável/dirigível (camada `terrain`), guarda-corpos laterais sólidos (`world_solid`), pilares descendo **abaixo** do leito do rio e cabeceiras conectadas exatamente na altura da estrada (diferença `<= 0.02 m`, zero degrau).

---

## 3. Interiores Caminháveis (Casas, Lojas, Trailers e Motorhomes)

- **Dimensões ergonômicas mínimas** (para cápsula de jogador raio `0.35 m` / altura `1.75 m` e câmera não travarem):
  - Largura livre de porta: `>= 1.2 m` (altura `>= 2.2 m`).
  - Corredor interno caminhável: `>= 0.9–1.0 m` livre entre móveis.
  - Pé-direito interno: `>= 2.2 m` em trailers/motorhomes compactos; `>= 2.8–3.2 m` em casas/lojas (câmera em terceira pessoa precisa de folga vertical!).
- **Câmera em interiores pequenos (ex.: dentro de trailer/motorhome ou barraca):**
  - Terceira pessoa longa bate nas paredes e pula violentamente em espaços de `2×5 m`.
  - **Solução recomendada:** transição suave para **primeira pessoa** ou **câmera interna dedicada / recuo aproximado** ao entrar em espaços compactos, ou parede/teto com fade quando visto de fora.
- **Padrão específico para Trailer / Motorhome (Dirigir ↔ Acampar):**
  - **Modo Dirigindo:** o veículo usa apenas um **collider externo simplificado** (composto por 1–2 `BoxShape3D`); o jogador fica ancorado no assento (sem colisão própria competindo com o interior); todos os objetos internos (cama, fogão, xícara, mochila) são estáticos/filhos sem física livre. **Nunca** deixe `RigidBody3D` soltos dentro de um veículo em movimento (gera explosão de física no Jolt).
  - **Modo Estacionado / Acampado:** o veículo trava o freio/estabiliza (ou troca suavemente para estado ancorado), habilita o collider interno oco (piso + paredes + teto com vão de porta real) e libera a porta/degrau para o jogador entrar e interagir com cama, geladeira, fogão e armário.

---

## 4. Como Validar

- **Teste de colisão de paredes e portais (`--structure-test`):**
  - Disparar raycasts de dentro para fora contra todas as paredes de túneis/casas/trailers → **100% precisam colidir** (zero parede passável).
  - Disparar raycast/sweep de cápsula através de toda porta, boca de túnel e ponte → **100% precisam passar livres** (zero boca fechada ou obstáculo invisível).
- **Screenshots (`--shots`):** câmera entrando na boca do túnel/ponte, câmera de dentro do interior olhando para a porta e vista externa conferindo encaixe com o chão.
