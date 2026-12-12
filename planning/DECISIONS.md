# Decisões V3

## DEC-2026-12-11-001 — Defaults de execução V3

- Status: approved-by-default
- Contexto: o plano V3 exige D1–D6 no início; o usuário autorizou execução autônoma e não forneceu escolhas diferentes.
- Decisão: D1=N1 `USO_PROPRIO_VALIDADO` primeiro; D2=Windows desta máquina com raiz isolada; D3/D4=roteiros manuais do dono, sem credenciais e sem processos reais do dono; D5=sem compra/publicação/certificado real; D6=PowerShell mantido até ADR medida.
- Impacto: G0/G1/G2/G3 podem avançar com fixtures e raiz de teste; E1–E4, N1 manual e N2 externo permanecem dependentes do dono/ambiente.
- Owner: proprietário do projeto
- Evidência: `GOAL_MASTER_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md:3-9`; `PLANO_MASTER_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md:61-72`; inventário de ambiente executado em 2026-12-11.
- Data: 2026-12-11

## DEC-2026-12-12-001 — Autorização técnica V4.2.1

- Status: owner-authorized-execution
- Contexto: o proprietário autorizou expressamente a execução das decisões D7, D8, D9, D11, D13, D16, D18 e D19, conforme mensagem de 2026-12-12.
- Decisão: fica autorizada a execução autônoma das provas, auditorias, ADRs e implementações reversíveis relacionadas a essas decisões, respeitando o Plano V4.2, o adendo V4.2.1 e os limites de segurança. A autorização não escolhe uma opção entre alternativas de D7/D8/D9/D11/D13/D16/D18 nem transforma limitações em `NOT_APPLICABLE` sem decisão específica por requisito em D19.
- Limites: nenhum custo será gerado sem teto/provedor definido; nenhuma credencial real será lida ou inserida pelo agente; provas externas e uso de contas reais continuam dependentes do proprietário/ambiente; requisitos M/X permanecem não verificados até evidência real.
- Impacto: EVs e fatias locais independentes podem avançar; gates que exigem uma opção concreta ou aceite individual permanecem abertos.
- Owner: proprietário do projeto
- Evidência: mensagem do proprietário recebida em 2026-12-12; `planning/MATRIZ_DECISOES_PROPRIETARIO_V4.2.md:14-86`.
- Data: 2026-12-12
