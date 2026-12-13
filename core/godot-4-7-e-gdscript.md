# Godot 4.7+, GDScript e CLI

Regras operacionais de linguagem, motor e linha de comando válidas para todos os jogos (2D e 3D).

---

## 1. GDScript com Tipagem Estática Estrita

- **Sempre tipar** parâmetros, retornos de função e propriedades (`func deal_damage(target: Unit, amount: float) -> bool:`).
- Use `:=` apenas quando o lado direito tem tipo estático conhecido (`var dir := Vector3.FORWARD`).
- **Armadilha de `Variant`:** valores lidos de `Array` ou `Dictionary` sem tipo vêm como `Variant` e quebram inferência `:=`. Sempre declare o tipo explícito ou faça cast:
  ```gdscript
  # CERTO
  var pos: Vector3 = points[i]
  var label := String(data.get("name", ""))

  # ERRADO (falha ou gera Variant)
  var pos := points[i]
  ```
- **Armadilha de ternário com `Array[T]`:** em GDScript 4, nunca atribua um ternário entre dois arrays literais diretamente a uma variável `Array[T]`. Crie o array tipado vazio e preencha com `append()`/`assign()`.
- **Armadilha de `bool` convertido silenciosamente em `float`:** nunca crie funções com múltiplos parâmetros opcionais misturando `float` e `bool` no final (ex.: `func box(size, color, pos, yaw := 0.0, glow := false)`). Passar `true` na posição errada vira `1.0` silenciosamente (ex.: rotação de `57,3°`!). Prefira um objeto de configuração (`Resource` ou `Dictionary` validado) ou métodos semânticos distintos.
- **APIs Godot 4.7+ apenas:** use `@export`, `@onready`, `Quaternion.from_euler`, `move_and_slide()` sem argumentos, `StringName` (`&"acao"`) em comparações quentes. Nada de APIs removidas do Godot 3.

---

## 2. Arquivos, `.uid` e `class_name`

- **Criou um script novo com `class_name`?** Rode uma vez antes de qualquer teste:
  ```powershell
  godot --headless --path . --import
  ```
  Sem isso, `.godot/global_script_class_cache.cfg` não registra a classe e outros scripts falham com `Identifier not found`.
- **Mover ou renomear scripts/cenas:** evite sem necessidade; quando fizer:
  1. Leve o arquivo `.uid` correspondente junto (ex.: `foo.gd` + `foo.gd.uid`).
  2. Busque e atualize todas as referências `res://...` em `.gd`, `.tscn`, `.tres` e `project.godot`.
  3. Rode `--headless --path . --import` novamente.
- **`project.godot`:** abrir o editor do Godot regrava chaves padrão. Sempre confira `git diff project.godot` antes de commitar para não levar lixo acidental.

---

## 3. Regras de CLI (Windows PowerShell e Linux)

| Regra | Por quê |
|---|---|
| **Nunca use `--check-only --script`** | Nesse modo o Godot não carrega autoloads (`Events`, `GameSettings`) e gera falsos erros de compilação. |
| **Sempre inspecione stdout + stderr por `SCRIPT ERROR` e `Parse Error`** | Rodar com `--quit-after N` retorna exit code `0` mesmo quando houve erro de script ou parse! |
| **Nunca rode 2 instâncias do Godot em paralelo** | Disputam CPU/GPU e cache `.godot/`, causando timeouts falsos e testes intermitentes. |
| **Mate apenas processos Godot que você iniciou** | O usuário pode estar com o editor do Godot ou o jogo aberto em outra janela. |
| **Passe caminhos de `--shots=` com barra normal (`/`)** | Evita falhas de escape de barra invertida (`\`) no parser de argumentos no Windows. |
| **Localização padrão do Godot no Windows** | Priorize `$env:GODOT_BIN`, depois `godot` no `PATH`, depois o pacote WinGet (`$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine...`). |

---

## 4. Convenções de Código e Idioma

- **Identificadores no código** (classes, funções, variáveis, sinais, chaves de dados): em **inglês** consistente e claro.
- **Textos voltados ao jogador, comentários `##`, docs e mensagens de commit:** em **português simples** (exceto palavras-chave do GitHub como `Closes #N`).
- **Sem números mágicos soltos:** constantes físicas, de escala e de balanceamento ficam nomeadas no topo do módulo ou em `Resource` dedicado.
