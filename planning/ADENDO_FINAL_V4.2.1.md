# ADENDO FINAL V4.2.1 — APROVAÇÃO TÉCNICA E EXECUÇÃO AUTÔNOMA

Este artefato registra a incorporação operacional do adendo recebido em 12/12/2026 ao Plano e ao Goal V4.2. O texto recebido permanece preservado no histórico da sessão; esta versão transforma suas obrigações em rastreabilidade executável.

## Regras incorporadas

- SSRF: negar por padrão; permitir apenas destinos por perfil; exceções explícitas para Ollama/gateways locais; validar protocolo, hostname, IP, porta, DNS, redirecionamentos e rebinding; bloquear metadados e destinos arbitrários.
- Isolamento: provar identidade, ACL, permissões, processos, diretórios, credenciais, recursos compartilhados, rede e acesso cruzado. Separação de perfis não será chamada de isolamento de segurança.
- Preservação: usar hashes apenas em fixtures ou após autorização específica; inventariar metadados sem coletar tokens/cookies/conteúdo; distinguir alterações naturais do Claude de alterações do DZ23.
- Protocolo: adaptar somente de forma explícita e autorizada; registrar incompatibilidade, adaptação, limitação, semântica preservada e matriz de capacidades; nunca fabricar ferramenta, assinatura ou resultado.
- Requisitos mistos: evidências A, M e X são separadas; um requisito misto só fecha quando todas as partes obrigatórias fecharem.
- Autonomia: decisões rotineiras, reversíveis, sem custo e sem expansão de escopo podem ser tomadas após auditoria e ADR. A autorização do proprietário está registrada em `planning/DECISIONS.md`.
- Performance: medir baseline antes de definir metas para inicialização, RAM, CPU, gateway, primeiro token, streaming, concorrência, soak, processos, leaks, logs e suspensão/reinicialização.
- Evidência: registrar SHA, hashes, dependências, ambiente, versões e invalidar evidência afetada por alteração relevante.
- Modelos reais: V4-N1 exige pelo menos um modelo local e um externo reais, com ID verdadeiro, streaming, ferramentas e interface original; fixture não substitui homologação.
- Matriz e gates: separar incompatibilidade, limitação do app, provedor, qualidade, infraestrutura, credencial, autorização e investigação; separar qualidade do núcleo, gateway, provedor/modelo, paridade, uso próprio e distribuição.

## Limites de execução

O adendo não autoriza ler ou alterar a pasta real `Claude-3p`, políticas do sistema, binários, sessões ou credenciais. Provas M/X permanecem pendentes até execução no ambiente correspondente. Os 104 requisitos V3 e os 123 requisitos V4.2 permanecem no denominador; novos requisitos do adendo recebem IDs próprios.

Estado inicial após incorporação: `NOT_RELEASE_READY`. Nenhuma funcionalidade de inferência externa é declarada concluída por esta documentação.
