# NUC-13 — decisão de stack

Data: 2026-12-12  
Estado: `N1-ACCEPTED / N2-PROPOSED`; a autorização do Adendo Executivo V3.1 cobre a manutenção
PowerShell/WPF no N1, mas não aprova migração nem fecha o requisito N2.

## Decisão provisória

Manter o legado PowerShell como implementação em uso até existir evidência de que uma
migração reduz defeitos atribuíveis à linguagem sem degradar distribuição, instalador,
updater ou a biblioteca de backup. Não iniciar uma migração C#/WPF nesta fatia.

## Medições necessárias antes de aprovar

- defeitos do G1 realmente atribuíveis à linguagem;
- tamanho do runtime por arquitetura e custo de distribuição;
- impacto no instalador e no updater;
- binding mantido para BKP-02 em x64 e ARM64;
- paridade completa da suíte NUC-10 nas duas implementações;
- preservação do legado até a paridade e rollback demonstrável.

## Limite e blocker

Não há build C#/WPF, binding x64/ARM64 ou suíte de paridade nesta fatia. `NUC-13` permanece
aberto para o aceite N2. O ADR aprovado para N1 não autoriza alterar a stack N2 nem o
instalador.

Para fins de rastreabilidade, o requisito NUC-13 permanece aberto até existir a aprovação
N2 e a suíte de paridade exigida; a aceitação N1 desta ADR não o promove.
