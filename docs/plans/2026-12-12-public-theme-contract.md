# Plan: Contrato público e versionado dos temas JSON

**Goal:** Publicar o formato do tema JSON como contrato com JSON Schema, para o shell QML e clientes nativos como o Noir Launcher lerem o mesmo arquivo.
**Origin:** /dev plan (2026-12-12)
**Kind:** feature
**Status:** todo
**Total Tasks:** 3

## Read first
- `docs/PRD.md`: seção "F5: JSON theme variants" (requisitos F5.1 a F5.6), INV3 e a decisão 6 (formato JSON, um arquivo por variante).
- `docs/DESIGN.md`: tokens de cor do Noir (frontmatter `colors:`) e a regra "tema completo por variante".
- `docs/MVP-SCOPE.md`: RISK-005 (tema malformado ou com baixo contraste) e a decisão do launcher como primeiro plugin.

## Context
- O F5 carrega um tema completo de `$XDG_CONFIG_HOME/noirshell/themes/*.json`, um arquivo por variante, claro ou escuro. Tema inválido ou incompleto mantém o tema atual e mostra erro acionável (F5.4).
- Os 12 tokens de cor do Noir no `DESIGN.md` são: `primary`, `secondary`, `tertiary`, `neutral`, `background`, `surface`, `border`, `foreground`, `muted-foreground`, `success`, `warning`, `destructive`. Valores: `#F5A623`, `#34D399`, `#79C0FF`, `#121214`, `#0B0B0C`, `#121214`, `#222226`, `#F4F4F5`, `#A1A1AA`, `#34D399`, `#FACF9E`, `#FFB7B0`. A paleta tem versão 0.3.2 e é provisória.
- O Noir Launcher (Rust, repositório `noir-launcher`) é o primeiro plugin e precisa ler o mesmo tema. O ponto de decisão é que o formato seja contrato público, não detalhe interno do QML.
- Referência de mercado: o `omarchy-tiny-launcher` e os apps Qt da Omacom leem um `colors.toml` comum. A lição é um arquivo de tokens legível por qualquer cliente. Este plano não copia o formato deles.
- Ferramenta de validação: `uvx check-jsonschema` (o `uvx` está no `PATH` via mise). Sem instalação global.
- O PRD diz que temas são entrada não confiável (seção de segurança). O schema é a primeira camada. A validação em runtime continua sendo requisito do F5.6.
- Este plano não escreve código de runtime do shell nem do launcher.

## Decisions
| Decision | Why | Rejected |
|---|---|---|
| JSON Schema (draft 2020-12) versionado por `schema_version` | Valida em qualquer linguagem; o launcher em Rust usa o mesmo arquivo | Descrever o formato só em prosa |
| Os 12 tokens do `DESIGN.md` como obrigatórios | O PRD exige variante completa | Tokens opcionais com fallback para o Noir |
| Chaves desconhecidas são ignoradas | Permite evoluir sem quebrar leitores antigos | `additionalProperties: false` |
| Cor só em `#RRGGBB` | Um formato simples; sem alfa por causa da regra "sem translucidez" do `DESIGN.md` | Aceitar `rgb()` e `#RRGGBBAA` |
| `variant` é `dark` ou `light` | O PRD pede as duas famílias | Inferir pela luminância |
| Diretório de teste de exemplos dentro de `docs/schema/` | Exemplos servem de documentação e de teste | Pasta `tests/` sem código |

## Out of scope
- Código de leitura do tema no QML ou no Rust.
- Aviso de contraste (F9). O schema só valida estrutura e formato.
- Editor de temas.
- Paletas Dracula e Catppuccin (F10).
- Tokens de tipografia, espaçamento e raio no tema.

## Constraints
- TDD on core logic: failing test first, then code, then refactor. Aqui o teste é o exemplo inválido que precisa ser rejeitado.
- Commit each task with /git commit. Do not push.
- Prosa em pt-BR com acentos, exceto o schema (chaves e descrições curtas em inglês).
- Nenhum caminho absoluto de home no repositório.
- Cada frase do contrato tem uma instrução e no máximo 20 palavras.

## Verify all
`bash docs/schema/check.sh` → `SCHEMA OK`

## Tasks

### Task 1: Schema que aceita o Noir e rejeita temas incompletos

**Acceptance:**
- Given `docs/schema/examples/noir.json` com os 12 tokens do Noir When o schema valida o arquivo Then a validação passa.
- Given `docs/schema/examples/invalid-missing-token.json` sem o token `border` When o schema valida o arquivo Then a validação falha e cita `border`.
- Given `docs/schema/examples/invalid-color-format.json` com `foreground` igual a `rgb(1,2,3)` When o schema valida o arquivo Then a validação falha.
- Given `docs/schema/examples/invalid-variant.json` com `variant` igual a `sepia` When o schema valida o arquivo Then a validação falha.
- Given um tema com uma chave extra desconhecida When o schema valida o arquivo Then a validação passa.
**Touches:** `docs/schema/theme.schema.json (new)`, `docs/schema/examples/noir.json (new)`, `docs/schema/examples/extra-key.json (new)`, `docs/schema/examples/invalid-missing-token.json (new)`, `docs/schema/examples/invalid-color-format.json (new)`, `docs/schema/examples/invalid-variant.json (new)`, `docs/schema/check.sh (new)`
**Done when:** `bash docs/schema/check.sh` prints `SCHEMA OK`
**Refactor:** none

Formato do tema: `{ "schema_version": 1, "name": "Noir", "variant": "dark", "colors": { <12 tokens> } }`. Escreva primeiro os exemplos inválidos e o `check.sh`, e veja o `check.sh` falhar sem o schema. O `check.sh` usa `uvx check-jsonschema --schemafile docs/schema/theme.schema.json` nos válidos (precisam passar) e nos inválidos (precisam falhar; inverta o código de saída). Imprime `SCHEMA OK` só quando todos se comportam como esperado. Confira também `--check-metaschema` no schema.

### Task 2: Documento do contrato para quem escreve um cliente

**Acceptance:**
- Given `docs/THEME-CONTRACT.md` When um autor de cliente nativo o lê Then encontra o caminho `$XDG_CONFIG_HOME/noirshell/themes/*.json`, a regra de `schema_version`, a lista dos 12 tokens e o formato de cor.
- Given um leitor antigo When encontra uma chave que não conhece Then o documento manda ignorar a chave.
- Given um tema inválido When um cliente o lê Then o documento manda manter o tema atual e relatar o erro, sem aplicar parte do arquivo.
- Given o documento When o leitor procura a regra de mudança do contrato Then vê que remover ou renomear token exige nova `schema_version`.
**Touches:** `docs/THEME-CONTRACT.md (new)`
**Done when:** `grep -c 'schema_version' docs/THEME-CONTRACT.md` prints a number of at least `3`
**Refactor:** none

Escreva em pt-BR, no estilo STE. Abra com o problema: dois clientes (shell e launcher) com dois temas divergem. Inclua um exemplo mínimo do `noir.json` e a tabela dos tokens com o papel de cada um. Cite os consumidores previstos: o shell QML e o Noir Launcher. Não prometa implementação.

### Task 3: Ligar o contrato ao PRD e ao DESIGN

**Acceptance:**
- Given `docs/PRD.md` When o leitor abre o F5 Then vê uma linha apontando para `docs/THEME-CONTRACT.md` e `docs/schema/theme.schema.json`.
- Given `docs/DESIGN.md` When o leitor abre a seção de tema Then vê que o `DESIGN.md` é a fonte dos valores do Noir e o schema é a fonte do formato.
- Given os dois documentos When o leitor compara os 12 tokens Then os nomes coincidem com os do schema.
**Touches:** `docs/PRD.md`, `docs/DESIGN.md`
**Done when:** `grep -c 'THEME-CONTRACT' docs/PRD.md docs/DESIGN.md` prints two lines, each ending in a number of at least `1`
**Refactor:** none

Faça só inserções curtas. Mantenha o idioma de cada arquivo (inglês). Não altere requisitos existentes nem a numeração do F5.
