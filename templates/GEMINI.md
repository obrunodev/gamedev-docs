# <Nome do Jogo> — Regras do Projeto (Antigravity)

> **Base compartilhada:** ative a skill global `godot-gamedev` (`~/Dev/jogos/gamedev-docs`) e leia apenas os guias relevantes para a issue atual antes de planejar ou editar código.

## Comandos Rápidos (Execute Sempre)

```powershell
# Checagem rápida obrigatória (compilação + todas as ferramentas de teste)
.\Testar.ps1

# Validação com inspeção visual (--shots)
.\Testar.ps1 smoke -Fotos C:\temp\<jogo>_fotos

# Sincronizar UIDs e cache de classes (após criar class_name ou editar .tscn)
.\Testar.ps1 -Importar
```

## Contexto do Projeto

- **Tipo:** <2D / 3D> — <resumo em 1–2 linhas da experiência principal>
- **Engine:** Godot 4.7+ (<Forward Plus / Compatibility>, <Jolt Physics se 3D>, `physics_interpolation = true`)
- **Idioma:** identificadores no código em inglês; textos do jogo, comentários `##`, docs e commits em português simples.
- **Docs locais:** `docs/gdd.md` (design e mecânicas) · `docs/arquitetura.md` (pastas, cenas e contratos).
- **Autoloads:** `Events` (`scripts/core/events.gd`) · `GameSettings` (`scripts/core/game_settings.gd`).
- **Camadas de Física (<2D / 3D>):** `1` `<world_solid>` · `2` `<terrain / ally_hurtbox>` · `3` `<actors / enemy_hurtbox>` *(sincronize com `project.godot`)*.
- **Contrato de Assets:** *(2D: pivô nos pés, filtro `Nearest`/`Linear` | 3D: `1 u = 1 m`, pivô `y = 0`, frente `-Z`, wrapper `.tscn`)*.

## Fronteiras (Sempre / Pergunte Antes / Nunca)

### Sempre faça
- Use tipagem estática estrita em GDScript (`Array[T]`, `Dictionary[K, V]`, parâmetros e retornos tipados).
- Prefira composição (`%UniqueNames`, sinais para cima, métodos/injeção para baixo) e scripts enxutos (`< 600` linhas).
- Escreva testes em `scripts/tools/` herdando de `TestRunner`, usando arquivos temporários por PID.
- Abra e inspecione visualmente os PNGs de `-Fotos` em qualquer mudança visual, espacial, de câmera, shader ou UI.

### Pergunte antes
- Antes de alterar `project.godot`, mudar camadas de física ou adicionar plugins/addons externos.
- Antes de fazer `git commit`, merge na `main` ou `git push`.
- Quando encontrar bug lateral ou ideia fora da issue atual (sugira abrir nova issue).

### Nunca faça
- Nunca invente strings `uid://...` manualmente em `.tscn`/`.tres` nem ignore arquivos `.uid` no Git.
- Nunca use `--check-only --script` com autoloads nem rode duas instâncias do Godot ao mesmo tempo.
- Nunca encerre processos Godot que você não iniciou nem escreva no arquivo de save real do jogador durante testes.
- Nunca monte lógica de gameplay/testes dentro de `main.gd` ou código de UI.

## Matriz de Validação e Fluxo de Issues

| Área alterada | Comando mínimo |
|---|---|
| Qualquer `.gd` | `.\Testar.ps1` |
| <Sistema principal> | `.\Testar.ps1 <modo> -Fotos <PASTA>` |
| Fechamento de issue | `.\Testar.ps1 todos -Fotos <PASTA>` |

- Leia `gh issue view N` antes de iniciar; o **"Pronto quando"** define o escopo.
- Trabalhe em branch dedicada (`etapa/<nome>`, `feat/<nome>`, `fix/<nome>`) a partir da `main`.
- Commit final e mensagem de merge `--no-ff` levam `Closes #N` (em inglês).
