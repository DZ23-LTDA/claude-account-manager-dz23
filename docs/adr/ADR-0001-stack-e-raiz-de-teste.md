# ADR-0001 — Stack incremental e raiz de teste

- Status: aprovado para N1; migração de stack permanece proposta para N2
- Contexto: V3 exige raiz única configurável e permite PowerShell até N1; o código atual é PowerShell/WPF e não há SDK .NET instalado.
- Opções: (A) reescrever agora em C#/WPF; (B) manter PowerShell no N1, introduzir raiz configurável e testes de caracterização, medir antes de decidir migração.
- Decisão: B. Não haverá reescrita estética; NUC-01 e QA-01 são a próxima prova. A migração só será considerada após ADR medida e paridade.
- Impacto: reduz risco de regressão imediata; não satisfaz NUC-13, que é N2.
- Owner: proprietário do projeto
- Evidência: `PLANO_MASTER_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md:141-157`; ambiente sem `dotnet`/SDK em G0.
- Data: 2026-12-11
