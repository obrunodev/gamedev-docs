# 3D: Assets, Contrato de Modelos e Estilo Visual

Regras práticas sobre o que modelar por código vs. usar `.glb`/`.tscn`, como padronizar escala/pivô para a IA não errar encaixes e como alcançar um visual estilizado/cozy performático.

---

## 1. Código vs. Assets Externos (Abordagem Híbrida)

**Desmistificando performance:** montar um carro ou uma casa em código com 25 `BoxMesh` separados **não** é mais performático que carregar 1 arquivo `.glb` *low-poly* — muitas vezes gera mais *draw calls*, faces internas desperdiçadas e código gigante impossível de manter.

Performance real em 3D vem de:
- **Poucos draw calls** (`MultiMeshInstance3D` para árvores/grama/pedras/cercas, batching/merge de malhas estáticas, materiais compartilhados);
- **Geometria simples** (*low-poly* coerente com o estilo);
- **Colliders primitivos** (`BoxShape3D`, `CapsuleShape3D`, `CylinderShape3D` — nunca usar a malha visual detalhada como collider);
- **Culling e neblina** (`visibility_range_end` coerente com a distância de neblina).

**Divisão recomendada (melhor custo-benefício com IA):**
| O que construir | Melhor abordagem |
|---|---|
| Terreno, estradas, água, distribuição de floresta, iluminação | **Código / Procedural** (com `SurfaceMask` + `MultiMesh`) |
| Protótipo inicial (*greyboxing* de escala e mecânica) | **Caixas simples em `.tscn`** (fáceis de trocar depois) |
| Veículos, trailers, personagens, animais, móveis, barracas, fogueiras, árvores | **Assets `.glb`/`.gltf` consistentes** (ex.: Kenney, KayKit, Quaternius, Poly Pizza) OU **cenas `.tscn` modulares pequenas** (blocos estilizados/Roblox-like organizados em cena, nunca 4.000 linhas num único `.gd`) |

---

## 2. Contrato Obrigatório de Assets 3D

Todo asset `.glb` importado (ou cena `.tscn` wrapper em `scenes/props/` ou `scenes/vehicles/`) **deve** obedecer a este contrato:

1. **Escala real:** `1 unidade Godot = 1 metro`.
   - Pessoa: `~1.75 m` de altura.
   - Carro compacto: `~4.2 m × 1.8 m × 1.5 m`.
   - Van / Motorhome: `~5.8–7.0 m × 2.2 m × 2.7 m`.
   - Porta caminhável: `>= 1.2 m × 2.2 m`.
2. **Pivô padronizado:** origem `(0, 0, 0)` sempre no **centro da base tocando o chão (`y = 0`)**.
   - *Exceção explícita:* peças articuladas (rodas com pivô no centro do eixo; portas com pivô na dobradiça).
3. **Orientação padrão:** frente do objeto sempre voltada para **`-Z`** (`Vector3.FORWARD` nativo do Godot, compatível com `look_at()`).
4. **Wrapper `.tscn` obrigatório:** nunca instancie um `.glb` cru diretamente no gameplay sem um wrapper `.tscn` que centralize escala corrigida, `CollisionShape3D` simples na camada certa e âncoras (`Marker3D` para assento, engate, ponto de interação, fogueira, faróis).
5. **Materiais compartilhados:** evite criar 100 cópias idênticas de `StandardMaterial3D` em runtime — reutilize materiais cacheados em um banco central (`WorldMaterials` ou `res://assets/materials/`).

---

## 3. Estética Estilizada / Cartunesca / Roblox-Like (Jogos Cozy)

Para um visual leve, acolhedor e coeso sem depender de gráficos realistas:
- **Consistência acima de detalhe:** nunca misture texturas fotorrealistas 4K com blocos lisos. Escolha um nível de detalhe (ex.: *low-poly* / blocos limpos com paleta quente e suave) e mantenha em **todos** os assets (terreno, árvores, carro, cidade e UI).
- **Silhueta e leitura:** formas simples com boa proporção (teto chanfrado, janelas recuadas ou com moldura, rodas com caixa de roda, árvores com 2–3 camadas de copa) ficam infinitamente mais bonitas que excesso de micro-detalhes.
- **Paleta e *roughness*:** evite cores puras saturadas (`Color(0, 1, 0)` para grama parece plástico radioativo!). Use tons levemente dessaturados/naturais e `roughness` alto (`0.8–0.95`) em madeira, terra, grama e tecido, reservando brilho baixo (`0.15–0.35`) para água, vidro e lataria.
- **Letreiros (`Label3D`):** afaste o texto pelo menos `0.05–0.12 m` à frente da placa de fundo para eliminar *z-fighting*, e ajuste `pixel_size` proporcional à largura da placa (validando em screenshot).

---

## 4. Como Validar

- **Galeria de Assets (`--gallery=PASTA`):** cena isolada com grade de `1 m` no chão que instancia lado a lado jogador, veículos, barraca, árvores e props principais e gera screenshots frontais e laterais — permite detectar em 10 segundos escala errada, objeto flutuando (`y != 0`), frente invertida (`+Z` vs `-Z`) ou collider desalinhado.
