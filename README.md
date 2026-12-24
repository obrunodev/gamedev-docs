# gamedev-docs

Base viva de engenharia, padrões, anti-padrões e templates para desenvolvimento de jogos em **Godot 4.7+** com o **Antigravity**.

O objetivo deste repositório é impedir que a IA repita erros espaciais, de física, de arquitetura ou de CLI já descobertos em projetos anteriores, garantindo que cada novo jogo comece mais sólido do que o anterior.

## Estrutura do repositório

```text
gamedev-docs/
├── INDEX.md                              # Tabela de roteamento rápido ("vai mexer em X -> leia Y")
├── skills/
│   └── godot-gamedev/
│       └── SKILL.md                      # Skill global do Antigravity (carregamento sob demanda)
├── core/                                 # Regras válidas para qualquer jogo Godot (2D e 3D)
│   ├── godot-4-7-e-gdscript.md           # GDScript tipado, class_name/--import, CLI Windows/Linux
│   ├── arquitetura-modular.md            # Cenas .tscn vs código, limites de tamanho, Events, saves
│   ├── testes-e-validacao-ia.md          # TestRunner, invariantes, --shots (visão da IA) e bench
│   └── fluxo-github-issues.md            # Issues, branches, definição de pronto e evolução da base
├── 2d/                                   # Guias focados em jogos 2D (táticos, roguelike, ação)
│   ├── simulacao-vs-visual.md            # Lógica determinística desacoplada de animações/VFX
│   ├── arte-animacoes-vfx.md             # Contrato de sprites, shaders 2D, partículas, juice e impacto anime
│   ├── pixel-art-ia-e-ambientes.md       # Pipelines IA/híbridos, 3D-to-2D, normal maps, mapas e shaders 2D
│   └── colisao-camadas-ui.md             # Hitboxes, y-sorting, camadas 2D, input e UI adaptável
├── 3d/                                   # Guias focados em jogos 3D (mundo aberto, cozy, simulação)
│   ├── terreno-agua-mascaras.md          # Máscara única de superfície (zero grama no concreto/piso)
│   ├── estruturas-interiores-tuneis.md   # Módulos sólidos (visual+collider juntos) e anti-hack de heightmap
│   ├── fisica-e-veiculos.md              # Jolt Physics, camadas 3D, veículo físico vs arcade, pools
│   ├── assets-3d-e-estilo.md             # Contrato .glb/.tscn (1u=1m, pivô y=0, -Z) e híbrido vs código
│   └── atmosfera-luz-audio.md            # Ciclo dia/noite, clima/neblina e áudio espacial em pool
├── templates/                            # Arquivos iniciais prontos para copiar num jogo novo
│   ├── GEMINI.md                         # Regras locais enxutas do jogo (lidas automaticamente pelo Antigravity)
│   ├── Testar.ps1                        # Runner CLI de testes (Windows / PowerShell)
│   ├── Testar.sh                         # Runner CLI de testes (Linux / Bash)
│   └── test_runner.gd                    # Classe base de testes (check, finish, --shots, --check-tools)
└── licoes-aprendidas/                    # Post-mortems reais por jogo
    ├── cidade-livre.md                   # O que deu certo, o que foi remendo e por quê
    ├── cozy-nomad.md                     # Padrões validados em escala (3D cozy, 0 scripts >600 linhas)
    └── kage-no-michi.md                  # Padrões 2D ARPG (Paperdoll 32x4, IA única, saves multi-modo, subagentes)
```

## Como funciona no Antigravity

Este repositório é registrado globalmente em `~/.gemini/config/skills.json` apontando para `~/Dev/jogos/gamedev-docs/skills`.

- **Sem poluir outros projetos:** o Antigravity usa carregamento progressivo (*progressive disclosure*). A skill `godot-gamedev` só é ativada quando você está trabalhando em um projeto de jogo / Godot.
- **Sem explodir o contexto:** o `SKILL.md` é curto e orienta a IA a ler **apenas** os 1–2 arquivos de referência relevantes para a issue atual.

## Como iniciar um jogo novo

1. Crie o repositório no GitHub e clone em `C:\Users\User\Dev\jogos\<nome-do-jogo>`.
2. Copie de `templates/` para o novo repo:
   - `templates/GEMINI.md` → `GEMINI.md` na raiz do jogo (preencha o nome, gênero 2D/3D, camadas e comandos de teste).
   - `templates/Testar.ps1` (e `templates/Testar.sh` se usar Linux) → raiz do jogo.
   - `templates/test_runner.gd` → `scripts/tools/test_runner.gd`.
3. Abra o Antigravity dentro do repo do jogo e comece o planejamento/issues.

## Como evoluir esta documentação

Sempre que surgir um bug estrutural novo ou uma solução melhor em qualquer jogo:
1. Registre a causa raiz (não só o sintoma) no guia correspondente (`core/`, `2d/` ou `3d/`).
2. Se for um aprendizado específico de um projeto, adicione uma entrada em `licoes-aprendidas/<jogo>.md`.
3. Mantenha os arquivos **curtos, diretos e acionáveis** (regras do tipo *FAÇA / NUNCA FAÇA / COMO VALIDAR*). Evite textos longos e teóricos.
