# ADR NUC-13 — PowerShell/WPF no escopo N1

- Status: aceito para N1; a aceitação funcional de NUC-13 continua pendente.
- Data: 2026-12-12
- Decisor: proprietário do projeto (autorização registrada no Adendo Executivo V3.1)

## Decisão

Manter PowerShell 5.1 + WPF como a arquitetura suportada para o cliente desktop N1. A
implementação deve permanecer compatível com Windows PowerShell 5.1, usar TestMode para
testes e não depender de processos reais do Claude para validação local.

## Comparação

| Critério | PowerShell/WPF | C#/.NET |
|---|---|---|
| Entrega N1 existente | reutiliza o código e os scripts atuais | exigiria reescrita e novo empacotamento |
| Compatibilidade imediata | Windows PowerShell 5.1 já é o alvo | exigiria fixar runtime e pipeline |
| Operação/diagnóstico | simples de inspecionar e auditar em campo | binário mais fechado, porém mais previsível |
| Segurança | exige disciplina para não executar texto importado e sanitizar entradas | oferece tipagem e APIs mais fortes, mas não elimina decisões de segurança |
| Migração | baixo custo agora; dívida técnica controlada por contratos/testes | custo alto agora; opção futura para N2 |

## Limites e aceite

Esta decisão não declara NUC-13 verificado. O aceite ainda exige executar o conjunto definido
no plano original em ambiente compatível, incluindo empacotamento e evidência do proprietário.
Uma futura migração para C#/.NET só deve ser aberta como mudança de arquitetura, com ADR novo.

EVIDENCE: `Get-Content planning/ADR-NUC13-POWERSHELL-WPF-N1.md` -> decisão e limites registrados (este arquivo)
