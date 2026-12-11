# QUI-06 — revisão de código: prova de ociosidade

Data da revisão: 2026-12-11  
Revisor: Codex (self-verified; não é aprovação independente)  
Revisão do código: `eeb6e2411885e3da8bf57cb9a503667ba2930151` (`claude-contas.ps1`)

## Escopo auditado

Foram examinadas as funções que identificam, associam e encerram instâncias, além das decisões de backup/restauração/exclusão e do fluxo de login assistido:

- `Get-DesktopProcesses`, `Get-MainProcesses`, `Test-SameFolder`, `Get-InstanceOf` e `Get-DefaultInstance`;
- `Stop-Tree`;
- `Backup-Profile`, `Restore-Profile`, `Invoke-ExcluirDados` e `Invoke-Remover`;
- `Invoke-Entrar` e os pontos de decisão que consultam processos.

## Resultado

As decisões de processo usam existência, caminho executável, linha de comando, `--user-data-dir`, PID e confirmação de encerramento cooperativo. Não usam CPU, `ProcessorTime`, `WorkingSet`, `StartTime`, `CreationTime` ou `LastWriteTime` como prova de que uma instância está ociosa.

As ocorrências da propriedade exata `LastWriteTime` observadas têm escopo diferente e não são prova de ociosidade:

1. limpeza de arquivos antigos de saída em `Start-ClaudeWith`;
2. exposição de `LastSeen` do log em `Get-ProfileState`;
3. detecção de uma linha de login mais nova que o instante inicial em `Invoke-Entrar`.

Usos de `LastWriteTimeUtc` em inventário/ordenação de artefatos de backup ficam fora desta conclusão e não são tratados como sinal de ociosidade de processo.

O teste dedicado `tests/QUI-06.Tests.ps1` delimita essas funções e rejeita regressão de métricas de CPU ou tempo nas decisões de processo/operação. Ele não afirma que o produto possui uma sonda de ociosidade; registra apenas que essas métricas não são usadas como prova.

## Evidência reproduzível

- `rg -n "\\bLastWriteTime\\b|ProcessorTime|WorkingSet|StartTime|CreationTime" claude-contas.ps1` foi conferido contra os limites funcionais acima; as três ocorrências da propriedade exata `LastWriteTime` permanecem nos usos não relacionados à prova de ociosidade.
- `tests/QUI-06.Tests.ps1` executado com Pester no PowerShell 7: 3 testes passaram, 0 falharam.
- O Windows PowerShell 5.1 não foi considerado evidência nesta máquina porque o módulo Pester compatível não está instalado.

## Conclusão limitada

✅ O requisito QUI-06 é atendido no escopo auditado: CPU e mtime não são usados como prova de ociosidade. Esta conclusão deve ser reavaliada se novas funções passarem a decidir estado de processo ou segurança de operações.
