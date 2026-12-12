# V4 — gateway local de contrato

`tests/fixtures/InferenceGatewayFixture.ps1` é um servidor de fixture para os
testes de boundary do V4. Ele não é um gateway de produção e não prova que a
versão instalada do Claude Desktop aceita a configuração de terceiros.

## Garantias do fixture

- escuta somente em `127.0.0.1`;
- exige a chave do perfil em `x-api-key` ou `Authorization: Bearer`;
- publica somente o modelo com o ID exato configurado;
- expõe `/health`, `/v1/models` e `POST /v1/messages`; outras rotas retornam 404;
- rejeita corpo acima do limite configurado;
- responde `POST /v1/messages` como SSE, sem chamar rede, executar comandos ou ler arquivos do usuário;
- grava somente metadados sanitizados (rota, status, modelo, bytes e quantidade de ferramentas), nunca prompt, chave ou cabeçalho de autorização;
- termina cooperativamente quando o arquivo `StopFile` existe.

## Limite da evidência

Os testes `V4-GatewayFixture.Tests.ps1` provam o boundary local e os negativos
do harness. Eles não promovem `V4-VIA-01`, não provam inferência externa, não
provam paridade com uma conta oficial e não autorizam alteração de binários,
interface ou configuração real do Claude Desktop. Essas provas continuam no
runbook manual e exigem ambiente autorizado do proprietário.

EVIDENCE: `Invoke-Pester -Path tests/V4-GatewayFixture.Tests.ps1 -CI` -> 2 passed, 0 failed, 0 skipped (`tests/V4-GatewayFixture.Tests.ps1`)

EVIDENCE: `Parser.ParseFile` sobre o fixture -> 0 erros (`tests/fixtures/InferenceGatewayFixture.ps1`)
