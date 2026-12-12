# Auditoria direcionada — BKP-09, UPD-08, INS-06, INS-07, SEG-05, QA-05, QA-06 e QA-07

Data: 2026-12-12  
Escopo: somente os oito requisitos solicitados.  
Revisor: Codex (self-verified; não é homologação independente)

## Regra de decisão

Esta auditoria distingue contrato offline, implementação local e homologação que
depende de ambiente, certificado, endpoint, proprietário ou máquina de laboratório.
Nenhum resultado abaixo altera `planning/REQUIREMENTS.json`, checkpoint, status ou
evidence global. Nenhuma conta, credencial, processo Claude, política de segurança
ou sistema externo foi usado.

## Resultado consolidado

| Requisito | Estado auditado | Fatia offline legítima | Limite que impede promoção |
|---|---|---|---|
| BKP-09 | `NOT_STARTED` | Não há implementação local segura a promover antes de E3 | E3 decide o que é recuperável; falta modo portátil com senha, Argon2id calibrado e chave de recuperação exportável |
| UPD-08 | `NOT_STARTED` | Validadores locais de UPD-03–07 permanecem verificáveis com fixtures | Endpoint e certificado reais, atualização ponta a ponta e canal autorizado não existem nesta sessão |
| INS-06 | `NOT_STARTED` | O roteiro pode ser preparado offline | VM limpa, conta padrão, upgrade RC5 e migração upstream não foram executados |
| INS-07 | `NOT_STARTED` | A documentação pode ser conferida offline | EXE/componentes assinados com timestamp e verificação em máquina limpa exigem infraestrutura de assinatura |
| SEG-05 | `NOT_STARTED` | Registro sintético, controles fail-closed e regressões locais são verificáveis | Dois achados médios mitigados ainda não têm aceite do proprietário |
| QA-05 | `NOT_STARTED` | Matriz e limites estão documentados | Windows 10 suportado, ARM64, KFM, proxy, EDR, WDAC e CLM exigem ambientes de homologação |
| QA-06 | `NOT_STARTED` | O contrato de medição e a rejeição de amostras ausentes são verificáveis | Não existem 30 amostras frias + 30 quentes do painel real com dez perfis e hardware registrado |
| QA-07 | `NOT_STARTED` | O relatório pode exigir duração e UI Automation reais | Soak de 24 h e árvore de acessibilidade/UI Automation não foram executados |

## Fatia offline genuinamente executável

A única fatia selecionada que pode ser validada sem dependência externa é a
reexecução do contrato de `SEG-05`: o registro sintético comprova que não há achado
crítico/alto aberto, que os controles perigosos permanecem fail-closed e que a
promoção continua recusada enquanto os dois aceites médios estiverem pendentes.
Isso é progresso de verificação local, não fechamento do requisito.

Os validadores de atualização de `UPD-03`–`UPD-07` também são uma fatia offline
legítima, mas não são evidência de `UPD-08`: fixture assinada/injetada não prova
endpoint, certificado ou atualização real.

## Achados por requisito

### BKP-09

O plano condiciona o requisito ao experimento E3. O núcleo atual protege o envelope
local com DPAPI CurrentUser; a auditoria não encontrou implementação de Argon2id,
modo portátil ou chave de recuperação exportável. Implementar uma nova criptografia
antes de E3 seria uma decisão de formato e recuperação sem critério de produto.

`BKP-09` permanece `NOT_STARTED`; não deve ser promovido por teste sintético de
DPAPI nem por documentação.

EVIDENCE: `rg -n -i 'argon|portable|recovery.?key' claude-contas.ps1 tools tests docs planning` -> não há implementação de modo portátil/Argon2id/chave de recuperação; `planning/PLANO_MASTER_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md:173` condiciona BKP-09 a E3.

### UPD-08

O ADR-0004 separa explicitamente os validadores offline do endpoint, certificado,
cadeia/EKU/timestamp e infraestrutura de produção. A suíte local passa apenas os
casos de artefato e validadores injetados; isso não é atualização ponta a ponta.

EVIDENCE: `Invoke-Pester -Path tests/UPD-03-07.Tests.ps1` -> 3 passed, 0 failed, 0 skipped; `docs/adr/ADR-0004-canal-de-atualizacao-e-instalacao.md:8` mantém UPD-08 não promovido sem endpoint/certificado reais.

### INS-06 e INS-07

Os documentos de release mantêm ambos como não verificados. A suíte só confere que
essa limitação não é apagada e que SmartScreen não é prometido como ausente; ela não
substitui uma VM descartável, uma conta padrão, um upgrade RC5, uma migração upstream
ou uma assinatura real com timestamp.

EVIDENCE: `Invoke-Pester -Path tests/INS-05-07.Tests.ps1` -> 2 passed, 0 failed, 0 skipped; `docs/INSTALL-RELEASE.md:14-23` registra INS-06/INS-07 como não verificados.

### SEG-05

O registro sintético contém zero achados críticos/altos abertos. Permanecem dois
achados médios mitigados, porém sem aceite do proprietário: corrida com processo
externo não cooperativo e confiança de atualização remota indisponível até existir
canal assinado. O teste deliberadamente falha a elegibilidade de promoção nesse
estado; não há base para transformar `ownerAcceptance=false` em aceite.

EVIDENCE: `Invoke-Pester -Path tests/SEG-05.Tests.ps1` -> 3 passed, 0 failed, 0 skipped; `tests/SEG-05.Tests.ps1:26-59` mantém os dois médios com `ownerAcceptance = $false` e rejeita promoção.

### QA-05

Unicode e caminho longo aparecem somente como `FIXTURE_ONLY`. VM limpa, Windows 10,
ARM64, KFM, proxy autenticado, EDR, WDAC e CLM estão `NOT_TESTED`. Não se deve
extrapolar o Windows 11 atual para esses cenários nem alterar políticas locais para
forçar uma aprovação.

EVIDENCE: `Invoke-Pester -Path tests/QA-05.Tests.ps1` -> 1 passed, 0 failed, 0 skipped; `planning/reviews/QA-05-environment-matrix.md:10-28` lista os cenários e limitações.

### QA-06

O critério exige 30 amostras frias, 30 quentes, painel com dez perfis, p95 ≤ 3 s,
resposta ≤ 200 ms e hardware registrado. A documentação atual marca todas as
amostras como `NOT_RUN`. Medir somente filesystem, criar números sintéticos ou usar
uma fixture sem o painel WPF seria proxy e não fecharia o requisito.

EVIDENCE: `Invoke-Pester -Path tests/QA-06.Tests.ps1` -> 1 passed, 0 failed, 0 skipped; `planning/reviews/QA-06-performance-baseline.md:4-26` registra 30+30 como `NOT_RUN` e não promove QA-06.

### QA-07

Não foi iniciado soak de 24 horas nem UI Automation/Narrator real. Testes de contrato
que exigem essas evidências são úteis para impedir promoção acidental, mas não são a
execução do soak nem inspeção da árvore de acessibilidade.

EVIDENCE: `Invoke-Pester -Path tests/QA-07.Tests.ps1` -> 1 passed, 0 failed, 0 skipped; `planning/reviews/QA-07-soak-ui-automation.md:6-22` mantém ambos como `NOT_TESTED`.

## Verificação executada

EVIDENCE: `Invoke-Pester` sobre BKP-02-03-08, UPD-03-07, INS-05-07, SEG-05, QA-05, QA-06 e QA-07 -> **15 passed, 0 failed, 0 skipped**; os testes foram executados em fixtures/TestMode e não alteraram artefatos globais.

Conclusão: não há promoção legítima nesta fatia. `SEG-05` tem a melhor fatia
offline para continuidade, mas requer aceite explícito do proprietário para os dois
achados médios; os demais limites permanecem externos ou condicionados a ensaios
reais. O projeto continua `NOT_RELEASE_READY`.
