# <Nome do Jogo> — Regras do Projeto (Antigravity)

> **Base compartilhada:** ative a skill global `godot-gamedev` (`~/Dev/jogos/gamedev-docs`) e leia apenas os guias relevantes para a tarefa atual antes de planejar ou editar código.

## Visão Geral

- **Tipo:** <2D / 3D> — <resumo em 1–2 linhas do gênero e experiência principal>
- **Engine:** Godot 4.7+ (<Forward Plus / Compatibility>, <Jolt Physics se 3D>)
- **Linguagem:** GDScript com tipagem estática estrita (identificadores em inglês; textos do jogo, comentários `##` e commits em português simples).
- **Documentação local:**
  - `docs/gdd.md`: visão de design, mecânicas e escopo.
  - `docs/arquitetura.md`: pastas, cenas, autoloads, contratos de dados e pontos de extensão.

## Arquitetura Local

- **Autoloads (`project.godot`):**
  - `Events` (`scripts/core/events.gd`)
  - `GameSettings` (`scripts/core/game_settings.gd`)
- **Camadas de Física (<2D / 3D>):**
  - `1`: `<world_solid>`
  - `2`: `<terrain / ally_hurtbox>`
  - `3`: `<actors / enemy_hurtbox>`
  - *(atualize conforme `project.godot`)*
- **Contrato de Assets:**
  - *(Se 2D: tamanho de tile/frame, pivô nos pés, filtro `Nearest` ou `Linear`)*
  - *(Se 3D: `1 u = 1 m`, pivô `y = 0`, frente `-Z`, wrapper `.tscn` obrigatório)*

## Regras Específicas Deste Projeto

1. **Arquivos enxutos:** mantenha scripts abaixo de ~600 linhas; prefira cenas `.tscn` modulares + `Resource` (`.tres`/JSON) em vez de montar tudo hardcoded em um único script.
2. **Testes isolados:** todo teste automatizado mora em `scripts/tools/` herdando de `TestRunner` (nunca em `main.gd`) e usa arquivos temporários por PID (nunca altera o save real do jogador).
3. **`project.godot`:** revise `git diff project.godot` antes de commitar para não incluir regravações automáticas do editor.
4. **Processos do Godot:** encerre apenas processos que você iniciou; nunca execute duas instâncias do Godot ao mesmo tempo.

## Validação Obrigatória

| O que mudou | Comando |
|---|---|
| Qualquer script GDScript (obrigatório) | `.\Testar.ps1` |
| <Sistema principal, ex.: combate / mapa> | `.\Testar.ps1 <modo> -Fotos <PASTA>` |
| Mudança ampla / fechamento de issue | `.\Testar.ps1 todos -Fotos <PASTA>` |

- **Inspeção visual obrigatória:** sempre que alterar mapa, arte, animações, shaders, câmera, iluminação ou UI, rode com `-Fotos <PASTA>` e **abra/inspecione as imagens PNG** antes de concluir.

## Fluxo com GitHub Issues

- Leia a issue (`gh issue view N`) e confira bugs abertos antes de começar. O **"Pronto quando"** define o escopo.
- Trabalhe numa branch dedicada (`etapa/<nome>`, `feat/<nome>` ou `fix/<nome>`) a partir da `main`.
- Desvios ou ideias novas viram sugestão de nova issue — não misture no diff atual.
- Commit, merge na `main` e `git push` somente quando o usuário pedir. O commit final leva `Closes #N`.
