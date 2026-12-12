# ADR-0004 — Canal de atualização e instalação

- Status: aprovado para implementação offline; validação externa pendente
- Contexto: o DZ23 não deve executar scripts remotos nem aceitar um pin fornecido pelo mesmo download. O canal precisa preservar a instalação atual quando manifesto, artefato, assinatura ou health check falhar.
- Decisão: usar um pacote de release versionado, com manifesto assinado e raiz de confiança provisionada na instalação. A verificação é feita antes da troca; a troca ocorre em staging e mantém rollback da versão conhecida. O instalador continua per-user e a árvore instalada é conferida pelo manifesto local.
- Alternativas rejeitadas: `irm|iex` e atualização sem assinatura; confiar em URL/manifesto baixado sem raiz previamente provisionada; declarar Authenticode ou SmartScreen verificados sem um Windows limpo e certificado autorizado.
- Escopo verificável offline: formato do manifesto, monotonicidade, expiração, revogação, anti-freeze/mix-and-match, hash/tamanho, contrato Authenticode injetável, health check, rollback e manifesto da árvore instalada.
- Dependências externas: endpoint DZ23, certificado de produção com cadeia/EKU/timestamp, VM limpa, upgrade RC5 e comportamento SmartScreen. Sem essas dependências, UPD-08, INS-06 e INS-07 permanecem não promovidos.
- Evidência: `tests/UPD-03-07.Tests.ps1` e `tests/INS-05-07.Tests.ps1` usam apenas fixtures locais e validadores injetados.
- Owner: proprietário do projeto
- Data: 2026-12-12
