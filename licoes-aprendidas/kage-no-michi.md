# Lições Aprendidas — Kage no Michi (MVP + Ciclos 1 e 2)

Post-mortem do **Kage no Michi** (**Issues `#1`–`#35`**, Action RPG 2D Top-Down 3/4, Godot `4.7.2-stable`, Forward Plus, GDScript estaticamente tipado), abrangendo MVP, 4 ondas pós-MVP, overhaul visual 16-bit/32×4, simplificação de modos com **Perfis (6 slots) + Mundo Aberto + Modo Rápido / Idle** e controle de FPS.

---

## 1. Métricas Consolidadas (Após `#35` + Limite de FPS)

| Métrica / Aspecto | Resultado Final |
| --- | --- |
| Issues concluídas e fechadas | **35 / 35** (`#1`–`#16` MVP · `#17`–`#28` Ciclo 1 · `#29`–`#35` Ciclo 2) |
| Scripts `> 600` linhas em `src/` | **2 remanescentes** em `world_sim` legado (`world_generator.gd` `977`, `sim_tick_engine.gd` `976`) — **0 novos scripts `> 600`** nos Ciclos 1 e 2 (e 2 hotspots de Academia eliminados na `#29`) |
| Autoloads globais | **6 / 6** mantidos do início ao fim (`EventBus`, `DataRegistry`, `GameClock`, `AudioManager`, `WorldSim`, `SaveManager`) |
| Suíte automatizada (`Testar.ps1 todos`) | **16 / 16 modos PASS** (`0` `SCRIPT ERROR`, `0` `Parse Error`, `0` nós órfãos) |
| Benchmark (`--bench`, sem teto de FPS) | **~145 fps** (`6.89–6.91 ms` em Mundo Aberto e Arena 2v2); runtime padrão limitado em **60 FPS** com seletor (`60 / 120 / Sem limite`) |
| Execução do Ciclo 2 (`#29`–`#35`) | **7 subagentes limpos em sequência** sob uma conversa coordenadora (`/grill-me` → plano → 7 issues → 7 merges `--no-ff`) |

---

## 2. O Que Deu Muito Certo (Promovido a Padrão)

1. **Orquestração "Coordenador + 1 Subagente Limpo por Issue (Sequencial)":**
   - A entrevista `/grill-me` fechou todas as 12 decisões de design em `docs/plano-modos-e-idle.md` antes de abrir `#29`–`#35`.
   - Cada issue rodou em um **subagente limpo** (contexto zerado = zero *context rot*), estritamente **sequencial** para respeitar a regra de nunca rodar 2 instâncias do Godot em paralelo.
   - Cada subagente retornou um bloco fixo de *handoff* (commits, contagem de linhas dos arquivos críticos e contratos públicos prontos) que foi injetado no prompt do subagente seguinte.
2. **Motor de Combate e IA Únicos Compartilhados Entre Modos (Drivers Plugáveis):**
   - Mundo Aberto, Modo Rápido/Idle e Arena compartilham exatamente o mesmo `CombatantBody`, `CombatFormulas`, `WeaponController` e `UtilityAIBrain`.
   - Comportamentos novos (auto-treino da Vila Hub, caminhada automática entre salas de corredor, NPCs pacíficos) foram implementados apenas trocando o **driver no `ControlRouter`** (`PlayerInputDriver`, `PlayerAutopilotDriver`, `QuickAutoTrainDriver`, `CorridorAutoWalkHelper`, `CalmNpcDriver`) — zero duplicação de IA e balanceamento 1:1 entre todos os modos.
3. **Perfis Compartilhados + Saves Isolados por Modo Sem Novo Autoload:**
   - Em vez de criar um 7º Autoload, o `SaveManager` delegou a persistência para classes `RefCounted` puras (`CharacterRosterStore`, `CharacterProfile`, `QuickModeState`) estruturadas em `roster_index.json` + `characters/<id>/{profile.json, open_world.json, quick_mode.json}` com escrita atômica `.tmp`/`.bak`/`.corrompido` e isolamento por PID (`set_saves_dir_override`).
   - Até no modo Hardcore do Mundo Aberto, apagar `open_world.json` preserva intactos `profile.json` e `quick_mode.json`.
4. **Remoção Limpa de Escopo Obsoleto Reduz Dívida Técnica:**
   - Desligar e remover completamente Cutscene Inicial e Academia (`#29`) eliminou imediatamente **2 dos 4 últimos scripts `> 600` linhas** do projeto (`academy_scene_controller.gd` e `academy_controller.gd`), simplificando o onboarding direto como Genin e destravando o Ciclo 2.
5. **Simulação Headless de Balanceamento + TTK por Tier:**
   - Criar um verificador headless (`corridor_balance_checks.gd`) que calcula horas acumuladas, razão de EXP Corredor vs. Vila (`3.38×–5.31×`) e executa combates reais IA vs. IA nos Tiers 1, 3, 5 e 8 pegou bugs reais de escalonamento (one-shots em alto tier e convenção de `StatModifier.percent_mult`) antes de ir para a `main`.
6. **Inspeção Visual Obrigatória (`--shots`) Pegou Defeitos Reais em Todas as Issues de UI/Mapa:**
   - `#30`: `Sprite2D` com `z_index > 0` dentro de cards vazando por cima de modais.
   - `#32`: telhado de loja encostando na HUD, bonecos cobrindo pips de nível, placas de portão atrás do jogador e anel amarelo residual de telegraphing ao cancelar auto-treino.
   - `#33`: piso xadrez ruidoso, toast invadindo a arena e enquadramento da sala do Chefe (resolvido com câmera multi-alvo `[player, boss]`).
   - `#34`: auras circulares verticais cortadas dentro de cards `44×72` (resolvido convertendo para elipses Top-Down 3/4 no chão).

---

## 3. Armadilhas Reais Descobertas no Godot 4.7 2D (e Como Evitar)

1. **`Sprite2D` com `z_index > 0` embutido em UI (`Control`) vaza sobre modais no mesmo `CanvasLayer`:**
   - **Causa:** nós `Node2D`/`Sprite2D` (ex.: preview ao vivo de Paperdoll dentro de cards de seleção) com `z_index > 0` desenham acima de `ColorRect`/`PanelContainer` irmãos na mesma camada de canvas.
   - **Solução:** renderize todo modal/overlay em um **`CanvasLayer` dedicado de camada superior** (`ModalLayer`, `layer = 20`) acima da HUD/tela (`layer = 10`).
2. **Instância liberada (`source_body`) em projéteis voando durante limpeza de entidades:**
   - **Causa:** limpar cadáveres/inimigos ao avançar de sala enquanto um projétil ainda está ativo faz o raycast anti-tunneling ou callback de colisão ler `source_body` já destruído (`SCRIPT ERROR: Previously freed`).
   - **Solução:** proteja todo acesso ao emissor de projéteis/AoE com `is_instance_valid(source_body)` em `_check_anti_tunneling_ray`, `_on_body_entered`, `_on_area_entered` e `_build_payload`.
3. **Semântica ambígua de `StatModifier.Type.PERCENT_MULT` (fator direto vs. delta):**
   - **Causa:** passar `mult - 1.0` para um helper que aplica multiplicação direta (ou vice-versa) gerou HP/dano distorcidos em chefes de corredor.
   - **Solução:** padronize e teste unitariamente a convenção (ex.: `0` drift em 100 ciclos de `add`/`remove_by_source`) e use fábricas com nome explícito (`percent_mult(factor, source)` vs. `percent_add(delta, source)`).
4. **Canal visual transitório sobrescrevendo cosmético/aura persistente:**
   - **Causa:** um sincronizador chamado a cada frame (`CombatVisualSync.update_visuals`) desligando `set_aura_state(false)` quando o ator não está canalizando apagava auras permanentes de Badge/equipamento.
   - **Solução:** separe explicitamente `set_aura_state(...)` (transitório: foco/carga/imbuimento) de `set_persistent_aura(...)` (permanente: Badge/item), restaurando o canal persistente automaticamente ao fim do efeito transitório.
5. **Limite de FPS (`run/max_fps = 60` + `GameSettings`) mascarando o `--bench`:**
   - **Causa:** chamar `Engine.max_fps = 0` apenas no início do `PerfBenchTest` é sobrescrito quando a cena instanciada (`world_root.tscn`, `combat_arena.tscn`) chama `GameSettings.load_and_apply()` e reaplica `Engine.max_fps = 60` (fazendo o benchmark cravar em `16.67 ms / 60 fps`).
   - **Solução:** no `--bench`, salve `prev_max_fps`, aplique `Engine.max_fps = 0` **imediatamente após instanciar e inicializar cada cena alvo** (antes de medir os quadros) e restaure `Engine.max_fps = prev_max_fps` antes de encerrar.
6. **Diferença de ponto flutuante entre memória e reload de JSON (`snappedf`):**
   - **Causa:** serializar `float` com `snappedf(val, 0.01)` enquanto o estado em RAM guarda precisão completa gerou falsas divergências em testes estritos de paridade/isolamento após recarregar do disco.
   - **Solução:** aplique o mesmo `snappedf(..., 0.01)` ao atualizar valores cumulativos serializados (`global_xp`, `masteries`) ou compare com tolerância explícita (`is_equal_approx` / `0.02`).
7. **Reset completo de estados visuais transitórios ao trocar driver do `ControlRouter`:**
   - **Causa:** ao interromper o driver de auto-treino no meio de uma carga/telegraphing, o anel de aviso no personagem permanecia desenhado após devolver o controle manual.
   - **Solução:** toda saída de driver temporário (`exit_station`, troca de modo) deve chamar limpeza explícita (`set_telegraph(false, ...)`, `queue_redraw()`).
8. **Auto-ações com impulso físico (Backstep / Rush) expulsando o ator de zonas delimitadas:**
   - **Causa:** um *backstep* com `AGI` alta percorre `60–80 px` (e se alinhado à mira dispara dash frontal de `495 px/s`), jogando o personagem para fora de uma zona circular de treino (`radius = 46 px`) e cancelando o auto-treino logo na 1ª esquiva. Além disso, o teste inicial rodava apenas `0.7s` (antes do 2º disparo, que era o primeiro *backstep*).
   - **Solução:** direcione a esquiva atravessando o centro da zona (garantindo `dot(hop_dir, aim_dir) <= 0` para não virar dash frontal), aplique contenção suave no raio interno em `_physics_process` apenas enquanto o driver automático estiver ativo (liberando no mesmo frame ao receber `WASD`) e teste múltiplos ciclos completos em `AGI` alta (`180+`).
9. **Acumulador de texto flutuante zerado abaixo do limiar de exibição:**
   - **Causa:** em ticks periódicos de texto flutuante (`1.25s`), o ganho de maestria (`0.007`) ficava abaixo do filtro `>= 0.05` e o código zerava `_pending_mastery_float = 0.0` incondicionalmente — fazendo o feedback visual de maestria nunca aparecer.
   - **Solução:** só zere um acumulador de feedback quando o valor for efetivamente exibido; em progressões longas (`1→100`), prefira curvas *front-loaded* (início rápido `1→20`, desacelerando suavemente até `100`) e barras por nível (`0..1`, `Nv.X (Y%)` com `floorf`) em vez de barras `0..100` que parecem paradas no começo.
10. **Clareza de progressão em modos Idle/Hub (Estação vs. Skill, Pausa e Nível Recomendado):**
   - **Causa:** rotular uma estação com `Raio · Nv.1` confundia upgrade da estação com nível da maestria; parar o auto-treino ao abrir Ficha/Opções/Loja quebrava o fluxo idle; faltar `Nv. Rec.` nas passagens físicas entre salas deixava o jogador sem saber se estava fraco ou no caminho certo.
   - **Solução:** diferencie rótulos (`Est. Nv.X` vs. `M. X.X` ao vivo no banner), mantenha o auto-treino rodando com modais abertos (travando apenas o cancelamento por `WASD` enquanto o modal tem foco) e derive `Nv. Rec. X+` data-driven (com cor verde/amarela/vermelha em tempo real) diretamente nos portões e barreiras entre salas.
11. **Paridade entre estado real do jogador e presets de teste de balanceamento:**
   - **Causa:** o teste headless de duelo do Corredor 1 usava preset `Lv 8 / attr 18 / mastery 18`, enquanto um jogador real no Nível 8 chegava com `mastery ~2.5` (7× menor que o chefe de `mastery 18.5`).
   - **Solução:** derive os presets de teste de combate a partir dos valores reais produzidos pela simulação de carreira (`attr` e `mastery` alcançáveis naquela janela de tempo) em vez de arbitrar valores simétricos.
