# GOAL MASTER — CLAUDE ACCOUNT MANAGER DZ23 V4.0

Data: 2026-12-12  
Base preservada: GOAL/PLANO V3, V3.1 e os 104 requisitos originais  
Estado inicial verificável: **87/104 — 83,7%; NOT_RELEASE_READY**

## 1. Objetivo consolidado

Entregar um gerenciador externo, seguro e auditável para múltiplas contas oficiais do Claude
Desktop, preservando o Claude Desktop original, suas sessões, Skills, MCPs, Claude Code e
Cowork quando suportados. O motor DZ23 trabalha nos bastidores para administrar, adaptar e
integrar capacidades autorizadas; não substitui o produto oficial por um clone de chat.

O objetivo V4 acrescenta prova de viabilidade de inferência externa e paridade funcional
medida, sem transformar cadastro de provedor ou formulário de modelo em evidência de suporte.

## 2. Precedência e proibições

A preservação da interface original do Claude Desktop é requisito eliminatório e prevalece
sobre qualquer disposição anterior conflitante, inclusive o Modo C de compatibilidade ampliada.

É proibido modificar binários ou assinaturas da Anthropic, injetar UI, contornar autenticação,
interceptar tokens, comprometer contas oficiais, criar chat alternativo sem autorização ou
declarar paridade sem tarefas comparativas reproduzíveis. Qualquer ambiente complementar é
explicitamente externo, opcional e não nativo do Claude Desktop.

## 3. Resultado desejado, sujeito a evidência

- Claude Desktop original com múltiplas contas autenticadas e perfis isolados;
- inferência externa somente por mecanismo oficialmente suportado ou integração autorizada;
- contas oficiais e perfis de inferência utilizáveis simultaneamente sem compartilhar segredos;
- Skills/MCPs compartilháveis por catálogo, com instalação, permissões, backup e rollback;
- navegador, Computer Use, terminal, arquivos e subagentes apenas quando a integração e o
  ambiente forem comprovados;
- atualizações controladas, sem interromper tarefas, dentro do limite que o fornecedor permite;
- gerenciador independente para administração/configuração, com CI, segurança e documentação.

## 4. Ordem executiva

1. Fechar tudo que for executável no escopo original, sem promover evidência estática como
   comportamento e sem inventar ambiente externo.
2. Executar a prova V4 de viabilidade com Claude oficial autenticado, DeepSeek, Qwen, Gemini e
   Ollama apenas quando credenciais/ambientes autorizados existirem; fixtures locais não contam
   como homologação real.
3. Implementar progressivamente gateway, ferramentas, Skills/MCPs, UI administrativa e matriz
   de capacidades, sempre preservando a interface original.
4. Rodar comparação, segurança, revisão independente, CI e homologação; manter gates V3 e V4
   separados.

## 5. Gates de parada

`RELEASE_READY` exige os gates originais G0–G7 e os gates V4 V4-G0–V4-G5. A pontuação não
compensa veto. `NATIVE`, `ADAPTED`, `DZ23_EQUIVALENT`, `PARTIAL`, `UNSUPPORTED`, `NOT_TESTED`
e `BLOCKED_BY_EXTERNAL_DEPENDENCY` são estados distintos. `NOT_TESTED` nunca é suportado.

Nenhum requisito V4 é considerado verificado por este documento. A conclusão só pode ser
`self-verified` com teste reproduzível ou `owner-signed-off` com aceite do proprietário.

O gate detalhado em `planning/GATE-V4-PARITY-OFFICIAL-VS-EXTERNAL.md` é obrigatório e
precede qualquer declaração de paridade: a mesma tarefa deve ser comparada na conta oficial
e no perfil externo, sem reduzir o denominador nem contar ferramenta fora do Claude Desktop
como paridade integral.

## 6. Estado de execução

EVIDENCE: `gh run list --repo DZ23-LTDA/claude-account-manager-dz23` -> runs V3.1 `48965947744` e
`48965943901` permanecem `in_progress` (consulta de 2026-12-12).  
EVIDENCE: `Invoke-Pester tests/RES-01-ResourceLibrary.Tests.ps1` -> 3 passed, 0 failed, 0 skipped
(V3.1; não altera 87/104).  
EVIDENCE: `planning/REQUIREMENTS.json` -> conjunto original preservado; requisitos V4 ficam em
`planning/REQUIREMENTS-V4.json`.
