# Índice Rápido — gamedev-docs

Leia **apenas** o(s) arquivo(s) correspondentes à tarefa atual. Não carregue todos os guias de uma vez.

## Roteamento por tarefa

| Se a tarefa envolver... | Leia primeiro |
|---|---|
| Setup de projeto, GDScript tipado/warnings, `Dictionary[K,V]`, UIDs, CLI, MCP | [core/godot-4-7-e-gdscript.md](./core/godot-4-7-e-gdscript.md) |
| Estrutura de pastas, `Node`/`RefCounted`/`Resource`, composição, `%Unique`, saves | [core/arquitetura-modular.md](./core/arquitetura-modular.md) |
| Criar/rodar testes, `TestRunner` vs GUT/GdUnit4, `--shots`, bench | [core/testes-e-validacao-ia.md](./core/testes-e-validacao-ia.md) |
| GitHub Issues, Context Engineering em sessões longas e evolução da base | [core/fluxo-github-issues.md](./core/fluxo-github-issues.md) |
| **2D:** combate tático, `Stat`/`StatModifier`, status effects e simulação headless | [2d/simulacao-vs-visual.md](./2d/simulacao-vs-visual.md) |
| **2D:** sprites, `instance uniform`, `CanvasGroup`, partículas, *juice*, impacto anime, câmera | [2d/arte-animacoes-vfx.md](./2d/arte-animacoes-vfx.md) |
| **2D:** pixel art com IA (mixels/Oklab/Aseprite), 3D-to-2D/normal maps, mapas, shaders de ambiente | [2d/pixel-art-ia-e-ambientes.md](./2d/pixel-art-ia-e-ambientes.md) |
| **2D:** hitboxes, `y_sort`, `Control` offset transforms (4.7) e drag-and-drop | [2d/colisao-camadas-ui.md](./2d/colisao-camadas-ui.md) |
| **3D:** relevo, `SurfaceMask` em RAM, água, `Decal`, zero grama no concreto | [3d/terreno-agua-mascaras.md](./3d/terreno-agua-mascaras.md) |
| **3D:** módulos sólidos, `OccluderInstance3D`, interiores (trailer/casa) e túneis | [3d/estruturas-interiores-tuneis.md](./3d/estruturas-interiores-tuneis.md) |
| **3D:** armadilhas do Jolt (`Area3D` vs `StaticBody3D`, joints), veículos e pools | [3d/fisica-e-veiculos.md](./3d/fisica-e-veiculos.md) |
| **3D:** modelos `.glb`, sufixos `-colonly`/`-noimp`, LOD, estilo cartunesco/cozy | [3d/assets-3d-e-estilo.md](./3d/assets-3d-e-estilo.md) |
| **3D:** dia/noite, `AreaLight3D` (4.7), áudio interativo nativo e eventos raros | [3d/atmosfera-luz-audio.md](./3d/atmosfera-luz-audio.md) |
| Criar um jogo novo do zero (arquivos base) | [templates/](./templates/) |
| Evitar armadilhas e remendos históricos do primeiro projeto | [licoes-aprendidas/cidade-livre.md](./licoes-aprendidas/cidade-livre.md) |
| Padrões validados em escala e aprendizados da Fase 1 (3D cozy) | [licoes-aprendidas/cozy-nomad.md](./licoes-aprendidas/cozy-nomad.md) |
| Padrões validados em 2D ARPG (Paperdoll, IA unificada, saves dual-modo, subagentes) | [licoes-aprendidas/kage-no-michi.md](./licoes-aprendidas/kage-no-michi.md) |

## 10 Regras de Ouro (Resumo)

1. **Fonte única de verdade:** visual, colisão e spawn de props nascem da mesma definição/`SurfaceMask` em RAM. Nunca dois sistemas decidindo coordenadas separadamente.
2. **A IA é cega — dê olhos a ela:** toda mudança visual, de mapa, shader, câmera ou UI exige screenshots (`--shots`) inspecionados + invariantes automatizados com saída concisa.
3. **Composição modular e `RefCounted`:** scripts `< 600` linhas, `%UniqueNames`, `RefCounted` para lógica pura sem cena e `.tscn`+`Resource` para entidades/dados.
4. **Heightmap é 2.5D:** nunca tente "furar" um `HeightMapShape3D` com hacks de cobertura; use trincheira + módulo fechado (visual + colisão juntos).
5. **Armadilhas reais do Jolt (4.6/4.7):** `Area3D` não detecta `StaticBody3D` por padrão (use `intersect_shape` para checar espaço livre) e joints ignoram propriedades de *soft limits*.
6. **Simulação separada de apresentação (2D):** combate em passo fixo usando `Stat`/`StatModifier` com `source` e `RNG` com seed — 100% testável headless.
7. **Tipagem estrita e `.uid` íntegros:** ative warnings de GDScript como erro, use `Dictionary[K, V]`, nunca invente `uid://` à mão e sempre commite `.uid`.
8. **Pools e interpolação seguros:** `set_pooled(true)` desliga colisão/interação/processo; ao ativar/teleportar com Physics Interpolation, chame `reset_physics_interpolation()`.
9. **Saves atômicos e isolados:** grave sempre em `.tmp` → `.bak` → troca; testes usam arquivos por PID e nunca tocam no save real do jogador.
10. **Feche o ciclo:** bug estrutural resolvido vira `check()` de regressão no jogo e, se for lição reutilizável, regra concisa aqui em `gamedev-docs`.
