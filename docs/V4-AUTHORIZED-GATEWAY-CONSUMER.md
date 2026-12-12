# V4 — consumidor autorizado do gateway

`tools/Invoke-AuthorizedInferenceGateway.ps1` é o consumidor reutilizável para
integrações autorizadas: resolve o destino, aplica `InferenceEndpointPolicy` antes
da chamada, desabilita redirecionamento automático e revalida cada redirecionamento.

O chamador deve fornecer uma allowlist por perfil. O consumidor aceita por padrão
somente destinos IP literais: hostnames são recusados porque `Invoke-WebRequest`
pode resolver novamente o nome depois da validação. `ResolvedAddresses` serve para
testes determinísticos, não é uma prova de pinning. Um transporte com conexão
fixada por IP deverá ser homologado antes de liberar hostnames externos.

Este artefato ainda não é uma alteração do binário ou da interface do Claude
Desktop e não prova EV1/V4-N1. A integração com o caminho oficial do app só pode
ser feita após a prova externa e as autorizações D8/D11 aplicáveis.
