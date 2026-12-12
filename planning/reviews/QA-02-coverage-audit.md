# QA-02 — auditoria de cobertura comportamental

Data da auditoria: 2026-12-12  
Escopo: somente artefatos locais e testes em fixture/TestMode. Nenhuma credencial,
conta real, processo Claude ou ambiente externo foi usado.

## Critério aplicado

QA-02 exige pelo menos um `It` que execute uma operação e faça uma asserção. Uma
inspeção de `Get-Content`, regex, documento, XAML ou workflow não é contabilizada
como comportamento. A associação de um teste a um requisito é feita somente por:

- nome explícito do arquivo (`ID.Tests.ps1` ou arquivo composto com os números
  declarados); ou
- lista explícita no título de `Describe`, como `INS-01/02/03`.

A lista do título apenas associa o teste; a cobertura ainda depende da análise AST
do corpo do `It`.

## Resultado reproduzível

**67/82 requisitos N1 têm cobertura comportamental — 81,7%; 15 permanecem sem
cobertura. QA-02 não está completo e não deve ser promovido.**

EVIDENCE: `pwsh -NoProfile -File tools/Test-N1BehaviorCoverage.ps1 -Json` → `n1_count=82`, `covered_count=67`, `missing_count=15`, `pass=false` (`tools/Test-N1BehaviorCoverage.ps1`)

### IDs cobertos

`VIA-01, VIA-02, VIA-06, LOG-01, LOG-02, LOG-03, LOG-04, QUI-01, QUI-02,
QUI-03, QUI-04, QUI-05, NUC-01, NUC-02, NUC-04, NUC-05, NUC-07, NUC-08,
NUC-06, NUC-09, NUC-11, BKP-01, BKP-02, BKP-03, BKP-04, BKP-05, BKP-06, BKP-07,
BKP-08, BKP-10, BKP-11, RST-01, RST-02, RST-03, RST-04, RST-05, RST-06,
RST-07, UPC-01, UPC-02, UPC-03, UPD-02, INS-01, INS-02, INS-03, INS-04,
UI-01, UI-02, UI-03, UI-04, UI-11, SEG-02, SEG-03, SEG-04, SEG-05, SEG-06,
QA-02, QA-03, QA-04, QA-08, SUP-01, SUP-03, SUP-05`.

`BKP-03` e `BKP-08` são cobertos por operações reais no arquivo composto
`tests/BKP-02-03-08.Tests.ps1`; `INS-02` é coberto pelo fluxo real de
desinstalação em `tests/INS-01-03.Tests.ps1`. Esses mapeamentos foram adicionados
ao verificador sem transformar testes textuais em comportamento.

### IDs sem cobertura comportamental

`VIA-03, VIA-04, VIA-07, LOG-05, QUI-06, QUI-08, NUC-10, NUC-12,
UPC-04, UPD-01, UI-05, UI-07, SEG-01, QA-06, SUP-02`.

## Limites por requisito não coberto

| IDs | Situação verificada | Limite |
|---|---|---|
| VIA-03, VIA-04 | Não há teste comportamental local para contas distintas, reinício do app/Windows e quantidade real de perfis | Requer roteiro manual assinado e contas autorizadas; não promover por fixture |
| VIA-07 | `tests/VIA-07.Tests.ps1` só lê nota/ADR e aplica regex | Revisão documental não cobre comportamento do gerenciador |
| LOG-05 | `tests/LOG-05.Tests.ps1` verifica matriz `NOT_TESTED` | Google, magic link e SSO exigem validação autorizada; nenhum método foi simulado como sucesso |
| QUI-06, QUI-08, NUC-12, UPC-04, UPD-01, SEG-01, UI-05, SUP-02 | Testes existentes são revisão de texto, documento, XAML ou workflow | Passar o teste estático não satisfaz QA-02 |
| NUC-10, UI-07 | Não há arquivo de teste comportamental associado ao ID | Não inferir cobertura a partir de testes de requisitos vizinhos |
| QA-01 | `tests/QA-01-Behavior.Tests.ps1` executa parsing e PSScriptAnalyzer nos fontes PowerShell | O teste local/CI prova o contrato automatizável; homologação externa continua separada |
| QA-06 | `tests/QA-06.Tests.ps1` confirma que baseline está `NOT_RUN`/`NOT_TESTED` | As 30 amostras frias/quentes e p95 ainda não foram medidas |

## Verificações executadas

- `tests/NUC-06-Journal.Tests.ps1` e `tests/NUC-06-FaultInjection.Tests.ps1`:
  **5/5 passaram**, executando recuperação de journal e cenários de falha em
  fixture, incluindo retomada idempotente.
- `tests/QA-03.Tests.ps1`: **1/1 passou**, executando `Test-Gate` em fixture com
  `skipped=1` e confirmando rejeição do gate.
- `tests/QA-02.Tests.ps1`: **2/2 passou**, incluindo rejeição de teste somente
  textual, associação de arquivo composto e chamada de função em processo.
- `Invoke-ScriptAnalyzer -Path tools/Test-N1BehaviorCoverage.ps1 -Severity Error`:
  **0 findings**.
- Auditoria focada de 19 arquivos: **35 passou, 3 falharam**. As falhas são
  limites/contratos existentes fora do classificador: QUI-08 espera 2 ocorrências
  e encontrou 4; UI-02 e UI-04 falham porque o fixture extraído chama `Get-UiText`,
  que não foi definido no escopo do teste.

EVIDENCE: `Invoke-Pester -Path tests/QA-02.Tests.ps1 -CI` → 2 testes passaram (`tests/QA-02.Tests.ps1`)

EVIDENCE: `Invoke-Pester -Path tests/QA-03.Tests.ps1 -CI` → 1 teste passou, 0 falhas, 0 skips (`tests/QA-03.Tests.ps1`)

EVIDENCE: `Invoke-Pester -Path tests/QA-01-Behavior.Tests.ps1 -CI` → 1 teste passou, 0 falhas, 0 skips (`tests/QA-01-Behavior.Tests.ps1`)

EVIDENCE: `Invoke-ScriptAnalyzer -Path tools/Test-N1BehaviorCoverage.ps1 -Severity Error` → 0 findings (`tools/Test-N1BehaviorCoverage.ps1`)

## Decisão

QA-02 permanece **NOT_STARTED / não promovido**. O verificador ficou mais preciso
sem inflar a cobertura: reconhece operações reais em processo e associa somente
arquivos compostos explicitamente identificáveis. Os 16 IDs acima continuam
pendentes até existir comportamento executado e asserção correspondente, ou até
que a validação externa/manual exigida seja realmente realizada.

Não foram alterados `CHECKPOINT.json`, `planning/REQUIREMENTS.json`,
`planning/STATUS.md` nem qualquer `evidence` global.
