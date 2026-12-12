# UI-06/UI-10 — verificação local e limites

## Verificado em TestMode

- UI-06 mantém uma única função de catálogo com pares `pt`/`en` para os controles,
  cabeçalhos, diálogos, confirmações, mensagens de operação e estados visíveis.
- UI-10 apresenta `Indisponível`/`Unavailable` por perfil quando o probe não traz
  identidade atual confirmada pela QUI e medições válidas do processo exato.
- Números de CPU/RAM não são derivados de log histórico, média global ou valor
  padrão; a função rejeita identidade ausente, fonte diferente de QUI, estado não
  aberto, métricas ausentes e valores inválidos.

## Limites não promovidos

Esta fatia não afirma validação de Narrator, UI Automation real, DPI, contraste em
máquina física ou capturas de tela. Esses cenários exigem ambiente gráfico/manual
autorizado e continuam `NOT_TESTED`; os testes desta fatia são determinísticos e
executados sem contas ou processos Claude reais.

EVIDENCE: `pwsh -NoProfile -Command "Invoke-Pester -Path './tests/UI-06.Tests.ps1','./tests/UI-10.Tests.ps1' -CI"` → 4/4 passou (`tests/UI-06.Tests.ps1:1`, `tests/UI-10.Tests.ps1:1`)

EVIDENCE: `Parser.ParseFile claude-contas-gui.ps1` → 0 erros (`claude-contas-gui.ps1:1`)

EVIDENCE: `Invoke-ScriptAnalyzer -Path claude-contas-gui.ps1 -Severity Error` → 0 erros (`claude-contas-gui.ps1:1`)
