# Arquitetura Modular no Godot 4.7

Como estruturar um jogo para que tanto humanos quanto agentes de IA consigam evoluir features sem criar arquivos gigantes nem acoplamentos frágeis.

---

## 1. O Equilíbrio Certo: Cenas (`.tscn`) + Dados (`Resource`) + Código (`.gd`)

Evite os dois extremos:
- **Extremo A ("tudo no Inspector à mão"):** difícil para a IA inspecionar, versionar e reproduzir.
- **Extremo B ("100% código numa única cena `main.tscn`"):** gera scripts de 2.000–4.700 linhas cheios de coordenadas hardcoded e matemática manual de primitivas (lição direta do *Cidade Livre*).

**Regra recomendada no Godot 4.7:**
1. **Cenas pequenas e modulares (`.tscn`)** para entidades reutilizáveis (personagens, unidades, veículos, props, peças de acampamento, painéis de UI). Em Godot 4, `.tscn` é texto legível, fácil de revisar em `git diff` e permite compor visual + colisão + pontos de âncora (`Marker2D` / `Marker3D`) no mesmo lugar.
2. **`Resource` tipado (`.tres` ou JSON validado em `Resource`)** para conteúdo e balanceamento (heróis, habilidades, itens, ondas, veículos, receitas, biomas). Nunca espalhe tabelas de balanceamento dentro de `if/match` em scripts de lógica.
3. **Scripts focados (`.gd`)** para sistemas, regras de negócio, máquinas de estado e geração procedural.

---

## 2. Limite de Tamanho e Responsabilidade Única

- **Meta por arquivo:** `150–500` linhas.
- **Alerta amarelo:** `> 700` linhas — antes de adicionar outra feature no arquivo, avalie extrair um submódulo.
- **Alerta vermelho:** `> 1.000` linhas — refatore dividindo por responsabilidade (ex.: *dados* vs *construtor* vs *comportamento* vs *renderização*).
- **Proibido misturar:**
  - lógica de simulação/regras dentro de código de UI;
  - lógica de testes dentro de `main.gd` (testes vivem exclusivamente em `scripts/tools/`);
  - geração de geometria 3D misturada com lógica de IA/missão/economia.

---

## 3. Organização de Pastas Sugerida

```text
<jogo>/
├── GEMINI.md               # Regras locais enxutas do jogo
├── project.godot
├── Testar.ps1 / Testar.sh  # Runner único de validação CLI
├── assets/                 # Modelos .glb, sprites, fontes, áudio (organizados por tipo)
├── data/                   # Resources .tres / JSONs de conteúdo e balanceamento
├── docs/                   # GDD, arquitetura local e decisões específicas deste jogo
├── scenes/                 # Cenas modulares (.tscn) organizadas por domínio
└── scripts/
    ├── core/               # Events, GameSettings, SaveSystem, SpatialGrid, utilitários
    ├── systems/            # Sistemas de domínio (combate, clima, economia, mapa...)
    ├── entities/           # Scripts de atores, unidades, veículos, props
    ├── ui/                 # HUD, menus, componentes visuais desacoplados
    └── tools/              # TestRunner e suítes automatizadas (nunca importados no jogo normal)
```

---

## 4. Desacoplamento, Sinais e Máquinas de Estado

- **Chame para baixo, sinalize para cima:** o nó pai mantém referências tipadas dos filhos e chama métodos neles; filhos emitem sinais tipados para avisar o pai.
- **Nunca use caminhos frágeis** como `get_node("../../HUD/LifeBar")`. Injete dependências (`setup(...)`) ou use um sinal no autoload `Events`.
- **Autoloads mínimos:** mantenha apenas globais genuinamente transversais (ex.: `Events`, `GameSettings`, `AudioManager`). Não transforme autoload em "depósito de variáveis globais" do gameplay.
- **Máquina de estados explícita (`enum State`):** qualquer ator, UI complexa ou fluxo de tela deve ter estados explícitos com função única de transição (`_enter_state(next: State)`) que limpa o estado anterior antes de ativar o próximo. Evite múltiplos booleans concorrentes (`is_driving`, `is_sitting`, `is_in_menu`, `is_dead`).

---

## 5. Saves Atômicos e Seguros

Todo sistema de persistência (`SaveSystem` / `Profiles`) deve seguir estas regras:
1. **Escrita atômica:** grave em `<arquivo>.tmp`, faça `flush`/feche, copie o arquivo válido anterior para `<arquivo>.bak` e renomeie `.tmp` → `<arquivo>`. Nunca sobrescreva o save real diretamente.
2. **Versionamento de schema:** inclua `"version": 1` no topo do JSON/Resource e migre versões antigas ao carregar.
3. **Leitura defensiva:** valide tipos e valores padrão para cada campo (trate campo ausente, `null` ou tipo errado sem crashar; se corrompido, tente `.bak` e renomeie o corrompido para `.corrompido`).
4. **Isolamento total em testes:** testes automatizados **nunca** escrevem no arquivo real do jogador — usam caminho temporário com PID (`user://test_save_<pid>.json`) e apagam ao encerrar.

---

## 6. Desempenho por Design (Sem Otimização Prematura Cega)

- **Hot paths (`_process` / `_physics_process` de muitas entidades):**
  - Zero `get_node()` / `find_child()` por quadro.
  - Zero alocação de `Array`/`Dictionary` temporário por quadro em loops de dezenas/centenas de entidades (reutilize buffers e `SpatialGrid`).
- **Trabalho pesado em segundo plano (`WorkerThreadPool`):**
  - **Fase 1 (thread):** apenas cálculos puros de CPU (heightmap, arrays de malha, empacotamento de dados). **Nunca** crie `Node`, acesse `get_tree()` ou suba textura/malha GPU dentro da thread.
  - **Fase 2 (main thread):** apenas anexe os resultados prontos respeitando um orçamento por quadro (ex.: `<= 4 ms/frame`).
- **Desmontagem limpa (streaming / troca de cena):** tudo que um chunk ou fase registra em sistemas centrais precisa ser removido ao descarregar (valide com teste de `0 órfãos`).
