# Reconciliação das pendências V3 — 2026-12-12

## Resultado

O catálogo V3 contém 104 requisitos: 87 `VERIFIED` e 17 `NOT_STARTED`. A contagem não é um erro do gerador. Os 17 itens foram conferidos individualmente contra `planning/REQUIREMENTS.json`, os reviews direcionados e os testes existentes.

## Classificação individual

| ID | Estado atual | Classificação | Evidência/razão para não promover |
|---|---|---|---|
| VIA-03 | NOT_STARTED | Externo/manual | Exige duas contas distintas, reinício do app/Windows, sentinelas e roteiro assinado pelo proprietário |
| VIA-04 | NOT_STARTED | Externo/manual | Exige a quantidade real de perfis usada pelo proprietário; N2 requer quatro |
| VIA-06 | NOT_STARTED | Externo/manual | Matriz depende dos recursos efetivamente usados pelo proprietário |
| LOG-05 | NOT_STARTED | Externo/manual | Google, magic link e SSO exigem sessão/IdP autorizado; não simular credenciais |
| NUC-13 | NOT_STARTED | Decisão/implementação N2 | Exige ADR aprovada e paridade entre duas implementações; migração .NET não foi autorizada como substituição do legado |
| BKP-09 | NOT_STARTED | Dependência E3/N2 | Modo portátil com Argon2id e chave de recuperação está condicionado a E3; não há implementação segura comprovada |
| UPC-08 | NOT_STARTED | Externo/manual N2 | Atualização durante conversa/agente/MCP/backup/múltiplas contas exige roteiro E5 real |
| UPD-08 | NOT_STARTED | Externo/N2 | Endpoint, certificado e atualização ponta a ponta reais não estão disponíveis |
| INS-06 | NOT_STARTED | Externo/N2 | Exige VM limpa, conta padrão, upgrade RC5 e migração upstream |
| INS-07 | NOT_STARTED | Externo/N2 | Exige assinatura de EXE/componentes com timestamp e verificação em máquina limpa |
| UI-07 | NOT_STARTED | Externo/manual | Exige DPI real, janela/monitores e capturas anexadas |
| UI-08 | NOT_STARTED | Externo/manual N2 | Exige Narrator, contraste, temas e checklist/capturas |
| SEG-05 | NOT_STARTED | Segurança/aceite | Fixture registra zero achados críticos/altos abertos, mas há achados médios sem aceite individual; o teste rejeita promoção |
| QA-02 | NOT_STARTED | Cobertura real | O verificador local existe e tem testes, mas a auditoria detecta requisitos N1 sem teste comportamental; teste estático não satisfaz o aceite |
| QA-05 | NOT_STARTED | Externo/N2 | Exige VM limpa, Windows 10/ARM64/KFM/proxy/EDR/WDAC/CLM e builds reais |
| QA-06 | NOT_STARTED | Medição real | Exige baseline do painel com dez perfis, 30 amostras frias/quentes e hardware registrado |
| QA-07 | NOT_STARTED | Externo/N2 | Exige soak de 24 horas e UI Automation reais |

## Evidência consultada

EVIDENCE: `@(Get-Content -Raw planning/REQUIREMENTS.json | ConvertFrom-Json) | Group-Object status` -> 87 `VERIFIED`, 17 `NOT_STARTED`, 104 total.

EVIDENCE: `planning/reviews/remaining-via-log-qui-nuc-audit-2026-12-12.md` -> VIA-03/VIA-04/LOG-05/NUC-13 dependem de contas, reinício, decisão ou ambiente externo.

EVIDENCE: `planning/reviews/2026-12-12-targeted-audit-bkp09-upd08-ins06-ins07-seg05-qa05-qa06-qa07.md` -> BKP-09/UPD-08/INS-06/INS-07/SEG-05/QA-05/QA-06/QA-07 permanecem `NOT_STARTED` pelas dependências documentadas.

EVIDENCE: `Invoke-Pester -Path tests/QA-02.Tests.ps1,tests/SEG-05.Tests.ps1 -CI` -> verificadores locais passam, mas seus próprios critérios rejeitam a promoção sem cobertura comportamental/aceite de achados médios.

## Decisão de reconciliação

Nenhum dos 17 itens foi promovido. Os estados permanecem coerentes com o Plano V3: `NOT_STARTED` quando a prova ainda não foi executada, e não `VERIFIED` por documentação, fixture, teste de texto ou intenção. A próxima oportunidade de promoção legítima depende de executar E1/E3/E5, homologação em VM e intervenções do proprietário conforme cada requisito.
