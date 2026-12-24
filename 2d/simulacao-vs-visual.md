# 2D: Simulação vs. Visual (Arquitetura Determinística)

Guia validado para jogos 2D táticos, *auto-battlers* (ex.: estilo *Astronarch*), roguelikes e combates orientados a sistemas/ondas no Godot 4.7+.

---

## 1. Regra de Ouro: A Lógica Não Depende de Animação nem da SceneTree

Em jogos 2D ricos em arte, animações e VFX, o erro mais caro da IA é acoplar dano ou estado a um `AnimationPlayer` ou `Tween`.

**Arquitetura em 3 camadas claras:**
1. **Dados (`Resource` em `data/`):** definições imutáveis (`UnitData`, `SkillData`, `ItemData`, `SynergyData`, `StatusEffectData`, `WaveData`). Nunca espalhe balanceamento em `match id:` no código.
2. **Simulação (`RefCounted` / gerente puro, sem nós visuais):**
   - Mantém todo o estado do combate (unidades, stats, cooldowns, projéteis lógicos, buffs/debuffs, RNG próprio).
   - Avança em **passo fixo** (`TIME_PER_TICK = 1.0 / 30.0` via acumulador, independente de FPS — trivial acelerar para `2x`/`4x` ou rodar em modo `--headless`!).
   - Emite sinais/eventos estruturados (`unit_moved`, `attack_started`, `damage_applied`, `status_changed`, `unit_died`).
3. **Apresentação (`Node2D` / Views):**
   - Apenas escuta os eventos da simulação e reproduz sprites, animações, shaders, partículas, *hitstop* e números flutuantes.
   - Desligar ou atrasar a apresentação **nunca** altera o resultado da batalha.

---

## 2. Padrão Validado de Atributos: `Stat` + `StatModifier`

Nunca faça `attack += 10` ao equipar e `attack -= 10` ao desequipar (ou `*= 1.2` / `/= 1.2`) — gera bugs de precisão e dessincronização entre buffs, itens e sinergias.

Use objetos `RefCounted` leves com *dirty caching* e `source` explícito (`Dictionary[StringName, Stat]` em Godot 4.4+):

```gdscript
class_name StatModifier
extends RefCounted

enum Type { FLAT, PERCENT_ADD, PERCENT_MULT }

var value: float
var type: Type
var source: Variant # Item, StatusEffectInstance ou Synergy para remoção limpa

func _init(p_value: float, p_type: Type, p_source: Variant) -> void:
	value = p_value
	type = p_type
	source = p_source
```

```gdscript
class_name Stat
extends RefCounted

signal changed(new_value: float)

var base_value: float
var _modifiers: Array[StatModifier] = []
var _cached: float = 0.0
var _dirty := true

func get_value() -> float:
	if _dirty:
		var flat := 0.0
		var pct_add := 0.0
		var pct_mult := 1.0
		for m in _modifiers:
			match m.type:
				StatModifier.Type.FLAT: flat += m.value
				StatModifier.Type.PERCENT_ADD: pct_add += m.value
				StatModifier.Type.PERCENT_MULT: pct_mult *= (1.0 + m.value)
		# Fórmula RPG padrão: (Base + Flats) * (1 + Soma %Adit) * Produto %Mult
		_cached = (base_value + flat) * (1.0 + pct_add) * pct_mult
		_dirty = false
		changed.emit(_cached)
	return _cached

func remove_by_source(source: Variant) -> void:
	_modifiers = _modifiers.filter(func(m: StatModifier) -> bool: return m.source != source)
	_dirty = true
```

- **Convenção explícita em `PERCENT_MULT`:** documente e teste em unit test (ex.: 100 ciclos de adição/remoção com `0` drift) se `PERCENT_MULT` recebe **fator direto** (`1.25`) ou **delta aditivo** (`+0.25` aplicado como `1.0 + v`), expondo fábricas nomeadas para evitar confusão entre módulos.

---

## 3. Sistema Desacoplado de Status Effects e Pipeline de Dano

- **Definição (`StatusEffectData : Resource`):** metadados, ícone, política de empilhamento (`REFRESH`, `STACK_COUNT`, `INDEPENDENT`).
- **Instância (`StatusEffectInstance : RefCounted`):** stacks atuais, tempo restante, timer de tick, gerenciada por um `StatusHandler` por unidade.
- **Evite `if has_effect(&"stun"):` espalhado em todo lugar:** roteie ações e modificações por um **pipeline de query** (ex.: `can_act()`, `modify_outgoing_damage(ctx)`, `modify_incoming_damage(ctx)`).
- **Ordem explícita do cálculo de dano:** `base → flats → %add → %mult → crítico → armadura/resistência → escudo → redução de HP → triggers on_hit/on_kill`.
- **Proteção contra loop infinito:** triggers em cadeia (ex.: espinhos/reflexão de dano) carregam `chain_depth` com limite máximo ou flag `is_reflected`.

---

## 4. Determinismo, Posicionamento, Coordenação de Grupo e Desempate

- **Zero `randf()`/`randi()` global:** injete um `RandomNumberGenerator` com `seed` explícita (`run_rng`, `combat_rng`). Qualquer bug vira 100% reproduzível pela seed.
- **Evite colisão física rígida entre unidades de arena/auto-battler:** prefira **grid lógico** (com reserva de célula antes de mover) ou **steering / separação suave** com desempate determinístico por `unit_id`. Em Action RPGs 2D com colisão corporal, desligue temporariamente a camada de colisão entre corpos durante `DASH`/`BACKSTEP` (*phase-through*, mantendo colisão com paredes) para eliminar travamentos físicos em cantos.
- **Coordenação Tática de Combate em Grupo (1×2 / 1×3 / 1×20 — Estilo *Sifu / Ghost of Tsushima / Musou Híbrido*):**
  - Nunca deixe `N` IAs independentes atacarem o mesmo alvo no mesmo frame: use um **Diretor de Engajamento (`RefCounted`, zero Autoload extra)** com **Tokens de Ataque** (1 melee para novatos, até 2 em pinça `≥ 65°` para veteranos, 1 suporte/projétil/armadilha com linha de tiro livre), **gate atômico síncrono de cadência** (`≥ 0,40s` entre inícios de golpe) e **3 Anéis Táticos** (Engajados / Flanqueadores / Perímetro) para escalar hordas de 15–20+ unidades sem amontoamento.
  - Combine com **Poise / Super-Armor por diferença de poder** (golpes triviais `< 3–5%` do HP de um alvo muito superior não aplicam `STAGGER` nem cancelam ataques), **Parry multi-alvo** (janela curta de deflexão em cadeia + onda de choque) e **Foco Tático em Alvos Feridos com Histerese** (evita que a IA do jogador disperse dano igualmente entre 3 inimigos sem finalizar nenhum).
  - **Anti-Encurralamento em Arenas:** forneça o `Rect2` jogável da sala/arena à percepção, expanda o sensor de paredes (`~90 px`), oriente o *strafe* para girar o duelo de volta ao centro e converta recuos contra parede em *Breakout Dash* diagonal para o espaço aberto.
- **Relógio de Simulação Sincronizado a `Engine.time_scale`:** nunca derive tempo de simulação de `Engine.get_physics_frames() / physics_ticks_per_second` se testes ou *slow-mo* alteram `Engine.time_scale` — use um acumulador deduplicado por frame físico (`if pf != _last_phys_frame: _last_phys_frame = pf; _sim_time += delta`).
- **Condição anti-empate infinito:** adicione fadiga/frenesi progressivo após `N` segundos de batalha para evitar confrontos eternos entre tanques/curadores.

---

## 5. Como Validar (Headless)

Crie `--combat-test` (via `TestRunner`, ou complementado por **GUT** para testes unitários de fórmulas):
- Valida `Stat` + `StatModifier` (adição, remoção por `source`, zero drift numérico) e políticas de `StatusEffect`.
- Executa `50–100` combates com seeds e composições extremas (só tanques, reflexão de dano, sinergias máximas) em poucos segundos headless.
- Verifica (`check()`): `0` `NaN`/`INF`, toda batalha termina dentro do limite de ticks, determinismo exato para mesma seed e `0` instâncias órfãs ao encerrar.
