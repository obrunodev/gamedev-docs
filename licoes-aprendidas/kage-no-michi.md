# Lições Aprendidas — Kage no Michi (MVP + Ciclos 1, 2 e 3)

Post-mortem consolidado do **Kage no Michi** (**Issues `#1`–`#42`**, Action RPG 2D Top-Down 3/4, Godot `4.7.2-stable`, Forward Plus, GDScript estaticamente tipado), abrangendo MVP, 4 ondas pós-MVP, overhaul visual 16-bit/32×4, simplificação de modos com **Perfis (6 slots) + Mundo Aberto + Modo Rápido / Idle**, Combate em Grupo, UI Feudal, Paperdoll V2.2/V2.5 & Guarda-Roupa, e o **Ciclo 3 completo (`#36`–`#42`: Combate Anime, Power Fantasy Qualitativo, Mapas 47-Tile, Normal Maps 2D *Stepped*, Arena Viva e Pipeline Híbrido Oklab)**.

---

## 1. Métricas Consolidadas (Após `#42` — Fechamento do Ciclo 3)

| Métrica / Aspecto | Resultado Final |
| --- | --- |
| Issues concluídas e fechadas | **42 / 42** (`#1`–`#16` MVP · `#17`–`#28` Ciclo 1 · `#29`–`#35` Ciclo 2 · `#36`–`#42` Ciclo 3) |
| Scripts `> 600` linhas em `src/` e `tools/` | **2 remanescentes** em `world_sim` legado (`world_generator.gd` `977`, `sim_tick_engine.gd` `976`) — **0 novos scripts `> 600`** ao longo dos Ciclos 1, 2 e 3 (e 2 hotspots de Academia eliminados na `#29`) |
| Autoloads globais | **6 / 6** mantidos do início ao fim (`EventBus`, `DataRegistry`, `GameClock`, `AudioManager`, `WorldSim`, `SaveManager`) |
| Suíte automatizada (`Testar.ps1 todos`) | **17 / 17 modos PASS** (incluindo `ciclo3` com 170 checks, `0` `SCRIPT ERROR`, `0` `Parse Error`, `0` nós órfãos, 33 PNGs `--shots` validados) |
| Benchmark (`--bench`, sem teto de FPS) | **~145 fps** (`world_open: 6.88 ms / p99 8.21 ms / 145 fps`, `arena_2v2: 6.94 ms / p99 10.25 ms / 144 fps`) com **11 shaders `canvas_item`**, PostFX Anime, Normal Maps 2D *stepped* e sombras de nuvens ativos; runtime padrão limitado em **60 FPS** (`60 / 120 / Sem limite`) |
| Execução dos Ciclos 2 e 3 (`#29`–`#42`) | **14 subagentes limpos em sequência** (7 no Ciclo 2 + 7 no Ciclo 3) sob conversa coordenadora (`/grill-me` → plano fechado → 1 branch/subagente/issue → merges `--no-ff`), zero *context rot* |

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
   - `#42`: rótulos flutuantes de desbloqueio de técnica sobrepostos em cena encenada de combate (`32_ciclo3_melee_echo_and_postfx.png`) e copa da cerejeira levemente cortada atrás do banner de vila (`33_ciclo3_night_normal_maps_props.png`), corrigidos antes do fechamento.
7. **PostFX Anime Cirúrgico Sem Novo Autoload e Sem Congelar no Hitstop (`PostFxLayer` `layer = 8`):**
   - Montar `PostFxLayer.attach_to_scene(host)` em `CanvasLayer` `layer = 8` (abaixo da HUD `10` e modais `20`, acima da atmosfera `layer = 5`) usando tempo real (*wall-clock* `Time.get_ticks_usec()`) garante que *Impact Frames* (1–2 frames), *Shockwave* radial e *Speed Lines* continuem suaves mesmo quando `Engine.time_scale` cai para `0.05` durante Hitstop ou câmera lenta de derrota — com toggles de acessibilidade persistidos em `GameSettings`.
8. **Normal Maps 2D + Luz *Stepped* a Custo Quase Zero de FPS (`~145 fps` Mantidos):**
   - Gerar `*_n.png` em build-time (Sobel clamped por célula `32×32` em atlases para zero bleed), empacotar via `CanvasTexture` com cache estático (`NormalMapHelper`), usar `light()` cel-quantizada em 4 degraus (`pixel_stepped_light.gdshader` + `env_foliage_wind.gdshader`) e configurar `PointLight2D` com `height = 24–30 px` + `SHADOW_FILTER_NONE` entregou profundidade 2D real à noite e em salas de chefe mantendo `6.88–6.94 ms / 144–145 fps` no `--bench`.
9. **Pipeline Híbrido Local de Pixel Art em GDScript Headless (`Oklab + Hidden-Grid + CuratedManifest`):**
   - Implementar o sanitizador (`tools/pixel_pipeline/`: `ChromaKeyCleaner`, detecção de *Hidden-Grid*, *voting downscale*, quantização perceptual **Oklab** na paleta feudal de 32 cores, alpha hard-threshold `0/255` e `NormalMapGen`) diretamente em GDScript headless eliminou dependências externas/Python e permitiu auditar os 19 props/prédios orgânicos dentro da própria suíte `Testar.ps1`.
   - Proteger a lista de assets curados via **`CuratedManifest`** dentro de `GenCanvas.save_png` impediu definitivamente que rodar `generate_placeholders.gd` destrua arte curada ou seus `*_n.png`.
10. **Escalabilidade Comprovada do Padrão "Coordenador + Subagentes Limpos Sequenciais" (14/14 Issues):**
    - Repetir o protocolo `/grill-me` → plano fechado (`docs/plano-ciclo-3-combate-e-arte.md`) → 7 subagentes limpos sequenciais (`#36`→`#42`) manteve **0 novos scripts `> 600` linhas** (inclusive reduzindo `combatant_body.gd` de `598` para `536` linhas ao extrair `CombatAwakeningComponent` e `MeleeMasteryFX`), **0 regressões** nos modos antigos e **17/17 PASS** no fechamento.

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
12. **Referência de `Node2D` liberado (`previously freed`) passada a parâmetro tipado no Godot 4.7:**
   - **Causa:** sensores de percepção cacheados a ~10 Hz (`incoming_projectile`, `nearest_enemy`) podem apontar para um projétil já liberado (`queue_free()`) entre um scan e o próximo frame de física; no Godot 4.7, `if proj != null:` é verdadeiro para instância liberada e repassá-la para `func foo(p: Node2D)` lança `SCRIPT ERROR: Invalid type ... (previously freed)`.
   - **Solução:** sanitize toda referência de nó cacheada no início do tick com `var valid: Node2D = raw if is_instance_valid(raw) else null` antes de chamar funções tipadas.
13. **`Engine.get_physics_frames() / physics_ticks_per_second` dessincroniza sob `Engine.time_scale != 1.0`:**
   - **Causa:** em testes headless acelerados (`Engine.time_scale = 4.0` ou `8.0`) ou câmera lenta/hitstop, `Engine.time_scale` escala o `delta` de `_physics_process`, mas `physics_frames` continua incrementando 1 por tick — fazendo cooldowns baseados em `physics_frames / 60.0` durarem `4×–8×` mais tempo de jogo do que o esperado.
   - **Solução:** avance um relógio estático deduplicado por frame físico (`if pf != _last_phys_frame: _last_phys_frame = pf; _sim_time += delta`) em `CombatEngagementDirector.advance_clock(delta)`, mantendo 100% de paridade com `time_scale`.
14. **Fast-path de 1v1 atropelando graça pós-abate (`kill_grace_until`) quando um grupo encolhe para 1 sobrevivente:**
   - **Causa:** ao abater o penúltimo inimigo de um trio, o board do diretor de combate caía para `attackers_count == 1` e entrava no atalho livre de 1v1 no frame seguinte, permitindo que o último inimigo atacasse `0,13s` após o abate.
   - **Solução:** avalie `if sim_now < board.kill_grace_until: return false` **antes** do fast-path `attackers_count <= 1` tanto em `query_assignment` quanto em `try_claim_attack_commit`.
15. **Seleção de alvo por menor distância pura + fumaça geram "dependência de sorte" em 1×3 sob tokens rotativos:**
   - **Causa:** quando o piloto automático (`F1`) golpeava o Inimigo A até ~10% HP e o *knockback* o afastava alguns pixels, a percepção trocava imediatamente para o Inimigo B (100% HP), mantendo os 3 inimigos vivos simultaneamente até o fim da luta; além disso, `randf_range` global em `_ready()` (`_perception_accum`, `_strafe_sign`) introduzia variação não determinística em testes com seed fixa.
   - **Solução:** aplique **foco tático em alvos feridos** (desconto de distância efetiva proporcional a `1.0 - hp_ratio`) + **histerese de alvo** (`-28 px` no alvo anterior), pressione para dentro do raio de visão curta (`34 px`) quando um inimigo próximo usar bomba de fumaça, e fixe `_perception_accum` + `_strafe_sign` em testes determinísticos multi-seed.
16. **Nível Recomendado subestimado em salas multi-inimigo e testes de balanceamento restritos a chefes 1v1:**
   - **Causa:** somar apenas `+0` / `+1` de poder para salas 1×2 / 1×3 e ignorar a conversão real de `power_tier → atributos` do `CorridorEnemyFactory` fazia o guia recomendar `Nv. 6 / 18 / 34` enquanto salas 1×3 tinham ameaça efetiva de `Nv. 8 / 24 / 41`; e a suíte de balanceamento só simulava chefes 1v1.
   - **Solução:** calcule o `Nv. Rec.` diretamente com a mesma fórmula de atributos da factory + multiplicador empírico de grupo (`GROUP_THREAT_ALPHA = 0,255`, `BETA = 0,78`) + `hp_mult` calibrado em ondas 2u/3u/4u, validando salas 1×3 reais em múltiplas seeds (`group_combat_checks.gd`) e isolando o palco de testes (incluindo paredes residuais como `StaticBody2D`) antes de rodar arenas extras.
17. **Inimigos com `learn_tracker.enabled = false` ainda desbloqueando técnicas via `unlock_system` no meio do combate:**
   - **Causa:** `CorridorEnemyFactory` desativava `learn_tracker.enabled = false` para manter o kit fixo de cada onda, mas os hooks de acerto/skill/parry/observação (`_on_melee_target_hit`, `_on_skill_released`, `_on_world_skill_cast`, `_handle_perfect_parry`) checavam apenas `unlock_system != null` sem validar `learn_tracker.enabled`. No primeiro golpe, inimigos com maestria `>= 10..80` desbloqueavam técnicas fantasma fora do kit (*Rasengan*, *Meteoro*, *Corte Dimensional*) e corrompiam completamente o balanceamento dos corredores.
   - **Solução:** proteja todo trigger automático de `unlock_system` (milestones e observação) atrás de `learn_tracker != null and learn_tracker.enabled`, e valide nos testes de combate as fontes reais de dano (`hurt_taken` por atacante + habilidade) para expor vazamentos de kit.
18. **Status acumulável (`SANGRAMENTO`) somando DPS infinitamente após atingir o teto de stacks:**
   - **Causa:** `StatusHandler.apply_status` limitava `next_stacks = mini(3, prev_stacks + 1)`, mas aplicava `+ dps * 0.50` sempre que `prev_stacks > 0`, sem checar `next_stacks > prev_stacks`. Em lutas 1×3 contra 3 inimigos com lâminas, o Sangramento subia de `8 DPS` até o teto absoluto de `36 DPS` (~`500` de dano verdadeiro em 15s).
   - **Solução:** só escale o DPS quando um novo stack for realmente adicionado (`prev_stacks > 0 and next_stacks > prev_stacks`); no teto de stacks, reaplicações renovam apenas a duração (`maxf(existing_dps, dps)`). Combine com percepção de armadilhas (`shinobi_traps`) em `CombatPerception` para evitar que a IA pise em bombas sem reagir.
19. **Shaders de deslocamento de UV em spritesheets (`32×4`) vazando pixels da célula vizinha:**
   - **Causa:** aplicar deslocamento horizontal de onda (`sin(TIME + UV.y)`) diretamente em `UV` global num `Sprite2D` com `hframes = 32, vframes = 4` faz a leitura cruzar a borda da célula e puxar pixels do frame seguinte (ou de outra direção!).
   - **Solução:** converta para coordenadas locais da célula (`vec2 cell_uv = fract(UV * vec2(32.0, 4.0))`), aplique a âncora nos ombros (`cell_uv.y > 0.45`) e faça `clamp` estrito dentro do sub-retângulo da célula original (`[cell_min + half_px, cell_max - half_px]`) antes de amostrar `TEXTURE` (padrão usado em `cloth_flutter.gdshader`).
20. **Props destrutíveis distraindo a IA ou deixando colisão/hurtbox fantasma após quebrar:**
   - **Causa:** colocar objetos quebráveis em `&"combatants"` ou com `team_id` hostil faz a `UtilityAIBrain` desperdiçar jutsus em caixas/pilares; esquecer de desativar `Hurtbox` e `StaticBody2D` no mesmo frame trava *Auto-Walk* e gera hits duplicados.
   - **Solução:** use `team_id` neutro dedicado (`98`), **nunca** adicione ao grupo `&"combatants"`, desative `collision_layer = 0`, `Hurtbox.monitoring/monitorable = false` e remova de `&"hurtboxes"` imediatamente ao transitar para `BROKEN` (mantendo o sprite em destroços `z_index = -4`).
21. **Efeitos atrasados (Eco de Corte) com `get_tree().create_timer()` vazando callbacks ou órfãos em troca de cena:**
   - **Causa:** agendar golpes secundários atrasados via `SceneTreeTimer` continua disparando mesmo após o combatente morrer, resetar ou a cena ser liberada, exigindo checagens espalhadas e gerando órfãos/erros em testes headless rápidos.
   - **Solução:** processe ações atrasadas em uma **fila determinística** dentro do próprio componente (`MeleeMasteryFX.tick(delta, body)`), esvaziada automaticamente em `reset()` e na morte/saída da árvore (`0` timers pendentes, `0` nós órfãos).
