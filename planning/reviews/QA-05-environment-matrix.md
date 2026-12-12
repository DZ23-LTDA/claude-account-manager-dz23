# QA-05 — matriz de ambientes e limitações

Data da inspeção: 2026-12-12  
Revisor: Codex (self-verified; não é homologação independente)

## Estado da fatia

Esta matriz registra o que foi e não foi executado. `NOT_TESTED` não é aprovação.
Os ensaios desta fatia usam somente fixtures/TestMode e não alteram contas, políticas,
EDR, WDAC, CLM, proxy ou o sistema operacional do proprietário.

| Cenário | Build/critério | Estado | Limitação e próxima evidência |
|---|---|---|---|
| VM limpa | Windows 10/11 com build exata registrada | NOT_TESTED | Requer VM descartável e captura do build |
| Conta padrão | usuário sem elevação | NOT_TESTED | Requer sessão de homologação dedicada |
| Windows 10 suportado | versão efetivamente suportada | NOT_TESTED | Não inferir compatibilidade a partir do Windows 11 |
| ARM64 | Windows ARM64 | NOT_TESTED | Requer hardware/VM ARM64 |
| Unicode | nomes de perfil e caminhos Unicode | FIXTURE_ONLY | Cobertura local limitada; não substitui matriz de SO |
| Caminho longo | caminho próximo ao limite suportado | FIXTURE_ONLY | Sem declaração de suporte universal |
| KFM | Known Folder Move | NOT_TESTED | Requer tenant/ambiente Windows controlado |
| Proxy | proxy autenticado e falha de rede | NOT_TESTED | Sem rede/credenciais reais nesta fatia |
| EDR | política real do endpoint | NOT_TESTED | Não desabilitar nem simular como aceite |
| WDAC | política aplicada | NOT_TESTED | Requer laboratório autorizado |
| CLM | Constrained Language Mode | NOT_TESTED | Requer sessão de laboratório |

## Conclusão

`QA-05` permanece bloqueado para N2. A matriz está documentada, mas não há base para
promover o requisito enquanto os cenários `NOT_TESTED` não forem executados pelo dono
em ambientes autorizados.

EVIDENCE: `$PSVersionTable.OS` -> `Microsoft Windows 10.0.26300`; não é Windows 10 de homologação nem ARM64 (ambiente atual).
