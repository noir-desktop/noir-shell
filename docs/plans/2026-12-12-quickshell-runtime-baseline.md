# Plan: Linha de base de custo do Quickshell contra a sonda nativa

**Goal:** Medir RAM e CPU em repouso de uma barra Quickshell mínima na borda de baixo do Umbriel e compará-las com a sonda `tiny-status`, para a decisão "um processo, QML" deixar de ser hipótese.
**Origin:** /dev plan (2026-12-12)
**Kind:** chore
**Status:** todo
**Total Tasks:** 3

## Read first
- `docs/plans/2026-12-12-umbriel-layer-shell-probe.md`: este plano depende dele. Reusa `measure.sh` e o `RESULTS.md`.
- `docs/RESEARCH.md`: a linha "What is the runtime cost of one process?" está sem medições.
- `docs/DESIGN.md`: cores do Noir e a regra "barra na borda de baixo, reserva a altura configurada, superfícies sólidas".
- `docs/specs/bottom-bar-and-monitor-reservation/SPEC.md`: requisitos da barra que o QML mínimo deve imitar.

## Context
- **Depende do plano `umbriel-layer-shell-probe`.** Sem `spikes/layer-shell-probe/measure.sh`, pare e avise o mantenedor.
- O Quickshell **não está instalado**. O pacote `quickshell` 0.3.2 existe no repositório `cachyos-extra-v3`, depende de `qt6-base`, `qt6-declarative`, `qt6-svg` e `qt6-wayland`, e não declara conflito. O Noctalia 5.7.0 instalado não depende do Quickshell (é um shell nativo C++), então os dois coexistem.
- A instalação usa `pkexec pacman -S --needed quickshell`. O prompt do polkit é o consentimento. Sem consentimento, pare e avise.
- `qmllint` vem de `qt6-declarative`, em `/usr/lib/qt6/bin/qmllint`. Não está no `PATH` hoje.
- Medida alvo: um processo Quickshell com **uma** `PanelWindow` por tela, âncora embaixo, altura 26 px, `exclusiveZone` igual à altura, fundo `#0B0B0C`, sem texto e sem serviços. Isso isola o custo do runtime Qt, não o custo dos recursos do shell.
- O `RESEARCH.md` pede a medição "idle CPU/RAM and interaction response after a stable prototype". Este plano mede só o repouso. Resposta a interação fica para depois do protótipo real.
- A altura 26 px replica a sonda para a comparação ser justa. O valor final da barra é decisão do F1.
- Não invente limite aceitável. O mantenedor define o limite depois de ver os números.

## Decisions
| Decision | Why | Rejected |
|---|---|---|
| QML mínimo, sem serviços | Mede o piso do runtime, comparável à sonda | Medir já a barra com Wi-Fi e áudio |
| Mesma altura e cor da sonda | Comparação justa | Usar o tamanho final do design |
| Só RAM e CPU em repouso | Responde a pergunta aberta do `RESEARCH.md` | Medir latência de interação agora |
| Tabela em `RESULTS.md` da sonda | Um só lugar para os números | Arquivo novo por plano |

## Out of scope
- Resposta a interação, animação e consumo com painéis abertos.
- Qualquer serviço (rede, áudio, notificações) no QML de teste.
- Definir o limite aceitável de RAM ou CPU.
- Instalar ou alterar a configuração do Noctalia.
- Rodar a barra na sessão do mantenedor durante a implementação.

## Constraints
- TDD on core logic: failing test first, then code, then refactor.
- Commit each task with /git commit. Do not push.
- Scripts em Bash com `set -eo pipefail` (sem `set -u`), passando em `shellcheck`.
- Prosa em pt-BR com acentos. Código, identificadores e commits em inglês.
- Nenhum caminho absoluto de home no repositório.
- O QML usa só tokens do Noir do `DESIGN.md`. Nada de cor solta fora dessas constantes (INV3 do PRD).

## Verify all
`/usr/lib/qt6/bin/qmllint spikes/quickshell-baseline/shell.qml 2>&1 | grep -c '^Error'; shellcheck spikes/quickshell-baseline/*.sh` → `0` e saída vazia do `shellcheck`

## Tasks

### Task 1: Barra Quickshell mínima na borda de baixo

**Acceptance:**
- Given o pacote `quickshell` instalado When o mantenedor roda `qs -p spikes/quickshell-baseline/shell.qml` Then aparece uma barra de 26 px na borda de baixo de cada tela, com fundo `#0B0B0C`.
- Given uma janela maximizada When a barra está ativa Then a janela não cobre a barra (`exclusiveZone` igual à altura).
- Given o arquivo QML When `qmllint` roda Then não imprime nenhuma linha `Error`.
**Touches:** `spikes/quickshell-baseline/shell.qml (new)`
**Done when:** `/usr/lib/qt6/bin/qmllint spikes/quickshell-baseline/shell.qml 2>&1 | grep -c '^Error'` prints `0`
**Refactor:** none

Antes de escrever, confirme `pacman -Q quickshell` (instale com consentimento se faltar) e leia a documentação do `PanelWindow` e do `Variants` instalada com o pacote. Use `Variants { model: Quickshell.screens }` e uma `PanelWindow` com `anchors { left: true; right: true; bottom: true }`, `implicitHeight: 26` e `exclusiveZone: 26`. Avisos de import do módulo `Quickshell` no `qmllint` são aceitos; erros de sintaxe não. Não rode a barra: o teste visual é do mantenedor.

### Task 2: Comparar sonda e Quickshell em uma tabela

**Acceptance:**
- Given o PID da sonda e o PID do Quickshell When `compare.sh --probe <pid> --quickshell <pid> --seconds 10` roda Then imprime uma tabela Markdown com duas linhas, `tiny-status` e `quickshell-minimal`, com colunas `RSS_KB` e `CPU_PCT`.
- Given um PID inexistente When `compare.sh` roda Then sai com 1 e escreve o erro em stderr.
- Given `compare.sh --help` When o script roda Then imprime `Usage:` em stdout e sai com 0.
**Touches:** `spikes/quickshell-baseline/compare.sh (new)`, `spikes/quickshell-baseline/test-compare.sh (new)`
**Done when:** `bash spikes/quickshell-baseline/test-compare.sh` prints `PASS`
**Refactor:** none

Escreva `test-compare.sh` primeiro, com dois processos `sleep` no lugar da sonda e do Quickshell, e veja falhar. O `compare.sh` chama `spikes/layer-shell-probe/measure.sh` duas vezes e monta a tabela. Não duplique a lógica de `/proc`.

### Task 3: Registrar o método e apontar o resultado no RESEARCH

**Acceptance:**
- Given `docs/RESEARCH.md` When o leitor abre a linha "What is the runtime cost of one process?" Then vê o método (comando de `compare.sh`) e o link para `spikes/layer-shell-probe/RESULTS.md`.
- Given `spikes/layer-shell-probe/RESULTS.md` When o mantenedor abre a tabela de medição Then a linha do Quickshell tem as colunas prontas e valores vazios.
- Given o `RESEARCH.md` When o leitor procura um limite de RAM ou CPU Then não encontra nenhum número inventado.
**Touches:** `docs/RESEARCH.md`, `spikes/layer-shell-probe/RESULTS.md`
**Done when:** `grep -c 'compare.sh' docs/RESEARCH.md` prints a number of at least `1`
**Refactor:** none

O `RESEARCH.md` está em inglês: escreva a linha nova em inglês e mude o estado de "No measurements" para "Method defined, pending measurement". Não marque a pergunta como respondida.
