# 2D: Simulação vs. Visual (Arquitetura Determinística)

Guia essencial para jogos 2D táticos, *auto-battlers* (ex.: estilo *Astronarch*), roguelikes e jogos orientados a sistemas/ondas.

---

## 1. Regra de Ouro: A Lógica Não Depende de Animação

Em jogos 2D ricos em arte, animações e VFX, o erro mais caro da IA é acoplar regra de gameplay ao nó visual (ex.: aplicar dano num *Call Method Track* do `AnimationPlayer` ou esperar um `Tween` terminar para mudar estado).

**Por que isso quebra o jogo:**
- Ao acelerar o combate (`2x` / `4x`), cancelar uma animação ou rodar testes `--headless`, o combate dessincroniza ou trava.
- Fica impossível balancear ou testar 100 batalhas automaticamente em segundos.

**Arquitetura recomendada em 2 camadas:**
1. **Camada de Simulação (lógica pura / `RefCounted` ou nós sem visual):**
   - Mantém estado de cada unidade (HP, mana, posição lógica, cooldowns, buffs/debuffs, alvo, RNG próprio).
   - Avança em **passo fixo** (`tick(dt)` determinístico, ex.: `1.0 / 30.0` ou `_physics_process`).
   - Emite eventos estruturados (`CombatEvent` / sinais): `unit_moved`, `attack_started`, `projectile_fired`, `damage_applied`, `heal_applied`, `status_changed`, `unit_died`.
   - Roda **100% em modo `--headless`** sem carregar nenhum sprite ou partícula.
2. **Camada de Apresentação (`Node2D` / Views):**
   - Escuta os eventos da simulação e reproduz animações, projéteis visuais, shaders, partículas, *hitstop* e números flutuantes.
   - Se a apresentação atrasar ou for desligada no teste headless, **o resultado da batalha continua idêntico**.

---

## 2. Conteúdo 100% Orientado a Dados (`Resource`)

Nunca escreva atributos de heróis, inimigos, itens, habilidades ou ondas dentro de grandes blocos `match id:` espalhados no código.

- Crie classes `Resource` tipadas (`UnitData`, `SkillData`, `ItemData`, `SynergyData`, `WaveData`) em `scripts/data/` e instâncias em `data/`.
- **Pipeline previsível de cálculo de dano/efeitos:** defina uma ordem explícita e documentada (ex.: `dano base → bônus aditivos → multiplicadores → crítico → mitigação/armadura → escudo → redução de HP → triggers on-hit/on-kill`).
- **Prevenção de loops infinitos:** qualquer trigger em cadeia (`on_hit` que causa `on_damage` que reflete dano) precisa de limite de profundidade (`max_chain_depth`) ou flag `is_reflected`.

---

## 3. Determinismo e Aleatoriedade Controlada

- **Nunca use `randf()` / `randi()` global** dentro da simulação de combate ou geração de loja/mapa.
- Injete um `RandomNumberGenerator` próprio com `seed` fixa por partida/encontro (`run_rng`, `combat_rng`).
- **Vantagem direta:** qualquer bug encontrado pelo jogador pode ser reproduzido exatamente com a mesma `seed`, e os testes automatizados nunca sofrem com *flakiness*.

---

## 4. IA de Unidades e Posicionamento em Arena/Grid

- Evite empurrão físico rígido (`CharacterBody2D`) se o combate for em arena/grid tático — unidades travam umas nas outras e ficam vibrando.
- Prefira **grid discreto** (com reserva de célula destino antes de mover) ou **separação suave (*steering* / forças de repulsão)** com *tie-breaker* determinístico (por `unit_id`) para evitar empates simétricos infinitos.
- Sempre garanta uma condição de desempate/timeout em batalhas (ex.: fadiga progressiva após `N` segundos) para impedir lutas infinitas entre dois tanques/curadores.

---

## 5. Como Validar (Headless)

Crie um runner `--combat-test` que rode em poucos segundos sem janela:
- Executa `50–100` combates com seeds variadas (incluindo composições extremas: só tanques, só arqueiros, itens de reflexão, sinergias máximas).
- Verifica (`check()`):
  - `0` erros de script / `NaN` / `INF` em HP, dano ou posição;
  - toda batalha termina dentro do limite máximo de ticks (sem travamento);
  - mesma `seed` + mesma formação produz exatamente o mesmo vencedor e dano total (determinismo);
  - todas as instâncias visuais/projéteis são limpas ao fim da batalha (`0` órfãos).
