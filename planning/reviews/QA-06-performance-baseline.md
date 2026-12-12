# QA-06 — baseline de desempenho

Data: 2026-12-12  
Estado: `NOT_TESTED` para o produto; nenhuma métrica foi promovida a gate.

## Critério exigido

O plano pede painel com dez perfis em p95 ≤ 3 s, resposta ≤ 200 ms, 30 amostras
frias e 30 quentes, com hardware registrado. Uma execução legítima precisa registrar
commit, build do Windows, PowerShell, versão do Claude, CPU, RAM, armazenamento,
temperatura/estado relevante e se a amostra foi fria ou quente.

## Limite desta fatia

Não foi iniciado o GUI real nem Claude Desktop. Não foram inventados tempos a partir
de uma operação de filesystem, e não há credenciais ou processos reais envolvidos.
Consequentemente, a matriz abaixo é um contrato de execução, não um resultado:

| Série | Amostras requeridas | Resultado | Gate |
|---|---:|---|---|
| fria | 30 | NOT_RUN | não avaliado |
| quente | 30 | NOT_RUN | não avaliado |
| painel com dez perfis | p95 ≤ 3 s | NOT_RUN | não avaliado |
| resposta de ação | ≤ 200 ms | NOT_RUN | não avaliado |

`QA-06` não deve ser promovido por este documento. O próximo passo é uma medição
controlada em fixture de dez perfis e, separadamente, uma homologação do GUI pelo dono.
