---
name: godot-gamedev
description: >-
  Engineering playbook, architectural standards, anti-patterns, and project templates
  for building 2D and 3D games in Godot 4.7+ with AI agents. Activate whenever working
  on a Godot game repository (planning, GDD, architecture, GDScript, 2D combat/VFX/UI,
  3D terrain/maps/physics/vehicles/interiors/audio, debugging, or automated testing),
  or when bootstrapping a new game project.
---

# Godot 4.7+ Gamedev Playbook

Base de referência compartilhada em `../../` (raiz do repositório `gamedev-docs`).

## Protocolo de Uso (Progressive Disclosure)

1. **Leia primeiro o `GEMINI.md` do jogo atual** (se existir) para entender o escopo, stack, camadas e comandos de teste específicos daquele projeto.
2. **Consulte apenas os guias relevantes** na tabela abaixo antes de planejar ou editar código. Não carregue todos os arquivos de uma vez.
3. **Valide sempre com testes automatizados + inspeção visual (`--shots`)** quando houver alteração em mapa, física, UI, câmera, shaders ou arte.
4. **Evolua a base:** ao resolver um bug estrutural novo ou descobrir uma armadilha recorrente do Godot 4.7, proponha ao usuário registrar a lição no guia apropriado em `gamedev-docs`.

## Guias de Referência

### Core (todo projeto Godot 4.7)
- [Godot 4.7, GDScript e CLI](../../core/godot-4-7-e-gdscript.md) — tipagem estática, `class_name`/`--import`, armadilhas de CLI e PowerShell/Bash.
- [Arquitetura Modular](../../core/arquitetura-modular.md) — equilíbrio `.tscn`/`Resource`/código, limite de tamanho de scripts, desacoplamento e saves atômicos.
- [Testes e Validação para IA](../../core/testes-e-validacao-ia.md) — `TestRunner`, checagem rápida, invariantes geométricos, `--shots` e benchmarks.
- [Fluxo com GitHub Issues](../../core/fluxo-github-issues.md) — planejamento por issues, branches, critérios de pronto e commits.

### Jogos 2D
- [Simulação vs. Visual](../../2d/simulacao-vs-visual.md) — arquitetura orientada a dados e determinística (ideal para táticos/auto-battlers).
- [Arte, Animações e VFX](../../2d/arte-animacoes-vfx.md) — contrato de spritesheets, shaders 2D, partículas, *juice* e câmera/resolução.
- [Colisão, Camadas e UI](../../2d/colisao-camadas-ui.md) — hitboxes, `y_sort`, layers 2D, input e UI escalável.

### Jogos 3D
- [Terreno, Água e Máscaras](../../3d/terreno-agua-mascaras.md) — `SurfaceMask` única, relevo sem grama vazando no concreto e sem `cut_ground` quebrado.
- [Estruturas, Interiores e Túneis](../../3d/estruturas-interiores-tuneis.md) — módulos sólidos (visual+collider juntos), interiores caminháveis e regra anti-hack de heightmap.
- [Física e Veículos](../../3d/fisica-e-veiculos.md) — Jolt Physics, camadas 3D padrão, veículo físico vs arcade, rampas e pools seguros.
- [Assets 3D e Estilo](../../3d/assets-3d-e-estilo.md) — contrato `.glb`/`.tscn` (escala 1 m, pivô `y=0`, frente `-Z`), abordagem híbrida e visual estilizado/cozy.
- [Atmosfera, Luz e Áudio](../../3d/atmosfera-luz-audio.md) — ciclo dia/noite, clima/neblina, pool de áudio espacializado (sem bug de `Camera3D`) e eventos raros.

### Templates e Post-Mortems
- [Templates de Novo Projeto](../../templates/) — `GEMINI.md`, `Testar.ps1`, `Testar.sh` e `test_runner.gd`.
- [Lições Aprendidas: Cidade Livre](../../licoes-aprendidas/cidade-livre.md) — diagnóstico crítico do primeiro projeto (acertos, remendos e porquês).

## Checklist Rápido Antes de Concluir Qualquer Tarefa

- [ ] Scripts compilam sem `SCRIPT ERROR` nem `Parse Error` (e sem novos `Variant` inferidos).
- [ ] Novo `class_name` registrado via `godot --headless --path . --import` (se aplicável).
- [ ] Testes automatizados da área alterada executados e passando (0 falhas).
- [ ] Mudança visual/espacial verificada em screenshot real (`--shots`), não apenas "por código".
- [ ] Nenhum processo Godot alheio foi encerrado e nenhum arquivo de save real do jogador foi alterado.
