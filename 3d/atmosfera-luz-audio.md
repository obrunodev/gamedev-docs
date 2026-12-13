# 3D: Atmosfera, Iluminação e Áudio Espacial

Padrões para ciclo dia/noite, clima/neblina e design sonoro imersivo (especialmente em jogos *cozy* de exploração/acampamento), mantendo alto desempenho.

---

## 1. Ciclo Dia/Noite Sem Travamentos

- **Fonte única de tempo (`WorldLighting` / `TimeOfDay`):** mantém `hour` (`0.0..24.0`), `day_count` e `time_scale`, interpolando suavemente por keyframes (amanhecer, manhã, meio-dia, entardecer, anoitecer, madrugada):
  - orientação, cor e energia do `DirectionalLight3D` (sol de dia, lua suave azulada à noite — desligar sombra quando abaixo do horizonte para evitar luz vazando por baixo do terreno!);
  - cores do `ProceduralSkyMaterial` (topo, horizonte, chão);
  - cor e densidade da neblina (`fog_light_color`, `fog_density`), que ajuda tanto na atmosfera *cozy* quanto a esconder o fim da distância de desenho;
  - `ambient_light_energy` (nunca deixe a noite 100% preta `0.0` — mantenha leitura mínima suave azul-escura para o jogador se orientar e destacar a luz quente da fogueira/trailer).
- **NUNCA reconstrua chunks/malhas ao mudar de dia para noite:**
  - Use um material compartilhado para emissões noturnas (`glow_night_material` com `emission_energy_multiplier` interpolado por `WorldLighting`).
  - Use um **pool curto de luzes reais** (ex.: 8–16 `OmniLight3D`/`SpotLight3D` próximos ao jogador para fogueira, lanterna, faróis e interior do trailer). Ative sombras apenas na luz principal mais importante (ex.: sol ou fogueira próxima), mantendo luzes secundárias com `shadow_enabled = false`.
- **Isolamento de `Environment`:** cenas de teste/galeria criam seu próprio `Environment` local para não corromper o `WorldEnvironment` do mundo principal.

---

## 2. Áudio em Godot 4.7: Barramentos e Armadilha do `AudioStreamPlayer3D`

- **Estrutura de barramentos desde o dia 1 (`default_bus_layout.tres` ou configurado no boot):**
  - `Master` (com `AudioEffectLimiter` para nunca estourar/clipar)
    - `SFX` (com `AudioEffectLimiter` + limite de rajada para o mesmo som não empilhar 20× no mesmo frame)
    - `Ambience` (com `AudioEffectLowPassFilter` opcional que fecha suavemente quando o jogador entra no carro/trailer/barraca!)
    - `Music`
    - `UI`
- **Armadilha real do `AudioStreamPlayer3D` (lição do *Cidade Livre*):**
  - Em setups com `SubViewport` (tela dividida ou câmera dedicada fora do viewport raiz), `AudioStreamPlayer3D` pode ficar completamente mudo (`-200 dB`) se não houver `Camera3D` / `AudioListener3D` ativo no viewport onde o som foi colocado.
  - **Soluções seguras:**
    - Para single-player com `Camera3D` no viewport raiz: valide explicitamente em teste real que há `AudioListener3D` ativo e que o pico no `AudioServer` é `> -60 dB`.
    - Para tela dividida ou controle fino de orçamento: use **pool fixo de `AudioStreamPlayer`** roteados em sub-barramentos estéreo com `AudioEffectPanner` + atenuação calculada pela distância/ângulo ao ouvinte mais próximo.

---

## 3. Atmosfera *Cozy* e Eventos Sonoros Raros (Diretor de Ambiente)

Em jogos de acampamento e vida nômade, o áudio carrega grande parte da imersão — especialmente à noite:

1. **Camadas contínuas com crossfade suave** (baseadas em `SurfaceMask`/bioma + hora + clima):
   - *Vento / folhas* (aumenta na floresta e em altitude);
   - *Água / rio* (volume proporcional à distância até a célula `WATER` mais próxima);
   - *Cidade / movimento distante* (apenas perto de área urbana, cai de madrugada);
   - *Grilos noturnos* (apenas à noite e perto de mata/campo);
   - *Chuva* (troca de timbre ou aplica *low-pass* + som de gotas no teto/lona quando o jogador está dentro do carro/trailer/barraca!).
2. **Eventos pontuais raros (`AmbienceDirector`):**
   - Sons sutis (coruja distante, lobo/animal longe, galho estalando, passos raros na mata fora do alcance visual à noite) **NUNCA** devem ser disparados por `randf() < 0.001` solto no `_process`.
   - Modele cada tipo de evento como uma regra com:
     - `min_cooldown_sec` e `max_cooldown_sec` (ex.: passos raros: `180–420 s`, só entre `22:00` e `04:30`, apenas em bioma floresta e com motor desligado);
     - `min_dist` e `max_dist` do jogador (para soar posicional, fora do campo imediato, sem assustar artificialmente colado na orelha);
     - `priority` / trava global para nunca disparar dois eventos raros simultâneos.

---

## 4. Como Validar

- `--lighting-test --shots=PASTA`: avança o relógio para `06:30` (amanhecer), `12:00` (meio-dia), `18:00` (entardecer) e `23:00` (noite com fogueira/farol), salvando fotos para inspeção visual de contraste, neblina e emissão noturna.
- `--sound-test`: testa em headless (lógica de cooldown de eventos raros, crossfade de bioma, filtro interno/externo, limites de rajada) e, com janela, valida pico real no `AudioServer` sem clipping (`<= 0 dB`).
