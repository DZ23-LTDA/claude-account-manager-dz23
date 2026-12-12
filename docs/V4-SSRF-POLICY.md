# V4 — política de destinos de inferência

`tools/InferenceEndpointPolicy.ps1` implementa a primeira camada local de decisão para destinos de inferência:

- deny-by-default;
- allowlist exata por perfil (protocolo, host e porta);
- exceção explícita para loopback autorizado, como Ollama em `127.0.0.1:11434`;
- bloqueio de endpoints de metadados, esquemas não HTTP(S), userinfo e destinos privados não autorizados.

Os testes em `tests/V4-SSRFPolicy.Tests.ps1` cobrem destinos positivos e negativos sem realizar conexões de rede.

## Limites ainda abertos

Esta política não é, sozinha, prova de SSRF completa nem está declarada como integrada ao gateway de produção. A homologação V4.2.1 ainda precisa de:

1. resolução DNS controlada e revalidação do IP antes da conexão;
2. bloqueio/revalidação de cada redirecionamento;
3. proteção contra DNS rebinding durante a conexão;
4. testes em ambiente isolado e auditoria do consumidor que aplica a política;
5. registro sanitizado do perfil e da decisão, sem URL com credencial ou conteúdo privado.

Nenhuma rede privada inteira é liberada por esta implementação.
