# Fluxo de Trabalho com GitHub Issues e Context Engineering

Padrão de planejamento, gestão de contexto em sessões longas e execução disciplinada em repositórios individuais no GitHub com o Antigravity.

---

## 1. Ciclo Padrão de Uma Etapa / Issue

1. **Planejamento antes de codar:**
   - Para sistemas grandes ou início de jogo, alinhe escopo, contratos de dados e arquitetura antes de escrever código.
   - Quebre o trabalho em issues focadas no GitHub (`gh issue list`), com etiquetas por área (`mapa`, `fisica`, `combate`, `arte`, `ui`, `audio`, `bug`, `ideia`).
2. **Definição de Pronto explícita:**
   - Toda issue deve ter a seção **"Pronto quando"** com comportamentos verificáveis e quais testes/screenshots precisam passar.
3. **Branch dedicada por issue:**
   - Antes de começar, leia a issue completa (`gh issue view N`) e confira bugs abertos na mesma área.
   - Crie uma branch a partir da `main` (`etapa/<nome>`, `feat/<nome>` ou `fix/<nome>`).
4. **Zero desvio de escopo:**
   - Encontrou um bug lateral ou uma ideia nova no meio da tarefa? Não misture no mesmo diff. Registre e sugira abrir uma nova issue (`bug` ou `ideia`).
5. **Validação fechada antes de encerrar:**
   - Rode `.\Testar.ps1` + modos relevantes da área alterada.
   - Inspecione screenshots (`--shots`) para qualquer alteração visual, espacial ou de UI.
   - Atualize a documentação local do jogo (`docs/` e `GEMINI.md` se mudou contrato, camada ou modo de teste).
6. **Commit, merge e push sob controle do usuário:**
   - Só faça `git commit`, merge na `main` ou `git push` quando o usuário pedir/autorizar.
   - Inclua `Closes #N` **tanto** no commit final da branch **quanto** na mensagem de merge `--no-ff` (em inglês — o GitHub não fecha com `"Fecha #N"`). Evita esquecer issues abertas quando o merge é feito manualmente.
   - Em descrições de issue com múltiplos valores monetários, escape `\$` para evitar que o parser de LaTeX do GitHub interprete o trecho entre dois `$` como fórmula.

---

## 2. Context Engineering em Sessões Longas (Anti-Context Rot)

Pesquisas sobre agentes de código em tarefas longas mostram que acumular histórico infinito degrada a precisão da IA (*context rot*). Aplique estas práticas em todo projeto:

- **Trate o contexto como RAM finita:** carregue apenas o `GEMINI.md` local + os 1–2 guias de `gamedev-docs` relevantes para a issue atual. Nunca despeje o projeto inteiro no contexto.
- **Externalize memória no repositório:** decisões de arquitetura, listas de features e critérios de pronto vivem em arquivos curtos (`docs/`, issues do GitHub e `GEMINI.md`), não apenas na memória do chat.
- **Fronteiras em 3 camadas no `GEMINI.md` local:** separe explicitamente **Sempre faça / Pergunte antes / Nunca faça**, mantendo o arquivo abaixo de `120–150` linhas e usando exemplos curtos de código em vez de prosa longa.
- **Divida etapas grandes em sessões limpas (1 conversa ou 1 subagente por issue):** mantenha uma **conversa coordenadora** (brainstorm/entrevista, criação do grafo de issues e verificação de estado) e execute **1 conversa nova ou 1 subagente limpo por issue** para zerar *context rot* e impedir mistura de escopo. Quando orquestrar via subagentes em projetos Godot, rode **estritamente em sequência** (nunca 2 instâncias do Godot em paralelo) e exija um resumo de *handoff* (commits, contratos públicos e contagem de linhas) para alimentar o próximo subagente. Quando uma única sessão ficar extensa, use `/compact`.
- **Injete o "orçamento de linhas" no prompt inicial:** antes de disparar a próxima issue, rode `git show --stat` do merge anterior e informe a contagem atual de linhas dos arquivos críticos (`584`, `590`, `595`). Isso leva o agente a extrair helpers **proativamente** antes de ultrapassar 600 linhas.
- **`GEMINI.md` hierárquico (quando o jogo crescer):** se um subsistema específico (ex.: `scripts/world/` ou `scripts/combat/`) acumular regras próprias, coloque um `GEMINI.md` enxuto dentro daquela pasta — o Antigravity carrega apenas quando atuar lá dentro.

---

## 3. Como Evoluir `gamedev-docs`

- **Regra ou detalhe específico de um único jogo** → vai para o `docs/` ou `GEMINI.md` **do próprio jogo**.
- **Padrão, armadilha de engine ou melhoria de workflow reutilizável** → atualize o guia correspondente em `gamedev-docs` (`core/`, `2d/` ou `3d/`), preferindo regras objetivas e pequenos trechos *"CERTO vs. ERRADO"*.
- **Pós-marco / pós-jogo:** adicione ou atualize um post-mortem em `gamedev-docs/licoes-aprendidas/<jogo>.md`.
