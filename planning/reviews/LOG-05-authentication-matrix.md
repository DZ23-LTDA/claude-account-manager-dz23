# LOG-05 — métodos de autenticação

Data: 2026-12-12  
Estado: `NOT_TESTED` nesta máquina.

| Método | Estado | Limite |
|---|---|---|
| Google | NOT_TESTED | Não usar conta real nem capturar callback |
| magic link | NOT_TESTED | Não solicitar ou armazenar link real |
| SSO | NOT_TESTED | Requer IdP/tenant autorizado pelo dono |

Nenhum método foi simulado como sucesso. Fixtures/TestMode só podem validar que o
gerenciador não grava tokens, cookies ou URLs de callback; isso não testa a autenticação
do provedor. O aceite N2 exige que o método usado pelo dono seja testado em sessão
autorizada e que o resultado sanitizado seja anexado ao relatório.
