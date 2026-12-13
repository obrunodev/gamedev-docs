# Testes e Validação para IA

A IA não enxerga a tela enquanto escreve código. Sem testes automatizados e capturas visuais, bugs espaciais, de física e de UI passam despercebidos até o usuário abrir o jogo. **Testes são os olhos e o cinto de segurança da IA.**

---

## 1. Arquitetura da Suíte de Testes

- **Isolamento do jogo principal:** cada suíte de teste fica em seu próprio arquivo dentro de `scripts/tools/`, herdando de `TestRunner` (`templates/test_runner.gd`).
- **Carregamento sob demanda:** `main.gd` só carrega o script de teste quando uma flag CLI é passada depois de `--` (ex.: `-- --combat-test`). Assim, um erro em um teste nunca impede o jogo real de abrir.
- **Compilação garantida (`--check-tools`):** `main.gd` suporta `--check-tools`, que carrega (`load()`) todos os scripts em `scripts/tools/` em modo headless para garantir que nenhum teste quebrou por refatoração.
- **Runner único (`Testar.ps1` / `Testar.sh`):**
  1. Verifica se `.godot/global_script_class_cache.cfg` está atualizado (se não, roda `--import`).
  2. Executa a **checagem rápida** (`--headless --quit-after 30` + `--check-tools`).
  3. Executa os modos pedidos sequencialmente.
  4. Retorna código `0` somente se **exit code == 0**, **`SCRIPT ERROR` == 0**, **`Parse Error` == 0** e **`[FALHOU]` == 0**.

---

## 2. Os 4 Níveis de Validação

### Nível 1 — Compilação e Smoke (sempre obrigatório)
- Rodar `.\Testar.ps1` (sem argumentos) após qualquer edição em GDScript.
- Garante que o jogo inicia sem erro de parse/script e que todas as ferramentas de teste compilam.

### Nível 2 — Lógica Pura e Persistência (headless, segundos)
- **Simulação 2D/3D determinística:** rodar lutas, ondas, economia, receitas, dia/noite, inventário e IA em headless com seed fixa (ex.: 50–100 batalhas sem crash, sem `NaN`, sem loop infinito).
- **Saves e opções:** testar gravação `.tmp`/`.bak`, corrupção de arquivo, migração de versão e exclusão usando arquivos isolados por PID.
- **Ciclo de vida / Memória:** carregar e descarregar cenas/chunks e confirmar `0 órfãos` nos registros globais.

### Nível 3 — Invariantes Geométricos e de Física (o antídoto para bugs de mapa)
Sempre escreva asserts objetivos que capturem os erros clássicos da IA:
- **Visual vs. Colisão (3D):** amostrar pontos do piso/estrada/ponte e confirmar que `|y_visual - y_raycast_colisao| <= tolerancia` (ex.: `0.05 m`).
- **Máscara de superfície (3D):** confirmar que **0** árvores/gramas/pedras foram geradas em células marcadas como estrada, concreto, água ou interior.
- **Degraus e rampas (3D):** varrer transições de calçada/ponte/estrada confirmando que não existe degrau abrupto acima do limite caminhável/dirigível.
- **Acessibilidade (2D e 3D):** validar via BFS/*flood-fill* ou navegação que áreas jogáveis estão conectadas e sem áreas inacessíveis ou presos em obstáculos.
- **Pools sem fantasmas:** devolver entidades ao pool e confirmar via query física que nenhuma colisão residual permanece ativa.

### Nível 4 — Inspeção Visual Obrigatória (`--shots=PASTA`)
- **Quando é obrigatório:** qualquer alteração em mapa, terreno, estradas, construções, veículos, câmera, iluminação, shaders, animações, sprites ou UI/HUD.
- **Como fazer:**
  1. O teste posiciona câmeras fixas determinísticas (ou usa a câmera real do jogo em estados-chave: dia, noite, menu, combate, interior, resolução 16:9 e ultrawide).
  2. Aguarda 2 frames de renderização (`await get_tree().process_frame` × 2) e salva PNG via `get_viewport().get_texture().get_image().save_png(...)`.
  3. **A IA DEVE abrir e inspecionar visualmente os PNGs gerados** (usando `read_file` na imagem) antes de declarar a tarefa concluída!
  4. Conferir explicitamente nas imagens: sobreposições, grama atravessando piso, texto cortado/estourando caixa, objetos flutuando, buracos no chão, z-fighting ou iluminação quebrada.

---

## 3. Benchmarks e Regressão de Desempenho

Quando o projeto crescer (muitos objetos 3D, partículas 2D ou ondas com dezenas de unidades):
- Mantenha um modo `--bench` determinístico (duração fixa, câmera fixa ou trajeto fixo, seed fixa).
- Registre métricas mínimas: **FPS médio**, **1% piores quadros (ms)**, **draw calls** (`Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME`) e **tempo de física/processo**.
- Compare antes/depois em mudanças estruturais de renderização ou IA.

---

## 4. Regras de Ouro ao Escrever Testes

- Todo assert verificável passa por `check(condicao, "descricao clara")` — nunca apenas `print()` esperando leitura manual.
- Toda vez que um bug real for corrigido, adicione um `check()` (e foto, se visual) cobrindo aquele caso para que ele nunca volte.
- Use seeds fixas (`RandomNumberGenerator` próprio com `seed` explícita) para eliminar flakiness.
- Se um teste precisa de janela real (screenshots, `AudioServer` pico real), documente no `Testar.ps1` sem `--headless`; testes puramente lógicos/físicos ficam com `--headless` para rodar rápido.
