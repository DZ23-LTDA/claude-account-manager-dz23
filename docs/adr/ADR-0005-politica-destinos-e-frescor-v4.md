# ADR-0005 — Política de destinos e frescor de evidência V4

- Status: aceito para implementação local
- Data: 2026-12-12
- Escopo: V4.2.1, SSRF e invalidação de evidência

## Decisão

Manter a política de destinos como biblioteca PowerShell própria, sem dependência
nova, com deny-by-default e allowlist exata por perfil. A decisão valida protocolo,
host, porta, metadados, userinfo, endereços resolvidos e redirecionamentos. O
consumidor deve chamar a política antes de cada conexão e redirecionamento. Até
existir transporte com pinning no nível da conexão, hostnames não literais são
negados pelo consumidor; somente IP literal explicitamente autorizado é aceito.

Usar um verificador estrito separado para promoção V4: a evidência precisa apontar
para o commit atual, árvore limpa, resultado dentro da raiz autorizada e hash do
artefato correspondente. O gate V3 legado continua aceitando ancestral alcançável
para não invalidar retroativamente suas evidências históricas.

## Motivos

- Não liberar redes privadas inteiras para permitir Ollama ou um gateway local.
- Não introduzir biblioteca sem auditoria de licença, segurança, manutenção e custo.
- Evitar que uma evidência histórica aprove código alterado.
- Preservar compatibilidade PowerShell 5.1 e PowerShell 7.

## Limites

O código atual não oferece pinning de hostname em tempo de conexão e não está
conectado ao binário/interface original do Claude Desktop. Hostnames externos ficam
bloqueados até um transporte fixado ser implementado e testado em ambiente isolado.
A política também não prova inferência real, paridade, preservação de contas ou
segurança da VM.

## Evidência local

- `tests/V4-SSRFPolicy.Tests.ps1`: allowlist, metadados, privados, userinfo,
  endereços resolvidos e redirecionamentos.
- `tests/V4-EvidenceFreshness.Tests.ps1`: commit atual, árvore, escopo e SHA-256.
- CI deve validar ambos os shells no SHA que incorpora esta ADR.
