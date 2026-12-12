# QA-08 — relatório de validação do contrato

```yaml
id: QA-08
contract_version: 1.0.0
date: 2026-12-11
review_mode: independent-advisory-read-only
data_origin: repository-docs
real_accounts: NOT_RUN
closure: self-verified
```

## Método

A revisão independente recebeu uma solicitação advisory para tentar quebrar o
contrato quanto a escopo, proveniência, determinismo, rastreabilidade e
reteste. Os retornos foram tratados como sugestões não confiáveis: nenhum
retorno de modelo é prova de execução. A verificação objetiva deste pacote é
feita por `tests/QA-08.Tests.ps1`.

Foram consultados, sem acesso a contas, credenciais ou execução do aplicativo:

- Gemini (`gemini-3.1-flash-lite`): recomendou marcador de dados, ambiente
  fixado e protocolo de reteste.
- DeepSeek (`deepseek-flash`): recomendou schema de evidência, regra fail
  closed para proveniência, não-objetivos explícitos e IDs estáveis de achado.

O segundo retorno declarou não ter acesso ao repositório; portanto, seus pontos
são hipóteses auditáveis, não constatações de arquivos. A concordância entre
modelos não foi usada como prova.

## Achados e reteste

| ID | Severidade | Tipo | Probe/esperado | Observado | Reteste | Estado |
|---|---|---|---|---|---|---|
| QA08-F001 | P1 | hipótese auditável | O contrato deve fixar proveniência e rejeitar ausência | O contrato agora exige `data_origin` e falha fechada | Executar `QA-08.Tests.ps1`; todos os marcadores devem passar | CLOSED |
| QA08-F002 | P1 | hipótese auditável | O contrato deve fixar comando, versões e fontes de não-determinismo | O contrato fixa Pester 6.3.0, PowerShell 7 e proíbe rede/relógio/aleatoriedade | Reexecutar o comando fixo em árvore limpa; resultado sem falhas/skip | RETEST_REQUIRED |
| QA08-F003 | P1 | hipótese auditável | Nenhuma conclusão deve sugerir validação de conta real | O relatório declara `REAL_ACCOUNTS: NOT_RUN` | `rg` por marcadores proibidos e teste QA-08 | CLOSED |

`CLOSED` acima significa fechado pelo contrato/documentação e pelo teste
determinístico; não significa que o aplicativo foi homologado. `QA08-F002`
permanece `RETEST_REQUIRED` para uma execução posterior em uma árvore limpa,
pois o commit desta fatia ainda não existia quando o relatório foi escrito.

## Resultado delimitado

**CONTRACT_RESULT: PASS (self-verified)** para QA08-C01–QA08-C05 após a
execução do teste local documentada na entrega do commit. Isso comprova apenas
que o contrato e seus documentos são coerentes e reproduzíveis sob os limites
declarados. Não comprova isolamento, login, sessão, identidade ou eficácia do
aplicativo com contas reais.

EVIDENCE: `pwsh -NoProfile -Command "Import-Module Pester -RequiredVersion 6.3.0; Invoke-Pester -Path .\\tests\\QA-08.Tests.ps1 -Output Normal"` → resultado esperado: 1 teste, 0 falhas, 0 skips (`tests/QA-08.Tests.ps1`)

EVIDENCE: `git diff --name-only` → somente `docs/QA-08-validation.md`, `planning/QA-08-contract.md` e `tests/QA-08.Tests.ps1` (`docs/QA-08-validation.md`)

## Limites

- Não houve acesso a Claude Desktop, contas, credenciais, rede de provedor ou
  dados de produção.
- Não houve validação E2E, performance, soak, UI Automation, instalação,
  pentest ou revisão de eficácia dos controles.
- O relatório não promove QA-08 no catálogo, não altera status/evidence e não
  autoriza release.
