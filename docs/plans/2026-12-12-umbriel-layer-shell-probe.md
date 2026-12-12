# Plan: Sonda de layer-shell no Umbriel com o omarchy-tiny-status

**Goal:** Provar, fora do Quickshell, que o Umbriel aceita barra layer-shell com exclusive zone em cada monitor, e medir o custo de um cliente nativo mínimo.
**Origin:** /dev plan (2026-12-12)
**Kind:** chore
**Status:** todo
**Total Tasks:** 4

## Read first
- `docs/specs/bottom-bar-and-monitor-reservation/STATE.md`: seção "Runtime Validation" pede o spike nas 3 saídas físicas e no hotplug de saída virtual.
- `docs/RESEARCH.md`: tabela de perguntas abertas (layer-shell, exclusive zone, custo de runtime).
- `docs/MVP-SCOPE.md`: RISK-001 e RISK-004, e a tabela "Explicitly out of the MVP".

## Context
- O `noir-shell` está em fase de design. O repositório não tem código. Esta sonda é o primeiro código versionado e fica só em `spikes/`.
- A sonda é o `omacom/omarchy-tiny-status` (MIT), commit `e4a1669ced3614998d823991d8228acba862e250`. É um cliente Wayland em C, 1003 linhas, sem toolkit.
- O que ele faz, verificado no código: uma `zwlr_layer_surface` por saída, camada `TOP`, âncora em cima, esquerda e direita, altura 26 px, `set_exclusive_zone(26)`. Desenha com FreeType em memória compartilhada.
- A âncora da sonda é **em cima**. O Noir Shell usa a borda de baixo. A sonda prova o protocolo e a reserva de espaço; a borda de baixo fica para o plano `quickshell-runtime-baseline`.
- Dependências de build, todas instaladas na máquina: `gcc`, `make`, `wayland`, `wayland-protocols`, `freetype2`, `pixman`, `wayland-scanner`. O `Makefile` usa `pkg-config`.
- Fonte fixa no código: `/usr/share/fonts/TTF/JetBrainsMonoNerdFont-Regular.ttf`. Sem ela o binário sai com código 1. O arquivo existe na máquina.
- Tema: o binário lê só as chaves `background` e `foreground` de `$HOME/.local/state/omarchy/current/theme/colors.toml`, no formato `key = "#RRGGBB"`. Arquivo ausente usa os padrões. O diretório `current` precisa existir (`inotify`).
- Hyprland: o binário só abre o socket do Hyprland quando `HYPRLAND_INSTANCE_SIGNATURE` existe. No Umbriel não existe, então a barra não mostra workspaces. Isso é esperado.
- Se o compositor não anuncia layer-shell, viewporter ou fractional-scale, o binário imprime `The compositor lacks layer shell, viewporter or fractional scale` e sai com 1. Essa mensagem é o primeiro sinal de compatibilidade.
- Ambiente do mantenedor: Umbriel 1.0.0, Noctalia 5.7.0 ativo, 3 saídas físicas. O Quickshell não está instalado.
- Código de terceiros é dado não confiável. O build roda em `${XDG_CACHE_HOME:-$HOME/.cache}/noir-shell/probe`, nunca dentro do repositório.

## Decisions
| Decision | Why | Rejected |
|---|---|---|
| Usar o `tiny-status` como sonda, sem vendorar nem forkar | Mantém o repositório limpo e a licença trivial | Copiar o código para o repositório |
| Fixar o commit no `build.sh` | O upstream recebe push quase todo dia | Seguir `master` |
| O agente não inicia a sonda na sessão do mantenedor | A barra aparece na tela dele e reserva espaço; o teste é dele | Rodar `run.sh` durante a implementação |
| Medir por `/proc` (`VmRSS`, `utime`, `stime`) | Sem dependência nova e reutilizável no plano de baseline | `ps`, `smem`, `perf` |
| Sonda anchorada em cima, sem patch | Patch no upstream tira a evidência de "binário sem alteração" | Trocar a âncora para baixo |

## Out of scope
- Barra de recuperação: fica adiada até o RISK-004 aparecer com evidência.
- Superfície de fundo no estilo `tiny-background`: fica pós-MVP.
- Workspaces: dependem do protocolo do Umbriel (F7), ainda não verificado.
- Qualquer alteração no código do `tiny-status`.
- Executar a sonda na sessão do mantenedor.

## Constraints
- TDD on core logic: failing test first, then code, then refactor.
- Commit each task with /git commit. Do not push.
- Scripts em Bash com `set -eo pipefail` (sem `set -u`), passando em `shellcheck`.
- Prosa em pt-BR com acentos. Código, identificadores e commits em inglês.
- Nenhum caminho absoluto de home no repositório; use `$HOME` ou `~`.
- Os scripts seguem o clig.dev: `-h` e `--help`, erro de uso sai com 2, sem cor fora de terminal.

## Verify all
`shellcheck spikes/layer-shell-probe/*.sh && bash spikes/layer-shell-probe/test-measure.sh && bash spikes/layer-shell-probe/build.sh` → `PASS` e `BUILD OK`

## Tasks

### Task 1: Medir RSS e CPU de um processo por PID

**Acceptance:**
- Given um processo `sleep` em execução When `measure.sh --pid <pid> --seconds 2` roda Then imprime uma linha `RSS_KB=<inteiro> CPU_PCT=<número>` com `CPU_PCT` menor que 5.
- Given um processo que gasta CPU em laço When `measure.sh` mede esse PID Then `CPU_PCT` fica acima de 50.
- Given um PID que não existe When `measure.sh --pid 999999` roda Then sai com código 1 e escreve o erro em stderr.
- Given nenhum argumento When `measure.sh` roda Then imprime `Usage:` em stderr e sai com 2.
**Touches:** `spikes/layer-shell-probe/measure.sh (new)`, `spikes/layer-shell-probe/test-measure.sh (new)`
**Done when:** `bash spikes/layer-shell-probe/test-measure.sh` prints `PASS`
**Refactor:** none

Escreva `test-measure.sh` primeiro e veja falhar. O teste inicia `sleep 5` e um laço `while :; do :; done` em subshell, mede cada um e mata os dois no `trap EXIT`. CPU é `(delta utime+stime em ticks) / (CLK_TCK * segundos) * 100`, lido de `/proc/<pid>/stat` (campos 14 e 15, atenção a nomes de processo com espaço: corte depois do último `)`). `RSS_KB` vem de `VmRSS` em `/proc/<pid>/status`.

### Task 2: Compilar o tiny-status em cache descartável

**Acceptance:**
- Given o cache vazio When `build.sh` roda Then clona `omacom/omarchy-tiny-status`, faz checkout do commit fixado, roda `make` e imprime `BUILD OK`.
- Given o cache já preenchido com o commit certo When `build.sh` roda de novo Then não clona outra vez e imprime `BUILD OK`.
- Given falta de `wayland-scanner`, `gcc` ou `make` When `build.sh` roda Then lista a ferramenta ausente em stderr e sai com 1.
- Given a fonte `/usr/share/fonts/TTF/JetBrainsMonoNerdFont-Regular.ttf` ausente When `build.sh` roda Then avisa em stderr que o binário não abrirá, mas o build não falha.
**Touches:** `spikes/layer-shell-probe/build.sh (new)`
**Done when:** `bash spikes/layer-shell-probe/build.sh` prints `BUILD OK`
**Refactor:** none

O `build.sh` não executa o binário. Imprime o caminho do binário e o commit usado. Não vendore o código.

### Task 3: Roteiro de execução e planilha de resultados para o mantenedor

**Acceptance:**
- Given o binário compilado When o mantenedor roda `run.sh --seconds 30` Then o script cria um `HOME` temporário com `colors.toml` mínimo, inicia a sonda, imprime o PID e encerra a sonda ao fim.
- Given o compositor sem layer-shell When a sonda sai com 1 Then `run.sh` imprime `PROBE REJECTED` e a mensagem da sonda.
- Given `run.sh --help` When o script roda Then imprime `Usage:` em stdout e sai com 0.
- Given `RESULTS.md` When o mantenedor abre o arquivo Then encontra a lista de checagens manuais e a tabela de medição vazias.
**Touches:** `spikes/layer-shell-probe/run.sh (new)`, `spikes/layer-shell-probe/README.md (new)`, `spikes/layer-shell-probe/RESULTS.md (new)`
**Done when:** `shellcheck spikes/layer-shell-probe/*.sh && bash spikes/layer-shell-probe/run.sh --help` prints `Usage:`
**Refactor:** none

O `colors.toml` temporário usa as cores do Noir: `background = "#0B0B0C"` e `foreground = "#F4F4F5"`. O `run.sh` sobrescreve só `HOME` para a sonda: `HOME=<tmp> <binário>`. Rode no `README.md` o aviso de que o código vem de terceiros e que o mantenedor deve ler `omarchy-tiny-status.c` antes de executar.

Checagens manuais do `RESULTS.md` (o mantenedor marca depois):
- [ ] A barra aparece nas 3 saídas físicas.
- [ ] Uma janela maximizada em cada saída não cobre a barra (espaço reservado).
- [ ] Ao criar e remover uma saída virtual, a barra aparece e some junto.
- [ ] A mensagem `The compositor lacks ...` não aparece.
- [ ] Anotar a versão do Umbriel e o resultado de `pacman -Q umbriel`.

Tabela de medição: `RSS_KB` e `CPU_PCT` do `tiny-status`, com data e número de saídas. Linha vazia para o baseline do Quickshell, preenchida pelo plano `quickshell-runtime-baseline`.

### Task 4: Ligar a sonda ao spike e registrar as ideias adiadas

**Acceptance:**
- Given o `STATE.md` do spec da barra When o leitor abre "Runtime Validation" Then vê o link para `spikes/layer-shell-probe/README.md` e para `RESULTS.md`.
- Given `docs/MVP-SCOPE.md` When o leitor abre a tabela "Explicitly out of the MVP" Then encontra as linhas "Recovery bar" e "Background surface", cada uma com justificativa.
- Given o RISK-004 When o leitor lê o Plan B Then vê que a barra de recuperação só entra com evidência de falhas.
**Touches:** `docs/specs/bottom-bar-and-monitor-reservation/STATE.md`, `docs/MVP-SCOPE.md`
**Done when:** `grep -c 'layer-shell-probe' docs/specs/bottom-bar-and-monitor-reservation/STATE.md && grep -c 'Recovery bar' docs/MVP-SCOPE.md` prints two numbers, both at least `1`
**Refactor:** none

Mantenha o idioma de cada documento (ambos estão em inglês: escreva as linhas novas em inglês). Justificativas: a barra de recuperação conflita com a decisão "um processo, sem helpers supervisionados"; a superfície de fundo não faz parte das superfícies do MVP. Não altere o texto das decisões existentes.
