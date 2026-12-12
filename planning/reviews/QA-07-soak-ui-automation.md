# QA-07 — soak de 24 horas e UI Automation

Data: 2026-12-12  
Estado: `NOT_TESTED`.

## Soak

O soak de 24 h não foi executado. Não há processo Claude real, conta, sessão ou
agendador de longa duração autorizado nesta fatia. Um teste curto em TestMode não é
equivalente ao soak e não será contado como tal.

## UI Automation

Não foi executado Narrator/UI Automation real nem inspeção de árvore de acessibilidade.
Os testes de contrato existentes cobrem propriedades do script, mas não comprovam
interação com o desktop, DPI, foco ou leitor de tela.

## Critério de fechamento

O dono precisa executar um relatório datado em máquina de homologação, com commit,
build do Windows, PowerShell, duração efetiva, eventos de falha e evidências de UI
Automation. Até lá, `QA-07` permanece bloqueado e `NOT_RELEASE_READY`.
