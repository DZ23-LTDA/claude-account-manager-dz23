# ADR-0006 — Auditoria preliminar de reuso DZ23 V4.2.1

Data: 2026-12-12  
Decisor: proprietário (D18 autorizado; incorporação ainda não aprovada)  
Estado: `AUDITED_NOT_INCORPORATED`

## Contexto

D18 autoriza decisões técnicas rotineiras de reuso open source somente depois de auditoria de licença, segurança, manutenção e compatibilidade. Os candidatos indicados no Goal de Retomada são `dz23-arsenal` e `dz23-subagents-universal-mcp`.

## Evidência pública coletada

| Repositório | Licença/estado | Atualização observada | Resultado preliminar |
|---|---|---|---|
| `LMPrado-DZ23/dz23-arsenal` | MIT; não arquivado; não fork | `main` em `bd900947e374b0cbff6380fe1b11e95f29d19078`; push observado em 2026-12-06 | Candidato compatível para auditoria de skills/MCP, sem incorporação ainda |
| `LMPrado-DZ23/dz23-subagents-universal-mcp` | MIT; não arquivado; não fork | `main` em `57233db61b4317b9678e217c326d8f7db9fbdb5f`; release metadata `4.4.1` | Candidato compatível para subagentes, sem incorporação ainda |

EVIDENCE: `gh repo view LMPrado-DZ23/dz23-arsenal --json ...; gh repo view LMPrado-DZ23/dz23-subagents-universal-mcp --json ...` -> ambos públicos, MIT, não arquivados e não forks.

EVIDENCE: `gh api repos/<repo>/commits?per_page=1` -> commits recentes identificados para auditoria reprodutível.

## Decisão

Nenhum código, dependência ou processo desses repositórios foi incorporado ao Claude Account Manager nesta etapa. A licença pública e a atividade recente são evidência inicial, mas não provam compatibilidade, ausência de vulnerabilidades, comportamento seguro, cobertura de testes ou adequação à interface original.

## Próxima verificação

Antes de qualquer incorporação: obter checkout em área descartável, ler `LICENSE`, `SECURITY`, manifesto e lockfiles, rodar testes/linters sem credenciais, revisar permissões de ferramentas e fixar commit. Qualquer dependência incorporada deve ter novo ADR ou atualização deste ADR com hash, escopo e rollback.
