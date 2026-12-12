# V4 — consumidor autorizado do gateway

`tools/Invoke-AuthorizedInferenceGateway.ps1` é o consumidor reutilizável para
integrações autorizadas: resolve o destino, aplica `InferenceEndpointPolicy` antes
da chamada, desabilita redirecionamento automático e revalida cada redirecionamento.

O chamador deve fornecer uma allowlist por perfil. Para testes determinísticos,
`ResolvedAddresses` pode ser fornecido; em uso normal o consumidor resolve o host
antes de cada tentativa. O corpo e os cabeçalhos não são gravados pelo consumidor.

Este artefato ainda não é uma alteração do binário ou da interface do Claude
Desktop e não prova EV1/V4-N1. A integração com o caminho oficial do app só pode
ser feita após a prova externa e as autorizações D8/D11 aplicáveis.
