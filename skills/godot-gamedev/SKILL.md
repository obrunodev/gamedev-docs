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

Base de referência compartilhada em `../../` (raiz do repositório `gamedev-docs`), validada na documentação oficial do Godot 4.4–4.7, Jolt Physics, Context Engineering e lições reais de produção.

## Protocolo de Uso (Progressive Disclosure)

1. **Leia primeiro o `GEMINI.md` do jogo atual** (se existir) para ver comandos locais, camadas, contratos e fronteiras daquele projeto.
2. **Consulte apenas os 1–2 guias relevantes** na tabela abaixo antes de planejar ou editar código (nunca carregue todos de uma vez).
3. **Valide em ciclo fechado:** compile (`Testar.ps1`), rode invariantes automatizados e **inspecione visualmente os PNGs (`--shots`)** em qualquer mudança visual/espacial/UI.
4. **Evolua a base:** ao resolver um bug estrutural novo ou descobrir uma armadilha da engine, proponha ao usuário atualizar o guia correspondente em `gamedev-docs`.

## Guias de Referência

### Core (todo projeto Godot 4.7+)
- [Godot 4.7, GDScript e CLI](../../core/godot-4-7-e-gdscript.md) — tipagem estática, `Dictionary[K, V]`, warnings como erro, `.uid`/`.tscn`, CLI e MCP opcional.
- [Arquitetura Modular](../../core/arquitetura-modular.md) — `Node`/`RefCounted`/`Resource`, composição, `%UniqueNames`, autoloads mínimos, interpolação e saves atômicos.
- [Testes e Validação para IA](../../core/testes-e-validacao-ia.md) — `TestRunner` vs `GUT`/`GdUnit4`, saídas concisas, invariantes, `--shots` e bench.
- [Fluxo com Issues e Context Engineering](../../core/fluxo-github-issues.md) — issues, branches, anti-*context rot* em sessões longas e evolução da base.

### Jogos 2D
- [Simulação vs. Visual](../../2d/simulacao-vs-visual.md) — passo fixo determinístico, `Stat`/`StatModifier`, status effects desacoplados e testes headless.
- [Arte, Animações e VFX](../../2d/arte-animacoes-vfx.md) — contrato de pivô, `instance uniform`, `CanvasGroup`, batching, gramática de combate, *impact frames*, *power fantasy* e câmera.
- [Pixel Art com IA e Ambientes 2D](../../2d/pixel-art-ia-e-ambientes.md) — anti-mixels, pipelines híbridos (PixelLab/Retro Diffusion + Oklab/Aseprite, 3D-to-2D + Normal Maps, UV-Map), hierarquia de valores, `TileMapLayer` 47-tile e shaders de ambiente.
- [Colisão, Camadas e UI](../../2d/colisao-camadas-ui.md) — `y_sort`, hitboxes, `Control` offset transforms (4.7), tooltips e drag-and-drop com `NOTIFICATION_DRAG_END`.

### Jogos 3D
- [Terreno, Água e Máscaras](../../3d/terreno-agua-mascaras.md) — `SurfaceMask` em RAM (zero readback de GPU e zero grama no concreto), `Decal` e `HeightMapShape3D`.
- [Estruturas, Interiores e Túneis](../../3d/estruturas-interiores-tuneis.md) — módulos sólidos, `OccluderInstance3D`, regra anti-hack de heightmap e padrão trailer/motorhome.
- [Física (Jolt) e Veículos](../../3d/fisica-e-veiculos.md) — armadilhas do Jolt (`Area3D` vs `StaticBody3D`, joints, `face_index`), `VehicleBody3D` vs raycast vehicle e pools.
- [Assets 3D, glTF e Estilo](../../3d/assets-3d-e-estilo.md) — contrato `.glb`/`.tscn`, sufixos `-colonly`/`-convcolonly`/`-noimp`, LOD/HLOD e estética estilizada/cozy.
- [Atmosfera, Luz e Áudio](../../3d/atmosfera-luz-audio.md) — dia/noite, `AreaLight3D` (4.7), `AudioStreamRandomizer`/`Synchronized`/`Interactive` e eventos noturnos raros.

### Templates e Post-Mortems
- [Templates de Novo Projeto](../../templates/) — `GEMINI.md`, `Testar.ps1`, `Testar.sh` e `test_runner.gd`.
- [Lições Aprendidas: Cidade Livre](../../licoes-aprendidas/cidade-livre.md) — post-mortem crítico do primeiro projeto.
- [Lições Aprendidas: Cozy Nomad](../../licoes-aprendidas/cozy-nomad.md) — padrões validados em escala (3D cozy, 0 scripts >600 linhas).
- [Lições Aprendidas: Kage no Michi](../../licoes-aprendidas/kage-no-michi.md) — padrões 2D ARPG (Paperdoll 32×4, IA única, combate em grupo, saves isolados).

## Checklist Rápido Antes de Concluir Qualquer Tarefa

- [ ] Sem `SCRIPT ERROR`, `Parse Error` nem novos `Variant` inferidos (`Testar.ps1` verde).
- [ ] Novo `class_name` ou `.tscn` editado sincronizado via `godot --headless --editor --import --quit --path .` (nunca `uid://` inventado).
- [ ] Testes automatizados da área alterada executados com `0` falhas.
- [ ] Mudança visual/espacial/UI conferida em PNG real (`--shots`), não apenas por leitura de código.
- [ ] Nenhum processo Godot alheio encerrado e nenhum save real do jogador modificado.
