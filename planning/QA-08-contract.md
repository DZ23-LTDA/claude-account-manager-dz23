# QA-08 — contrato de revisão independente

```yaml
id: QA-08
version: 1.0.0
date: 2026-12-11
scope: quality-reproducibility-validation-documentation
closure: independent-reviewed
```

## Objetivo e limite

QA-08 exige uma revisão independente, somente leitura, que tente quebrar
invariantes do plano e registre achados, retestes e limites. Este contrato
valida a qualidade do processo de revisão e a reprodutibilidade do seu pacote
documental; não valida contas, sessões ou comportamento de Claude em produção.

Fora do escopo, e inválido como alegação de QA-08: login real; conta real;
credencial, token, cookie ou dado pessoal; E2E com Claude; desempenho, soak,
UI Automation, pentest, instalação ou promoção de requisitos no catálogo.

## Invariantes obrigatórios

1. **Proveniência:** cada conclusão do relatório identifica se a base é
   `synthetic` ou `repository-docs`; ausência de proveniência reprova o pacote.
2. **Determinismo:** a checagem usa somente arquivos versionados, Pester 6.3.0,
   PowerShell 7, UTF-8, locale invariável e nenhum relógio, rede, aleatoriedade
   ou processo externo. O comando reprodutor é fixo:
   `pwsh -NoProfile -Command "Import-Module Pester -RequiredVersion 6.3.0;
   Invoke-Pester -Path .\\tests\\QA-08.Tests.ps1 -Output Normal"`.
3. **Somente leitura:** o revisor não edita o repositório, não executa o
   aplicativo e não acessa credenciais. O teste QA-08 só lê os três artefatos
   do contrato e os documentos de referência declarados.
4. **Achado rastreável:** cada achado possui ID estável `QA08-F###`, severidade,
   fato ou hipótese, localização/probe, esperado, observado, evidência,
   reteste, decisão binária (`OPEN`, `RETEST_REQUIRED` ou `CLOSED`) e limite.
5. **Reteste:** um achado só pode ser `CLOSED` quando o mesmo probe, ou um
   teste de regressão identificado, for executado novamente e passar. Alteração
   do contrato invalida conclusões anteriores até nova execução.
6. **Independência:** a revisão advisory é identificada por modelo/pessoa e
   não é confundida com `self-verified`; o teste local verifica o contrato,
   não substitui a revisão independente.

## Critérios binários de aceite

- **QA08-C01:** contrato, relatório e teste existem nos caminhos previstos.
- **QA08-C02:** o contrato define escopo, não-objetivos, proveniência,
  determinismo, somente leitura, achado, reteste, independência e reprovação.
- **QA08-C03:** o relatório contém pelo menos um achado com ID estável,
  esperado/observado, probe e reteste, e declara o resultado da revisão.
- **QA08-C04:** o relatório declara explicitamente `REAL_ACCOUNTS: NOT_RUN` e
  não apresenta execução de conta real como evidência.
- **QA08-C05:** o teste reproduzível confirma que este pacote é documental,
  contém os limites `REAL_ACCOUNTS: NOT_RUN` e não contém marcadores de execução
  de aplicativo, rede, credencial ou mutação de produção; qualquer ausência ou
  marcador inválido reprova. A ausência operacional de rede/processos é um
  limite declarado, não uma alegação de instrumentação do sistema.

## Critérios de reprovação

Reprovar QA-08 se houver evidência sem proveniência; alegação de conta real;
credencial/PII; comando não determinístico; achado sem reteste; revisão sem
identificação independente; ou arquivo fora do escopo autorizado.

## Rastreabilidade e evidência

| Item | Artefato | Checagem |
|---|---|---|
| QA08-C01–C04 | `docs/QA-08-validation.md` | `tests/QA-08.Tests.ps1` |
| QA08-C05 | `tests/QA-08.Tests.ps1` | Pester 6.3.0, PowerShell 7 |
| QA-08 do plano | `planning/PLANO_MASTER_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md:265` | revisão documental independente |

Este contrato não altera `planning/REQUIREMENTS.json`, `planning/STATUS.md`,
checkpoint ou evidence. A promoção do requisito permanece uma decisão/gate
separado.
