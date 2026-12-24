# Testes e Validação para IA (Closed-Loop Harness)

A IA não enxerga a tela enquanto escreve código. Um *harness* de testes fechado — rápido, determinístico, com saída limpa e inspeção visual — é o que transforma um agente de tentativa-e-erro em engenharia confiável.

---

## 1. Arquitetura da Suíte de Testes

- **Isolamento do jogo principal:** cada suíte de teste fica em `scripts/tools/`, herdando de `TestRunner` (`templates/test_runner.gd`), carregada sob demanda apenas quando uma flag CLI é passada após `--`. Um teste quebrado nunca impede o jogo real de abrir.
- **Compilação garantida (`--check-tools`):** `main.gd` aceita `--check-tools` para carregar todos os scripts de `scripts/tools/` em headless e detectar erros de compilação/refatoração imediatamente.
- **Runner único (`Testar.ps1` / `Testar.sh`):**
  1. Verifica `.godot/global_script_class_cache.cfg` e roda `--import` se necessário (ou sempre que `-Importar` for passado, evitando chamar `godot` fora do `PATH` no Windows).
  2. Roda a checagem rápida (`--headless --quit-after 30` + `--check-tools`).
  3. **Fail-fast na compilação:** se `rapido` ou `ferramentas` falhar, aborte antes de rodar os modos pesados de `todos` (use `-ContinuarSeFalhar` apenas quando quiser forçar).
  4. Roda os modos pedidos sequencialmente.
  5. Retorna código `0` somente se **exit code == 0**, **`SCRIPT ERROR` == 0**, **`Parse Error` == 0** e **`[FALHOU]` == 0**.

### Context Engineering nos Testes (Saída Acionável)
- **Evite poluir o contexto com logs gigantes (*context rot*):** redirecione stdout/stderr completo para um arquivo temporário e imprima no terminal apenas o resumo por modo + as linhas `[FALHOU]` / `SCRIPT ERROR` / stack trace + caminho do log completo (padrão já embutido em `templates/Testar.ps1`).
- **Mensagens de falha descritivas:** toda falha de `check()` deve informar **esperado vs. obtido** e o contexto/coordenada para a IA corrigir na primeira tentativa sem adivinhação.

---

## 2. `TestRunner` Leve vs. Frameworks (`GUT` / `GdUnit4`)

| Abordagem | Melhor para | Trade-off |
|---|---|---|
| **`TestRunner` próprio** (`templates/test_runner.gd`) | Testes de integração, invariantes 3D de mapa/física, simulações longas, `--shots` e benchmarks | Zero dependências/plugins, 100% compatível com qualquer versão do Godot 4.7 |
| **`GUT` (Godot Unit Test)** | Dezenas de testes unitários de lógica pura (ex.: fórmulas de dano, `StatModifier`, sinergias e itens no 2D) | Requer plugin em `addons/gut`, CLI rápida (`godot --headless -s addons/gut/gut_cli.gd`) |
| **`GdUnit4`** | Testes de cena/UI interativos, mocking e parametrização avançada | Mais completo, porém mais pesado para configurar/atualizar entre versões do Godot |

**Recomendação prática:** comece sempre com o **`TestRunner` leve + `Testar.ps1`** (funciona no minuto 1 em 2D e 3D). Se o projeto 2D crescer para centenas de testes unitários de fórmulas/habilidades, adicione **GUT** como complemento integrado ao mesmo `Testar.ps1`.

---

## 3. Os 4 Níveis de Validação

### Nível 1 — Compilação e Smoke (sempre obrigatório)
- Rodar `.\Testar.ps1` após qualquer edição em GDScript.

### Nível 2 — Lógica Pura e Persistência (headless, segundos)
- **Simulação 2D/3D determinística:** rodar lutas, ondas, economia, receitas, ciclo dia/noite e IA com `seed` fixa (`50–100` execuções sem crash, sem `NaN`/`INF`, sem loop infinito e validando determinismo).
- **Saves e opções:** testar gravação atômica `.tmp`/`.bak`, corrupção, migração e exclusão com arquivos isolados por PID (`temp_user_path()`).
- **Ciclo de vida:** carregar e descarregar cenas/chunks garantindo `0` órfãos.
- **Guardas `headless` padronizados:** proteja chamadas dependentes de GPU, janela, cursor, input ou SFX curtos de UI com `DisplayServer.get_name() != "headless"` (ex.: `get_viewport().get_texture().get_image()`, `Input.mouse_mode`, `Input.is_mouse_button_pressed()`, `AudioStreamPlayer.play()` de feedback).
- **Submódulos `*_checks.gd`:** quando uma suíte em `scripts/tools/` encostar em `~550` linhas, extraia blocos de verificações para helpers `*_checks.gd` (ex.: `wardrobe_drive_checks.gd`), mantendo os testes também `< 600` linhas.
- **Ciclos completos, extremos de atributo e paridade com o jogador real:** ao testar zonas/loops que alternam ações (ex.: *Parry* no 1º disparo e *Backstep* no 2º), avance tempo simulado suficiente para cobrir múltiplos ciclos completos — inclusive com atributos extremos (`AGI` alta) — e alimente duelos headless de balanceamento com os stats reais produzidos pela curva de progressão (nunca presets otimistas demais que mascaram travas reais no early game).

### Nível 3 — Invariantes Geométricos e de Física
Asserts objetivos que eliminam erros espaciais antes mesmo de abrir o jogo:
- **Visual vs. Colisão (3D):** `|y_visual - y_raycast_colisao| <= 0.05 m` em estradas, pontes e pisos.
- **Máscara de superfície (3D):** `0` gramas/árvores/pedras sobre estrada, concreto, água ou área construída.
- **Paredes sólidas e portais livres (3D):** raycasts contra paredes de interiores/túneis **100% bloqueados**; sweeps por portas/bocas **100% livres**.
- **Degraus e rampas (3D):** transições suaves sem degrau acima do limite caminhável/dirigível.
- **Pools sem fantasmas:** `intersect_shape` no local antigo após `set_pooled(true)` retorna `0` colisões.

### Nível 4 — Inspeção Visual Obrigatória (`--shots=PASTA`)
- **Obrigatório sempre** que mexer em mapa, terreno, modelos 3D, sprites, animações, shaders, câmera, iluminação ou UI.
- A suíte posiciona câmeras determinísticas em estados-chave (dia, noite, interiores, bordas de pista, combate intenso, UI em `1280×720` e `1920×1080`), aguarda 2 frames e salva PNGs.
- **A IA DEVE abrir e inspecionar visualmente os PNGs gerados** antes de declarar a tarefa concluída.

---

## 4. Benchmarks e Regressão de Desempenho

- Mantenha um modo `--bench` determinístico (duração, trajeto/câmera e seed fixos) medindo: **FPS médio**, **1% piores quadros (ms)**, **draw calls** (`Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME`) e **tempo de física**.
- **Teto de FPS (`run/max_fps`) vs. `--bench`:** se o jogo limitar FPS por padrão (`project.godot` + `GameSettings.load_and_apply()`), o `--bench` deve salvar `Engine.max_fps`, definir `Engine.max_fps = 0` **depois** de instanciar e inicializar cada cena testada (antes da janela de medição) e restaurar o valor anterior ao encerrar — caso contrário, `load_and_apply()` recoloca o teto e mascara regressões reais.
- Toda correção de bug real ganha um `check()` (e foto, se visual) para impedir regressão permanente.
