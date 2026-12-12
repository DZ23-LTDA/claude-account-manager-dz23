# PLANO MASTER — CLAUDE ACCOUNT MANAGER DZ23 V4.0

## 0. Fonte de verdade e preservação

Este plano consolida os masters V2/V3 e os adendos V3.1/V4 sem apagar seus arquivos. Os 104
requisitos originais continuam no `planning/REQUIREMENTS.json`, com checkpoint próprio. Os
requisitos V4 usam IDs `V4-*` em `planning/REQUIREMENTS-V4.json`; nenhum denominador é somado
silenciosamente. Código, testes, ambiente e CI determinam o estado real.

## 1. Restrição eliminatória: Claude Desktop original

O Claude Desktop oficial é a interface de uso. O Account Manager só administra perfis,
configuração, integração e diagnósticos. Não haverá clone de chat, substituição visual,
patch/injeção de binário, interceptação de autenticação ou dependência das contas oficiais em
um motor externo. O Modo C anterior fica subordinado a esta regra: só pode ser um ambiente
complementar explicitamente rotulado, fora da interface oficial, e somente com autorização
expressa do proprietário.

## 2. Arquitetura V4 proposta e limites

```text
Claude Desktop oficial ── mecanismos suportados ──┐
                                                   ├─ DZ23 Integration Boundary
Perfis externos ── gateway autorizado ─────────────┘
       │
       ├─ capability discovery / protocol adapters / streaming
       ├─ tool policy, approval, sandbox, audit and cancellation
       └─ Skills/MCP library (no shared credentials)
```

O gateway não promete equivalência semântica entre modelos. Cada chamada registra provedor,
modelo, versão, ambiente, ferramenta, resultado e classificação. Segredos ficam no cofre ou
escopo do perfil, nunca no catálogo compartilhado, logs, fixtures, GitHub ou vault.

## 3. Fases e fatias

### V4-G0 — Fechamento do escopo original e baseline

Reexecutar pendências executáveis do V3 (BKP-09 somente com biblioteca auditada; QA-02 sem
inflação; SEG-05, documentação, CI e revisão). Aceite: cada mudança tem teste e evidência;
externos continuam `BLOCKED_BY_EXTERNAL_DEPENDENCY`. Checagens: Pester, parser, analyzer,
checkpoint, CI exato e revisão do diff.

### V4-G1 — Prova de viabilidade, sem dezenas de provedores

Criar fixtures e roteiro para Claude oficial, DeepSeek, Qwen, Gemini e Ollama. Validar, em
ambiente autorizado, chat, streaming, tool calling, arquivos, terminal, MCP, Skill, navegador
e tarefa multi-etapas. Medir chamadas, sucesso, erro, tempo, custo, intervenção e segurança.
Aceite: matriz preenchida com evidência por combinação; sem credencial real no repositório.
Antes de promover qualquer resultado, aplicar `planning/GATE-V4-PARITY-OFFICIAL-VS-EXTERNAL.md`:
inventário completo da experiência oficial, recuperação investigada por funcionalidade e
comparação direta dos mesmos cenários.

### V4-G2 — Boundary e adaptação de protocolos

Implementar somente protocolos necessários demonstrados por G1: mensagens, streaming, tools,
structured output, timeout, cancelamento, retry limitado, rate limit, circuit breaker, custo e
quota. Aceite: testes de contrato e negativos preservam semântica de tool calls e recusam
capacidade não suportada.

### V4-G3 — Motor de ferramentas seguro

Permissões por perfil/ferramenta, diretórios autorizados, rede restrita quando possível,
aprovação humana, validação de argumentos, anti-prompt-injection, path traversal/SSRF,
isolamento, limites, cancelamento e auditoria sanitizada. Aceite: cada operação perigosa tem
política fail-closed e teste de tentativa indevida.

### V4-G4 — Skills, MCPs, navegador, arquivos e subagentes

Ampliar a biblioteca V3.1 por ambiente e compatibilidade; não compartilhar sessões ou chaves.
Integrar Playwright/DevTools/Desktop Commander/filesystem/GitHub somente quando licenças,
dependências e limites forem auditados. Aceite: instalação seletiva, conflito, rollback,
diagnóstico e matriz real; nenhuma execução automática.

### V4-G5 — Paridade, revisão e distribuição

Executar tarefas comparativas com Claude oficial e modelos homologados, incluindo recuperação
após interrupção, navegador, projeto local, MCP, Skill e subagente. Medir conclusão, correção,
tempo, custo, segurança e intervenções. Completar README PT/EN, FAQ, `llms.txt`, `AGENTS.md`,
SBOM, threat model, changelog, matriz pública e revisão independente. Aceite: CI verde no SHA
exato, limitações públicas e nenhuma alegação de paridade integral sem suporte.

## 4. Catálogo inicial de provedores

Anthropic API, DeepSeek, Qwen, Gemini, OpenAI, OpenRouter, Ollama local/cloud, Groq, Mistral,
Kimi, xAI, Azure AI, Amazon Bedrock, Google Vertex AI e gateways compatíveis são candidatos,
não suporte declarado. Cada um começa em `NOT_TESTED` e só avança com contrato, licença,
segurança, dependências, teste e evidência específicos.

## 5. Matriz de capacidade

Campos mínimos: provider, model, version, environment, OS, auth_mode, tool, classification,
evidence, limitation, tested_at, commit. Classificações válidas: `NATIVE`, `ADAPTED`,
`DZ23_EQUIVALENT`, `PARTIAL`, `UNSUPPORTED`, `NOT_TESTED`, `BLOCKED_BY_EXTERNAL_DEPENDENCY`.
Ausência de evidência é `NOT_TESTED`, nunca `NATIVE`.

## 6. Testes e segurança

Manter os testes originais e V3.1. Adicionar testes de contrato por adapter, fixtures sem
segredo, injection/path traversal/SSRF, streaming/cancelamento/retry, tool approval,
isolamento entre perfis, limites e recuperação. Testes externos exigem ambiente autorizado;
simulação não é E2E. Nenhum conteúdo de página, documento, MCP ou modelo vira comando sem
política e aprovação.

## 7. GitHub e documentação

Commits pequenos e limpos; não remover testes para obter verde; branches públicas não recebem
artefatos privados, tokens ou lixo. CI deve validar parser, Pester, analyzer, segurança,
proveniência e pacote. README internacional e matriz pública só prometem capacidades com
evidência. Revisão independente permanece obrigatória.

## 8. Estado, evidência e fechamento

Estados: `NOT_STARTED`, `IN_PROGRESS`, `IMPLEMENTED_UNVERIFIED`, `VERIFIED`, `FAILED`,
`BLOCKED_BY_EXTERNAL_DEPENDENCY`, `NOT_APPLICABLE`. Toda conclusão usa:

`EVIDENCE: <comando/checagem> -> <resultado curto> (<arquivo:linha>)`

O checkpoint V3 continua separado do checkpoint V4. O projeto não pode ser chamado 10/10,
finalizado ou pronto para release enquanto houver requisito original ou V4 obrigatório sem
evidência e aceite correspondente.
