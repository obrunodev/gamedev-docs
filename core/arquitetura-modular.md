# Arquitetura Modular no Godot 4.7

Baseada nas *Best Practices* oficiais do Godot 4 e nas lições aprendidas com IA. O foco é manter acoplamento baixo, coesão alta e arquivos enxutos.

---

## 1. O Equilíbrio Certo: `.tscn` + `Resource` + `RefCounted` + `.gd`

Evite os dois extremos:
- **Extremo A ("tudo no Inspector à mão"):** opaco para versionamento e difícil para a IA manter.
- **Extremo B ("100% código numa única cena `main.tscn`"):** produz monolitos de 2.000–4.700 linhas cheios de coordenadas mágicas (lição do *Cidade Livre*).

**Regra oficial do Godot 4 para escolher o tipo certo:**
1. **`Node` / Cena modular (`.tscn`):** apenas quando o elemento precisa estar na árvore de cenas (posição 2D/3D, renderização, colisão, áudio espacial, UI, ciclo `_process`).
2. **`Resource` (`.tres` ou JSON validado em `Resource`):** para dados compartilháveis e configuráveis (heróis, habilidades, itens, ondas, veículos, biomas, receitas).
3. **`RefCounted` (classe GDScript leve):** para lógica pura e estado em runtime que **não** precisa de presença espacial na cena (ex.: `Stat`, `StatModifier`, `StatusEffectInstance`, motor de simulação tática, gerador de mapa). Evita inflar a `SceneTree`.

---

## 2. Composição Sobre Herança e Limite de Tamanho

- **Prefira composição por componentes** a árvores profundas de herança (`Entity → LivingEntity → Humanoid → CombatHumanoid → ...`).
  - Exemplo: um ator compõe nós/objetos pequenos com responsabilidade única: `HealthComponent`, `StatusHandler`, `HitboxComponent`, `InteractionComponent`.
- **Meta de tamanho por script:** `150–500` linhas (teto prático recomendado: `< 600` linhas).
  - **> 550 linhas:** comece a extrair submódulos antes de acoplar a próxima feature.
  - **> 700 linhas:** alerta amarelo — avalie extrair submódulo antes de crescer mais.
  - **> 1.000 linhas:** refatore separando *dados*, *construção*, *comportamento* e *apresentação*.
- **Padrões de extração validados em escala** *(mantiveram 134/134 scripts `< 600` linhas no Cozy Nomad)*:
  - **`*Meshes` / `*AudioBank` / `*PoseHelper` / `*PersistenceHelper`:** extraia geometria procedural, síntese de áudio, poses/cosméticos e serialização assim que um controlador (`GameSession`, `PlayerAvatarRig`, veículo) encostar em `~550` linhas.
  - **Catálogo declarativo (`*Catalog`):** registre itens/props colocáveis em uma tabela `RefCounted` em vez de empilhar `if kind == ...` no manager.
  - **UI coordenadora + painéis irmãos (`*Panel` / `*Modal`):** mantenha o `CanvasLayer` pai apenas trocando abas e delegue cada aba/modal para um script próprio.
- **Separação rígida proibindo misturar:**
  - lógica de regras/combate dentro de código de UI;
  - código de testes dentro de `main.gd` (testes vivem exclusivamente em `scripts/tools/`);
  - geração geométrica 3D misturada com lógica de IA, missões ou economia.

---

## 3. Organização de Pastas Sugerida

```text
<jogo>/
├── GEMINI.md               # Regras locais enxutas do jogo (< 120 linhas)
├── project.godot
├── Testar.ps1 / Testar.sh  # Runner único de validação CLI
├── assets/                 # Modelos .glb, sprites, fontes, áudio
├── data/                   # Resources .tres / JSONs de conteúdo e balanceamento
├── docs/                   # GDD, arquitetura local e decisões específicas
├── scenes/                 # Cenas modulares (.tscn) por domínio
└── scripts/
    ├── core/               # Events, GameSettings, SaveSystem, SpatialGrid
    ├── data/               # Definições de classes Resource (UnitData, VehicleData...)
    ├── systems/            # Sistemas de domínio (simulação, clima, mapa, economia)
    ├── components/         # Componentes reutilizáveis (Health, Interaction, Inventory)
    ├── entities/           # Scripts enxutos de atores, veículos e props
    ├── ui/                 # HUD, menus, componentes visuais desacoplados
    └── tools/              # TestRunner e suítes automatizadas (nunca no jogo normal)
```

---

## 4. Desacoplamento: Sinais, `%UniqueNames`, Injeção e Autoloads

- **Chame para baixo, sinalize para cima:**
  ```gdscript
  # CERTO: pai injeta/chama filho; filho emite sinal para cima
  signal health_depleted
  @onready var sprite: Sprite2D = %BodySprite

  # ERRADO: caminho relativo frágil ou busca cega na árvore
  var hud = get_node("../../../HUD/HealthBar")
  ```
- **Unique Node Names (`%Nome`) ou `@export`:** use `%` para acessar nós internos estáveis da própria cena — nunca caminhos longos que quebram ao reorganizar hierarquias.
- **Injeção de Dependência (`setup(...)`):** faça sub-cenas funcionarem de forma independente. Se um filho precisa de uma referência externa (ex.: mapa, pool de projéteis), o pai injeta explicitamente.
- **Autoloads com parcimônia (regra oficial do Godot):**
  - Evite o anti-padrão de "God Managers" globais para tudo. Se um recurso/som/estado pertence a uma cena ou subárvore (ex.: `AudioStreamPlayer` de uma moeda ou porta), deixe-o **local** naquela subárvore.
  - Reserve Autoloads para estado genuinamente transversal que sobrevive a trocas de cena (`Events`, `GameSettings`, `SaveSystem`, `SceneTransition`).
- **Máquina de estados explícita (`enum State`):** evite múltiplos booleans concorrentes (`is_driving`, `is_sitting`, `is_in_menu`). Use função única de transição `_enter_state(next: State)` que encerra o estado anterior antes de ativar o próximo.

---

## 5. Saves Atômicos e Seguros

1. **Escrita atômica:** grave em `<arquivo>.tmp`, feche, copie o válido anterior para `<arquivo>.bak` e renomeie `.tmp` → `<arquivo>`. Nunca sobrescreva o save real diretamente.
2. **Versionamento de schema:** inclua `"version": 1` e função de migração ao carregar.
3. **Leitura defensiva:** valide tipos e valores padrão para cada campo; se corrompido, tente `.bak` e renomeie o corrompido para `.corrompido`.
4. **Isolamento em testes:** testes automatizados usam arquivos isolados por PID (`user://test_save_<pid>.json`) e apagam ao encerrar — nunca tocam no save real do jogador.
5. **Mídia fora do JSON:** nunca serializar imagens em `base64` dentro do save. Grave thumbnails reduzidos (ex.: `256×144` JPG) em `user://thumbnails/` com política **LRU** (limite fixo de arquivos em disco) e armazene apenas o caminho no JSON para manter a escrita atômica instantânea.
6. **Estados transitórios salvam no estado base seguro:** se o jogador salvar sentado, pescando ou usando uma câmera auxiliar (tripé), serialize como `"ON_FOOT"` na âncora segura de saída (`ExitAnchor`) para nunca restaurar o personagem travado.
7. **Perfis compartilhados + múltiplos modos isolados (sem multiplicar Autoloads):** quando um personagem pode jogar modos independentes (ex.: campanha vs. modo rápido/idle), mantenha um único `SaveManager` delegando a um `*RosterStore : RefCounted` com `roster_index.json` + `characters/<id>/{profile.json, mode_a.json, mode_b.json}`. Se serializar floats com `snappedf(..., 0.01)`, aplique o mesmo arredondamento ao atualizar o valor em memória para evitar falsos diffs em testes de paridade.

---

## 6. Desempenho, Interpolação e Threads

- **Physics Interpolation (2D e 3D):** ative `physics/common/physics_interpolation = true` para movimento suave em monitores 120–240 Hz mantendo física em taxa fixa (60 Hz). **Regra crítica:** ao teleportar um ator/câmera ou tirar uma entidade do pool, chame `node.reset_physics_interpolation()` para evitar "risco/arrasto" visual de um ponto a outro!
- **Hot paths (`_physics_process` de muitas entidades):** zero `get_node()` / `find_child()`, zero alocação de `Array`/`Dictionary` temporário por quadro (reutilize buffers e `SpatialGrid`).
- **Trabalho pesado (`WorkerThreadPool`):**
  - **Fase 1 (thread):** apenas cálculos puros de CPU (relevo, arrays de malha, dados). **Nunca** crie `Node`, acesse `get_tree()` ou suba textura/malha GPU dentro da thread.
  - **Fase 2 (main thread):** anexe resultados respeitando orçamento por quadro (`<= 4 ms/frame`).
- **Desmontagem limpa:** tudo registrado por uma cena/chunk precisa ser removido ao descarregar (`0` órfãos validado em teste).

---

## 7. Armadilhas Comuns de UI (`ScrollContainer` e `LineEdit`)

- **Listas verticais sem scroll horizontal:** em menus/lojas/inventários com `ScrollContainer`, defina `horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED` e ajuste a largura mínima do painel para o conteúdo caber sem barra lateral inesperada.
- **Margem contra a HUD fixa:** ancore painéis laterais e modais respeitando a altura da HUD superior/inferior (especialmente em `1280×720`) e valide sempre via `--shots`.
- **Foco em `LineEdit`:** enquanto um campo de texto tiver `has_focus()`, bloqueie atalhos globais de gameplay (`Tab`, `B`, `V`, `E`, etc.) em `_unhandled_input`, liberando o foco apenas no `Enter` ou `Esc`.
