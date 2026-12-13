# Fluxo de Trabalho com GitHub Issues e IA

Padrão de planejamento, execução e evolução contínua para projetos desenvolvidos em repositórios individuais no GitHub com o Antigravity.

---

## 1. Ciclo Padrão de Uma Etapa / Issue

1. **Planejamento e Brainstorm antes de codar:**
   - Para sistemas grandes ou início de jogo, alinhe arquitetura, contratos de dados e critérios de pronto antes de criar código.
   - Transforme o plano em issues focadas no GitHub (`gh issue list`), com etiquetas por área (`mapa`, `fisica`, `combate`, `arte`, `ui`, `audio`, `bug`, `ideia`).
2. **Definição de Pronto explícita em cada issue:**
   - Toda issue deve terminar com uma seção **"Pronto quando"** listando comportamentos observáveis e quais testes/screenshots precisam passar.
3. **Execução em branch dedicada:**
   - Antes de começar, leia a issue completa (`gh issue view N`) e verifique se há issues abertas com etiqueta `bug` na mesma área.
   - Crie uma branch a partir da `main` (ex.: `etapa/<nome>`, `feat/<nome>` ou `fix/<nome>`).
4. **Sem desvio de escopo:**
   - Descobriu um bug lateral ou uma ideia nova no meio da tarefa? Não misture no mesmo diff. Anote e sugira ao usuário abrir uma nova issue (`bug` ou `ideia`).
5. **Validação antes de encerrar:**
   - Rode `.\Testar.ps1` + modos relevantes da área alterada.
   - Inspecione screenshots (`--shots`) em qualquer mudança visual/espacial.
   - Atualize a documentação local do jogo (`docs/` e `GEMINI.md` se mudou contrato/camada/teste).
6. **Commit, merge e push sob controle do usuário:**
   - Só faça commit, merge na `main` ou `git push` quando o usuário pedir/autorizar.
   - O commit que conclui a issue deve conter `Closes #N` na mensagem (em inglês — o GitHub não fecha automaticamente com `"Fecha #N"`).

---

## 2. Como Manter `gamedev-docs` Evoluindo

Cada jogo revela novas armadilhas de engine, física, arte ou fluxo com IA. Para que o próximo jogo não repita o erro:

- **Bug específico do jogo atual** (ex.: missão X precisa do lote Y) → documente no `docs/` ou `GEMINI.md` **do próprio jogo**.
- **Padrão ou anti-padrão reutilizável** (ex.: regra de colisão do Jolt, shader 2D, contrato de `.glb`, bug de CLI do Godot 4.7) → atualize o guia correspondente em `gamedev-docs` (`core/`, `2d/` ou `3d/`).
- **Marco importante de um jogo concluído ou grande refatoração** → registre um resumo crítico em `gamedev-docs/licoes-aprendidas/<jogo>.md` separando:
  - o que funcionou bem (manter),
  - o que foi remendo (substituir na próxima),
  - qual regra nova entrou na base.
