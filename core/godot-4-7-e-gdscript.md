# Godot 4.7+, GDScript e CLI

Regras operacionais de linguagem, motor e linha de comando válidas para todos os jogos (2D e 3D).

---

## 1. GDScript com Tipagem Estática Estrita

- **Sempre tipar** parâmetros, retornos de função e propriedades. Prefira exemplos explícitos a código dinâmico:
  ```gdscript
  # CERTO (tipagem estática + Typed Dictionary 4.4+)
  var stats: Dictionary[StringName, float] = {&"hp": 100.0}
  var pos: Vector3 = points[i]
  var title := String(data.get("name", ""))

  # ERRADO (infere Variant ou deixa tipo frouxo)
  var stats = {"hp": 100.0}
  var pos := points[i]
  ```
- **Typed Dictionaries (Godot 4.4+):** use `Dictionary[KeyType, ValueType]` sempre que o dicionário tiver estrutura homogênea (inventários, mapas de stats, tabelas de lookup). Evita corrupção silenciosa em runtime.
- **Armadilha de `Dictionary[String, Variant]` vs. `.duplicate(true)` (Godot 4.7):** atribuir um `Dictionary` não tipado (ex.: `raw.duplicate(true)` ou `dict.get("k", {})`) diretamente a `Dictionary[String, Variant]` falha em runtime com `Trying to assign a dictionary of type "Dictionary" to a variable of type "Dictionary[String, Nil]"` (`Variant` aparece como `Nil` na mensagem).
  ```gdscript
  # CERTO
  var out: Dictionary[String, Variant] = {}
  for k: Variant in raw.keys():
      if k is String:
          out[String(k)] = raw[k]

  # ERRADO (dispara SCRIPT ERROR em runtime)
  var out: Dictionary[String, Variant] = raw.duplicate(true)
  ```
- **Armadilha de ternário com `Array[T]`:** nunca atribua um ternário entre dois arrays literais diretamente a uma variável `Array[T]`. Crie o array tipado vazio e preencha com `append()`/`assign()`.
- **Armadilha de `bool` convertido silenciosamente em `float`:** nunca crie funções com múltiplos parâmetros opcionais misturando `float` e `bool` no final (ex.: `func box(size, color, pos, yaw := 0.0, glow := false)`). Passar `true` na posição errada vira `1.0` silenciosamente (`57,3°`!). Prefira um `Resource` de configuração ou métodos semânticos distintos.
- **Warnings do GDScript como erro (`project.godot`):** ative em *Project Settings > Debug > GDScript* (com *Advanced Settings* ligado) para o próprio compilador barrar código frouxo da IA:
  ```ini
  [debug]
  gdscript/warnings/untyped_declaration=2
  gdscript/warnings/unsafe_property_access=2
  gdscript/warnings/unsafe_method_access=2
  gdscript/warnings/shadowed_variable=2
  gdscript/warnings/unused_variable=1
  ```
  *(Use `@warning_ignore("...")` apenas em casos pontuais justificados. Opcionalmente, `gdlint` do `gdtoolkit` pode complementar como linter de estilo.)*
- **APIs Godot 4.7+ apenas:** use `@export`, `@onready`, `Quaternion.from_euler`, `move_and_slide()` sem argumentos, `StringName` (`&"acao"`) em caminhos quentes. Nunca use sintaxe legada do Godot 3.

---

## 2. Recursos Nativos do Godot 4.4–4.7 (Use Antes de Reinventar)

Antes de construir soluções manuais complexas, lembre-se do que já existe nativamente no Godot 4.7:
- **Jolt Physics** como motor de física 3D padrão (desde 4.6).
- **2D e 3D Physics Interpolation** (`physics/common/physics_interpolation = true`) para eliminar *micro-stutter* em monitores 120–240 Hz.
- **Ubershaders e Shader Baker** (4.4–4.5) reduzindo engasgos de compilação de shaders.
- **Stencil Buffer** (4.5) para efeitos de silhueta atrás de paredes/árvores e portais.
- **Novo framework de IK** (4.6) e **`AreaLight3D`** + **`Control` Offset Transforms** (4.7).
- **Áudio Interativo nativo:** `AudioStreamRandomizer`, `AudioStreamSynchronized` e `AudioStreamInteractive`.

---

## 3. Arquivos, `.tscn` e Sistema de UIDs (`.uid`)

Desde o Godot 4.4, scripts (`.gd`) e shaders (`.gdshader`) usam arquivos sidecar `.uid` (`uid://...`) para rastrear referências mesmo quando arquivos são movidos.

- **SEMPRE commite os arquivos `.uid`** (`.gd.uid`, `.gdshader.uid`) no Git.
- **NUNCA invente strings `uid://...` na mão** ao criar ou editar `.tscn`/`.tres` em texto! Se criar uma cena por texto, omita o `uid` e rode:
  ```powershell
  godot --headless --editor --import --quit --path .
  ```
  para o próprio Godot gerar e sincronizar UIDs e o cache de classes.
- **Criou um script novo com `class_name`?** Rode `godot --headless --path . --import` (ou o comando acima) antes dos testes, senão `.godot/global_script_class_cache.cfg` acusa `Identifier not found`.
- **Mover ou renomear scripts/cenas:** leve o `.uid` correspondente junto, verifique referências `res://...` em `load()`/`preload()` e rode `--import`.
- **`project.godot`:** abrir o editor regrava chaves padrão. Sempre confira `git diff project.godot` antes de commitar.

---

## 4. Regras de CLI e Tooling (Windows PowerShell e Linux)

| Regra | Por quê |
|---|---|
| **Nunca use `--check-only --script`** | Não carrega autoloads (`Events`, `GameSettings`) e gera falsos `Identifier not found`. |
| **Sempre verifique stdout + stderr por `SCRIPT ERROR` e `Parse Error`** | `--quit-after N` retorna exit code `0` mesmo quando houve erro de script ou parse. |
| **Nunca rode 2 instâncias do Godot em paralelo** | Disputam CPU/GPU e cache `.godot/`, causando timeouts falsos e testes intermitentes. |
| **Mate apenas processos Godot que você iniciou** | O usuário pode estar com o editor ou o jogo aberto. |
| **Passe caminhos de `--shots=` com barra normal (`/`)** | Evita problemas de escape com `\` no parser de argumentos no Windows. |
| **Descoberta do executável no Windows** | Priorize `$env:GODOT_BIN`, depois `godot` no `PATH`, depois WinGet (`Godot_v4.*_win64_console.exe`). Em vez de chamar `godot` direto no terminal, prefira `.\Testar.ps1 -Importar`. |
| **PowerShell 5.1 (UTF-8 e globs)** | Use `--body-file` (UTF-8) no `gh issue create`, `[System.Text.Encoding]::UTF8.GetBytes($json)` em `Invoke-RestMethod` com acentos, e `-Include *.gd,*.tscn -Recurse` no lugar de `-Filter` com múltiplos padrões (não assuma `rg` instalado). |

> **Dica avançada (opcional):** em projetos com muitas cenas `.tscn` complexas, um servidor **Godot MCP** configurado em `~/.gemini/config/mcp_config.json` permite à IA inspecionar e editar a árvore de cenas ao vivo sem risco de corromper `ext_resource` ou `uid://`. Para a maioria dos fluxos, o ciclo `Testar.ps1` + `--shots` já entrega autonomia sólida sem dependências extras.

---

## 5. Convenções de Idioma

- **Identificadores no código** (classes `PascalCase`, funções/variáveis `snake_case`, constantes `UPPER_SNAKE_CASE`, sinais e chaves de dados): em **inglês** claro.
- **Textos voltados ao jogador, comentários `##`, docs e commits:** em **português simples** (exceto palavras-chave do GitHub como `Closes #N`).
