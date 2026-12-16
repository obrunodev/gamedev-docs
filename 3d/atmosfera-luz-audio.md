# 3D: Atmosfera, Iluminação e Áudio Interativo

Padrões oficiais do Godot 4.7 para ciclo dia/noite, iluminação *cozy* performática e design sonoro adaptativo com os recursos nativos de áudio interativo.

---

## 1. Ciclo Dia/Noite e Iluminação *Cozy*

- **Fonte única de tempo (`WorldLighting` / `TimeOfDay`):** controla `hour` (`0.0..24.0`), `day_count` e interpola keyframes (amanhecer, manhã, meio-dia, entardecer, anoitecer, madrugada):
  - `DirectionalLight3D` (sol de dia; lua suave azulada à noite — desligue sombra quando o astro estiver abaixo do horizonte para evitar luz vazando por baixo do terreno!);
  - `ProceduralSkyMaterial` + `fog_light_color`/`fog_density` (neblina suave dá atmosfera *cozy* e disfarça `visibility_range_end`);
  - `ambient_light_energy` (nunca deixe a noite `0.0` absoluta — mantenha leitura azul-escura suave para destacar o contraste quente da fogueira, lanterna e interior do trailer).
- **Escolha de GI e Tonemapping para mundos estilizados:**
  - Para mundo aberto com ciclo dia/noite dinâmico e estilo cartunesco/Roblox-like: **Sky ambient + DirectionalLight + neblina + pool curto de luzes locais** entrega visual excelente com altíssimo FPS (reserve `SDFGI`/`VoxelGI` só se realmente precisar de luz indireta rebatida dinâmica, e `LightmapGI` apenas para níveis/interiores estáticos).
  - Ajuste o `tonemap_mode` (*Filmic* ou *ACES* suave) e desative auto-exposição agressiva se quiser paleta controlada e acolhedora.
- **`AreaLight3D` (Godot 4.7):** excelente para iluminação retangular suave de janelas, teto de trailer ou vitrine da cidade, substituindo vários `OmniLight3D` empilhados — use com parcimônia apenas em pontos focais pelo custo computacional.
- **NUNCA reconstrua chunks ao mudar de dia para noite:**
  - Alterne emissão de janelas/postes/faróis via material compartilhado (`glow_night_material`).
  - Use um **pool curto de luzes reais** (8–16 `OmniLight3D`/`SpotLight3D` próximos ao jogador, com `distance_fade` ligado e sombras apenas na luz focal principal).
  - **Partículas e props luminosos noturnos:** vagalumes, estrelas e fagulhas usam **apenas material `UNSHADED` emissivo** (zero `OmniLight3D`). Varais de luzinhas e lanternas decorativas usam no máximo **1 `OmniLight3D` central** (`shadow_enabled = false`, `distance_fade_enabled = true`), acesa somente à noite.
- **Isolamento de `Environment`:** cenas de teste/galeria usam `Environment` próprio para não corromper o mundo principal.

---

## 2. Áudio Nativo do Godot 4.3–4.7 (Use Antes de Codar Crossfades Manuais)

O Godot 4.7 oferece três recursos oficiais que resolvem quase toda a camada sonora de um jogo *cozy*:

1. **`AudioStreamRandomizer`** (anti-fadiga sonora):
   - Agrupa variações de passos, galhos, grilos, animais ou cliques com `playback_mode = RANDOM_NO_REPEATS` e variação automática de `pitch` e `volume`.
2. **`AudioStreamSynchronized`** (ambientes em camadas e música por *stems*):
   - Toca múltiplos streams **perfeitamente sincronizados no mesmo milissegundo** (ex.: camada vento + camada chuva + camada rio + camada grilos). Basta modular o volume de cada camada conforme bioma/clima/hora!
3. **`AudioStreamInteractive`** (música adaptativa com tabela de transições):
   - Gerencia clipes musicais (cidade, estrada, floresta de dia, acampamento à noite) com regras de transição (`add_transition`: imediata, próximo compasso ou fim do clipe) acionadas via `playback.switch_to_clip_by_name(&"camp_night")`.

---

## 3. Barramentos, Efeito "Dentro do Trailer" e Armadilha do `AudioStreamPlayer3D`

- **Barramentos padrão (`default_bus_layout.tres`):**
  - `Master` (com `AudioEffectLimiter` para zero clipping)
    - `SFX` (com `AudioEffectLimiter` + limite de rajada)
    - `Ambience` (com **`AudioEffectLowPassFilter`** suavemente ativado quando o jogador entra no carro, trailer ou barraca — cria instantaneamente a sensação *cozy* de abrigo sob chuva/vento! **Dica:** roteie props sonoros do mundo como rádio portátil 3D no barramento `Ambience`, em vez de `Music`, para herdarem o efeito abafado automaticamente sem duplicar código.)
    - `Music`
    - `UI`
- **Armadilha do `AudioStreamPlayer3D` em setups com `SubViewport` (lição do *Cidade Livre*):**
  - Sem `Camera3D`/`AudioListener3D` ativo no viewport raiz, `AudioStreamPlayer3D` pode renderizar mudo (`-200 dB`).
  - Em single-player padrão (câmera no viewport raiz), valide em teste real que há `AudioListener3D` ativo e pico real `> -60 dB` no `AudioServer`. Em tela dividida/SubViewports, prefira pool fixo de `AudioStreamPlayer` em sub-barramentos estéreo com `AudioEffectPanner`.

---

## 4. Diretor de Eventos Sonoros Raros (`AmbienceDirector`)

Para sons pontuais raros à noite (coruja distante, animal longe, galho estalando, passos sutis na mata fora do campo de visão):
- **NUNCA** dispare por `randf() < 0.001` cru no `_process` (toca em rajadas artificiais e quebra a imersão).
- Modele cada evento como regra com:
  - `min_cooldown_sec` / `max_cooldown_sec` (ex.: passos raros `180–420 s`, só entre `22:00` e `04:30`, em bioma floresta e com motor desligado);
  - `min_dist` e `max_dist` do jogador (posicional e sutil, nunca colado na orelha);
  - trava global impedindo dois eventos raros simultâneos.

---

## 5. Como Validar

- `--lighting-test --shots=PASTA`: captura `06:30`, `12:00`, `18:00` e `23:00` (com fogueira/farol/trailer) para inspeção visual de contraste, neblina e emissão.
- `--sound-test`: testa em headless cooldowns de eventos raros, crossfade de camadas sincronizadas e filtro interno/externo; com janela, valida pico real no `AudioServer` sem clipping (`<= 0 dB`).
