# REVISÃO INDEPENDENTE V3.0 — CLAUDE ACCOUNT MANAGER DZ23

Prompt para outra IA ou pessoa revisar o projeto. Use este arquivo isolado do goal de execução.

## Tarefa

Não implemente nada. Leia integralmente `PLANO_MASTER_..._V3.md`, `GOAL_MASTER_..._V3.md` e o código do pacote. Avalie separadamente a especificação, a executabilidade e o código existente.

## Como avaliar

- Para cada achado, cite arquivo, função e linha, ou o ID do requisito.
- Separe fato observado, inferência e proposta.
- Procure: contradições entre requisitos; requisito sem teste de aceite decidível; teste que não prova o que o requisito afirma; risco de perda de dados; uso de criptografia; confiança de atualização; instalação; concorrência com aplicativo externo; compatibilidade; requisito classificado no nível errado (N1 ou N2).
- Verifique se os experimentos E1 a E6 têm regra de decisão clara e se algum fato ainda não medido está sendo tratado como certo.
- Não repita item já coberto sem explicar por que a cobertura é insuficiente.
- Não exija garantia absoluta contra processo externo não cooperativo; proponha limite testável.
- Não declare teste executado sem evidência. Extensão do plano não é argumento de qualidade.
- Alegações factuais sobre produtos de terceiros (Claude Desktop, Windows, bibliotecas) precisam de fonte e data; sem fonte, marque como hipótese.

## Formato da resposta (português)

1. Nota de especificação, de executabilidade e de código, cada uma com justificativa.
2. Achados, com prioridade P0, P1 ou P2.
3. Correções precisas no plano: ID do requisito, texto novo, teste de aceite, nível e tipo.
4. Correções no goal.
5. Ordem de execução revisada, se discordar.
6. Critérios de parada e riscos residuais.
7. Parecer: APROVADO PARA EXECUÇÃO ou REVISÃO NECESSÁRIA.

A decisão final é do proprietário.