# ADR-0002 — Ferramentas de teste e análise estática

- Data: 2026-12-11
- Status: ACEITA PARA FERRAMENTAS DE DESENVOLVIMENTO
- Escopo: somente ambiente de desenvolvimento e CI; não entram no produto distribuído.

## Contexto

A máquina possui Windows PowerShell 5.1, PowerShell 7.7.1 e Pester 3.4.0 embutido. O projeto precisa de versões fixadas e suportadas para executar os testes em ambos os shells e análise estática. Pester 3.4.0 não será removido nem sobrescrito.

## Decisão

- Pester 6.3.0, licença Apache-2.0, como versão de teste fixada.
- PSScriptAnalyzer 1.25.0, licença MIT, como versão de análise estática fixada.
- Instalação por usuário (CurrentUser), lado a lado com o Pester 3.4.0 do Windows.
- PSGallery permanece Untrusted na configuração persistente. Durante a instalação, a política é elevada temporariamente no processo de instalação e restaurada em finally.
- CI instala exatamente essas versões e não usa MinimumVersion sem limite superior.
- O módulo só é aceito se a instalação/importação funcionar e a assinatura Authenticode dos arquivos assinados for válida; falha de assinatura aborta.
- Pester 6 será executado em Windows PowerShell 5.1 e PowerShell 7.7.1. A sintaxe dos testes será migrada sem reduzir cobertura.

## Justificativa e compatibilidade

Pester 6.3.0 é o release estável publicado em 2026-12-05 e declara suporte a Windows PowerShell 5.1 e PowerShell 7.4 ou superior. PSScriptAnalyzer 1.25.0 é o release estável atual, com mínimo PowerShell 5.1 e sem dependências de módulo. A máquina possui PowerShell 7.7.1, portanto atende ao mínimo informado para a linha 6 do Pester.

## Fontes oficiais consultadas em 2026-12-11

- Pester releases: https://github.com/pester/Pester/releases
- Pester instalação/compatibilidade: https://pester.dev/docs/introduction/installation
- Pester licença: https://github.com/pester/Pester/blob/main/LICENSE
- PSScriptAnalyzer releases: https://github.com/PowerShell/PSScriptAnalyzer/releases
- PSScriptAnalyzer Gallery: https://www.powershellgallery.com/packages/PSScriptAnalyzer/1.25.0
- PSScriptAnalyzer licença: https://github.com/PowerShell/PSScriptAnalyzer/blob/main/LICENSE

## Consequências

- Os testes legados serão atualizados para a API do Pester 6 quando necessário; nenhum teste será removido ou enfraquecido.
- Pester 3.4.0 permanece disponível para comparação histórica, mas não é o alvo de CI.
- Dependências de CI ficam pinadas por versão e ações GitHub por SHA integral.
- A instalação local não altera a política persistente de confiança do PSGallery.
