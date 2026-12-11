# BLOCKERS — CLAUDE ACCOUNT MANAGER DZ23 V3

## BLOQUEADO POR SEGURANÇA / AMBIENTE

- E1/E2: há processos Claude Desktop ativos no usuário proprietário, observados no executável legado `app-18.57950.2`, além de outros processos relacionados. Não será iniciada uma instância de teste enquanto não houver garantia de que o app não redirecionará a solicitação para uma sessão ativa. Nenhum processo será fechado pelo agente.
- VIA-03/VIA-04/LOG-05/E3/E4: exigem ações manuais do proprietário em contas descartáveis/autorizadas. O agente não acessa tokens, cookies, credenciais ou URLs de callback.
- E5: ainda não houve observação temporal de uma atualização. Snapshot de 11/12/2026 mostra versões instaladas até 19.9903.1 e processos ativos em 18.57950.2. Registrar como divergência de versão, não como prova de atualização durante tarefa.

## DEPENDÊNCIAS DE FERRAMENTAS

- PSScriptAnalyzer 1.25.0 não instalado. PSGallery está configurado como Untrusted; a consulta Find-Module não concluiu durante a sessão. Não foi alterada a política de confiança do repositório.
- Windows PowerShell 5.1 e Pester 3.4.0 estão disponíveis; PowerShell 7 precisa ser validado. O teste atual passou em Pester 3.4.0, mas a matriz CI deve usar versões fixadas e compatíveis.
- .NET runtime 8.0.34 presente; SDK .NET ausente. Não bloqueia N1, pois D6 mantém PowerShell até N1.

## DEPENDÊNCIAS N2

- Certificado Authenticode real e endpoint de atualização DZ23.
- VM limpa, Windows 10 em build suportada, Windows ARM64 e soak de 24 horas.
- Publicação externa e assinatura dependem de autorização específica do proprietário.

## REVISÃO INDEPENDENTE

O arquivo REVISAO_INDEPENDENTE_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md é um prompt de auditoria, não um parecer executado. QA-08 permanece pendente até receber relatório independente real com achados e retestes.

## REGRA

Nenhum bloqueio autoriza interromper tarefas do Claude, ler credenciais, alterar perfis reais, reduzir requisitos ou declarar RELEASE_READY.
