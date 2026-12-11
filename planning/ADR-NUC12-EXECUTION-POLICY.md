# ADR-NUC12 — ExecutionPolicy em atalhos e tarefas

- Status: aceito para N1, revisão obrigatória antes de N2.
- Data: 2026-12-11.
- Escopo: ocorrências de `-ExecutionPolicy Bypass` usadas para iniciar scripts do próprio pacote.

## Decisão

Em N1, manter `-NoProfile -ExecutionPolicy Bypass -File` somente nos atalhos, na tarefa agendada e nos encadeamentos internos já existentes, porque o produto é distribuído como scripts PowerShell sem assinatura Authenticode e precisa funcionar quando a política efetiva do usuário é `Restricted` ou `AllSigned`. `Bypass` altera a política do processo filho; não eleva privilégios, não altera a política persistente do computador e não executa conteúdo remoto.

As ocorrências são limitadas a caminhos locais do pacote, com argumentos controlados pelo próprio gerenciador. O uso não é autorização para download, execução de script remoto ou instalação elevada.

## Alternativa avaliada

Remover `Bypass` e depender da política vigente seria preferível para N2, mas torna a execução não determinística em instalações sem assinatura. A alternativa de assinar todos os scripts e executar sob `AllSigned` depende de certificado e cadeia de distribuição que ainda não existem; portanto não pode ser alegada como pronta.

## Plano N2 e limite

Antes de qualquer release N2, eliminar `Bypass` ou substituí-lo por execução de artefato assinado e verificado, com teste sob `Restricted`, `RemoteSigned` e `AllSigned`. Se a cadeia de assinatura não estiver disponível, o release deve permanecer `NOT_RELEASE_READY`.

## Evidência

EVIDENCE: `rg -n "ExecutionPolicy Bypass" claude-contas.ps1 installer install.ps1 tools` -> ocorrências enumeradas em caminhos locais; nenhuma política persistente é alterada pelo código revisado.
