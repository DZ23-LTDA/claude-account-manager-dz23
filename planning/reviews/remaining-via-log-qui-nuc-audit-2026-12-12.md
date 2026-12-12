# Auditoria — VIA/LOG/QUI/NUC restantes

Data: 2026-12-12. Escopo: VIA-03,VIA-04,VIA-05,VIA-06,LOG-05,QUI-07,NUC-13.
Restrição cumprida: sem contas reais, credenciais, processos Claude ou alteração de CHECKPOINT, REQUIREMENTS, STATUS e evidence global.

## Resultado

`VIA-05`: candidato genuinamente concluível offline. O gate de versão desconhecida ou smoke reprovado bloqueia `AbrirTodas`, restauração, remoção e exclusão; a CLI conserva o código de bloqueio 1.

EVIDENCE: `rg -n 'Assert-VersionCompatibilityForMutation|function Restore-Profile|function Invoke-ExcluirDados|function Invoke-Remover' claude-contas.ps1` -> helper em `claude-contas.ps1:2315`, aplicado em `1921`, `2691` e `2736`.

`QUI-07`: candidato genuinamente concluível offline. O adapter P/Invoke consulta `rstrtmgr.dll`; um arquivo fixture mantido aberto é detectado e bloqueia a operação sem encerrar processo.

EVIDENCE: `rg -n 'Ensure-RestartManagerNativeType|Get-RestartManagerOwners|Restart Manager detectou' claude-contas.ps1` -> adapter em `claude-contas.ps1:700-838` e integração em `1209-1221`.

`VIA-03`: não concluível offline; exige duas contas distintas, reinício do app/Windows, sentinelas e roteiro assinado pelo dono (`planning/REQUIREMENTS.json:21-27`).

`VIA-04`: não concluível offline; exige a quantidade de perfis que o dono usa de fato (`planning/REQUIREMENTS.json:30-36`).

`VIA-06`: não concluível offline; a matriz deixa callback, MCP, Cowork, extensões e notificações como `NÃO TESTADO`, e falta a lista de recursos usados pelo dono (`docs/VIA-06-resource-matrix.md:8-15`).

`LOG-05`: não concluível offline; Google, magic link e SSO estão `NOT_TESTED`, mas o aceite exige o método usado pelo dono em sessão autorizada (`planning/REQUIREMENTS.json:102-107`, `planning/reviews/LOG-05-authentication-matrix.md:6-15`).

`NUC-13`: não concluível offline; o ADR está `PROPOSED` e faltam aprovação do dono, C#/WPF, x64/ARM64 e paridade (`planning/REQUIREMENTS.json:291-296`, `planning/reviews/NUC-13-stack-decision.md:21-25`).

## Verificações

EVIDENCE: `Invoke-Pester -Path tests/VIA-05.Tests.ps1,tests/QUI-07-integration.Tests.ps1,...` -> 10 testes passaram, 0 falhas, 0 ignorados; testes novos em `tests/VIA-05.Tests.ps1:3-55` e `tests/QUI-07-integration.Tests.ps1:3-31`.

EVIDENCE: parser PowerShell 5.1 e pwsh -> 0 erros em `claude-contas.ps1`.

EVIDENCE: `Invoke-ScriptAnalyzer` na implementação e nos dois testes novos -> 0 findings Error.

EVIDENCE: `git diff --check` -> sem erros de whitespace.

EVIDENCE: `git diff --name-only -- .dz23/CHECKPOINT.json planning/REQUIREMENTS.json planning/STATUS.md .dz23/evidence.jsonl` -> saída vazia; artefatos globais intactos.

## Estado oficial

Após a execução do Test-Gate, VIA-05 e QUI-07 foram promovidos. O checkpoint atual está em **86/104 requisitos verificados — 82,7%**, `NOT_RELEASE_READY`. Os requisitos externos continuam sem aceite integral.
