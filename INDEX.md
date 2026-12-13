# Índice Rápido — gamedev-docs

Leia **apenas** o(s) arquivo(s) correspondentes à tarefa atual. Não carregue todos os guias de uma vez.

## Roteamento por tarefa

| Se a tarefa envolver... | Leia primeiro |
|---|---|
| Setup de projeto, GDScript, tipagem, `class_name`, CLI Godot 4.7 | [core/godot-4-7-e-gdscript.md](./core/godot-4-7-e-gdscript.md) |
| Estrutura de pastas, `.tscn` vs código, `Resource`, sinais, saves | [core/arquitetura-modular.md](./core/arquitetura-modular.md) |
| Criar/rodar testes, `--shots`, invariantes geométricos, performance | [core/testes-e-validacao-ia.md](./core/testes-e-validacao-ia.md) |
| Trabalhar em issues do GitHub, branches, commits e docs | [core/fluxo-github-issues.md](./core/fluxo-github-issues.md) |
| **2D:** combate tático, auto-battler, ondas, dados e simulação headless | [2d/simulacao-vs-visual.md](./2d/simulacao-vs-visual.md) |
| **2D:** sprites, animações, shaders 2D, partículas, *juice*, câmera | [2d/arte-animacoes-vfx.md](./2d/arte-animacoes-vfx.md) |
| **2D:** hitboxes, `y_sort`, camadas 2D, input e UI responsiva | [2d/colisao-camadas-ui.md](./2d/colisao-camadas-ui.md) |
| **3D:** relevo, estradas, água, vegetação, evitar grama no concreto | [3d/terreno-agua-mascaras.md](./3d/terreno-agua-mascaras.md) |
| **3D:** construções, interiores (casas/trailers/lojas), pontes e túneis | [3d/estruturas-interiores-tuneis.md](./3d/estruturas-interiores-tuneis.md) |
| **3D:** física Jolt, camadas 3D, carros/trailers, rampas, pools | [3d/fisica-e-veiculos.md](./3d/fisica-e-veiculos.md) |
| **3D:** modelos `.glb`/`.tscn`, pivô/escala, estilo cartunesco/Roblox | [3d/assets-3d-e-estilo.md](./3d/assets-3d-e-estilo.md) |
| **3D:** dia/noite, iluminação cozy, neblina, áudio ambiente e eventos raros | [3d/atmosfera-luz-audio.md](./3d/atmosfera-luz-audio.md) |
| Criar um jogo novo do zero (arquivos base) | [templates/](./templates/) |
| Evitar armadilhas e remendos históricos do primeiro projeto | [licoes-aprendidas/cidade-livre.md](./licoes-aprendidas/cidade-livre.md) |

## 10 Regras de Ouro (Resumo)

1. **Fonte única de verdade:** visual, colisão e spawn de props nascem da mesma definição/máscara. Nunca dois sistemas "chutando" coordenadas separadamente.
2. **A IA é cega — dê olhos a ela:** toda mudança visual, de mapa, UI ou câmera exige inspeção de screenshots (`--shots`) + invariantes automatizados.
3. **Sem scripts monolíticos:** evite arquivos acima de ~600 linhas. Em Godot 4.7, combine cenas `.tscn` pequenas + `Resource` + scripts focados em vez de montar tudo por código imperativo.
4. **Heightmap é 2.5D:** nunca tente "furar" um `HeightMapShape3D` com hacks de cobertura para fazer túnel ou caverna; use trincheira + módulo fechado (visual + colisão juntos).
5. **Simulação separada de apresentação (especialmente 2D):** dano, cooldown, alvo e estado não dependem de sprites ou `AnimationPlayer` e precisam rodar headless.
6. **Tipagem estática estrita:** em GDScript 4.7, sempre tipar parâmetros, retornos e itens extraídos de `Array`/`Dictionary` sem tipo.
7. **Pools seguros:** ao guardar uma entidade no pool, desative `collision_layer`, `collision_mask`, interação e processamento.
8. **Saves atômicos e isolados em testes:** grave sempre em `.tmp` + backup `.bak` + troca; testes nunca tocam no save real do jogador (use arquivo isolado por PID).
9. **CLI Godot limpa:** rode `--import` ao criar `class_name`; nunca use `--check-only --script` com autoloads; nunca execute duas instâncias do Godot ao mesmo tempo.
10. **Feche o ciclo:** bug estrutural resolvido vira teste de regressão no jogo e, se for lição geral, regra atualizada aqui em `gamedev-docs`.
