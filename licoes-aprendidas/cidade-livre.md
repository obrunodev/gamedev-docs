# Lições Aprendidas — Cidade Livre

Post-mortem crítico do primeiro projeto de jogo desenvolvido com IA em **Godot 4.7** (mundo aberto 3D em blocos, tela dividida, Jolt Physics). O foco aqui é separar **acertos sólidos** de **remendos que não devemos repetir**.

---

## 1. O Que Deu Muito Certo (Manter Como Padrão)

1. **Suíte de testes CLI fora do `main.gd` (`TestRunner` + `Testar.ps1` + `--shots`):**
   - Evoluiu para ~20 modos de teste (save, options, controls, sound, map, drive, curb, autotest, bench...).
   - Testes geométricos (`--probe-ground`, `--curb-test`, `--map-test`) e inspeção visual de fotos pegaram dezenas de defeitos que seriam invisíveis em revisão de código.
2. **Pipeline de desempenho escalável:**
   - Reduziu a cidade 16×16 de `2 FPS` / `13.000 draw calls` para `350+ FPS` / `~900 draw calls` combinando: `MeshBatch`, `MultiMeshInstance3D` para árvores/props, `WorkerThreadPool` (CPU em thread → `attach()` limitado a ~4 ms/frame), `SpatialGrid` sem alocação por quadro e bolha de vida (*pooling*).
3. **Áudio espacializado sem depender de `Camera3D` no viewport raiz:**
   - Descobriu-se que `AudioStreamPlayer3D` fica mudo (`-200 dB`) em configurações com SubViewports sem `Camera3D` ativa no viewport raiz. A solução com pool fixo de `AudioStreamPlayer` em sub-barramentos estéreo com `AudioEffectPanner` + `AudioEffectLimiter` funcionou perfeitamente e foi validada medindo pico real no `AudioServer`.
4. **Persistência atômica (`.tmp` + `.bak` + troca) e isolamento por PID nos testes:**
   - Zero risco de corromper o progresso real do jogador durante desenvolvimento ou execução de testes.
5. **Descobertas práticas de CLI do Godot 4.7:**
   - `--import` obrigatório para `class_name`; evitar `--check-only --script` com autoloads; inspecionar `SCRIPT ERROR`/`Parse Error` mesmo quando exit code é `0`; nunca rodar duas instâncias do Godot em paralelo.

---

## 2. O Que Causou Mais Bugs (e Onde o Fix Foi Remendo)

### A. "100% código numa única cena (`main.tscn`)"
- **Sintoma:** arquivos gigantes (`urban_blocks.gd` atingiu **4.737 linhas**, `region_plan.gd` **2.472**, `character_model.gd` **2.307**, `player.gd` **1.992**).
- **Por que deu errado:** construir fachadas, interiores, móveis e veículos com dezenas de chamadas `MeshBatch.box(...)` e coordenadas numéricas fez a IA trabalhar "no escuro". Surgiram bugs bobos porém caros:
  - passar `true` no 4º argumento (`yaw`) de `MeshBatch.box` virou `1.0 rad` (`57,3°`) e entortou toda a geometria;
  - esquecer `bottom = true` deixou sacadas e marquises invisíveis olhando de baixo;
  - `begin_object` chamado duas vezes gerou caixas invisíveis de embasamento bloqueando passagens.
- **O que fazer diferente nos próximos jogos:** usar **cenas `.tscn` modulares + `.glb` + `Resource`** para peças e entidades; manter scripts abaixo de `~600` linhas.

### B. Grama saindo do concreto e buracos no chão
- **Sintoma:** triângulos de grama vazando nas bordas de pistas diagonais; lagos/calçadas invadidos pelo relevo; buracos na calçada em frente a comércios.
- **Causa raiz:** o terreno era uma grade discreta de `2×2 m` (`HeightMapShape3D`) e pisos/ruas eram colocados *por cima* sem uma máscara unificada. Quando `cut_ground` removia células de `4 m`, arrancava triângulos inteiros e abria buracos caminháveis; quando a pintura de pista testava só o centro da célula, vazava cor/grama nas diagonais.
- **Onde o fix foi remendo:** o projeto empilhou desvios mágicos (`late_ground` `+2 cm`, rampas `-6 mm`, água `+3 cm`, amostragem de 8 pontos do perímetro, `keep_above_ground` com embasamento escondido).
- **O que fazer diferente:** adotar uma **máscara única de superfície (`SurfaceMask`)** que governa textura/splatmap do terreno, exclusão de vegetação e áreas construídas, sem recortar triângulos do terreno em áreas caminháveis (ver [3d/terreno-agua-mascaras.md](../3d/terreno-agua-mascaras.md)).

### C. Túneis fechados com paredes "passáveis"
- **Sintoma:** boca do túnel tampada pela rampa do terreno e/ou paredes/teto dessincronizados da colisão.
- **Causa raiz:** `HeightMapShape3D` é estritamente 2.5D (uma altura por `(x, z)`). O `terrain.gd` tentou simular túnel guardando o morro original em `cover{}`, pulando células na boca com distância mágica `_at_mouth` (`2.6 m`), criando um `ConcavePolygonShape3D` separado para a tampa (`lid`) e gerando as paredes em outro módulo.
- **O que fazer diferente:** **nunca tentar furar `HeightMapShape3D`**. Esculpir trincheira aberta no terreno e encaixar um módulo 3D fechado onde visual e colisão nascem da mesma definição (ver [3d/estruturas-interiores-tuneis.md](../3d/estruturas-interiores-tuneis.md)).

### D. Física de veículos e colisões
- **Sintoma:** carros travando em rampas íngremes, degraus de `17 cm` na guia da calçada prendendo jogadores, carro estacionado atravessando parede ao saltar fora em movimento, pedestres/carros "fantasmas" no pool bloqueando passagens, vaga de garagem vizinha bloqueada por raio esférico grande demais.
- **Causa raiz:**
  - `TrafficCar` como `AnimatableBody3D` seguindo `height_at()` sem colidir com `Terrain.LAYER` funciona bem para trânsito NPC leve, mas cria conflito constante com rampas e obstáculos no carro do jogador.
  - Rampas ligavam só os dois extremos em linha reta enquanto a calçada seguia o relevo a cada `4 m`.
  - Entidades devolvidas ao pool mantinham camadas físicas/interações ligadas até o commit `6194af8`.
- **O que fazer diferente:**
  - Se dirigir o veículo do jogador é mecânica central (ex.: jogo cozy de trailer/motorhome), usar física real unificada no Jolt (`VehicleBody3D` ou `RigidBody3D` com suspensão por raycast) colidindo com o terreno.
  - Toda entidade em pool tem um único método `set_pooled(true)` que desliga física, interação, visibilidade e processamento.
  - Verificações de espaço livre usam OBB / `PhysicsShapeQueryParameters3D`, nunca raio esférico aproximado.

---

## 3. Resumo: Regras Que Nasceram Deste Projeto

Todas as correções duradouras acima foram promovidas para os guias em `core/` e `3d/`. Consulte os guias específicos em vez de copiar soluções ad-hoc do código antigo.
