# Preparação de homologação externa V3.1

Este documento prepara a execução; não substitui o aceite externo nem converte evidência local
em `VERIFIED`.

## Pré-condições do proprietário

1. fornecer uma VM Windows limpa e autorizada, sem expor credenciais no repositório;
2. disponibilizar perfis de teste e contas autorizadas por canal seguro;
3. confirmar endpoint de atualização, assinatura e política de rollback;
4. agendar DPI/Narrator, soak test e aceite final do proprietário.

## Roteiro

| Grupo | Execução preparada | Resultado esperado | Aceite |
|---|---|---|---|
| VIA/LOG | checklist de fluxo e logs em VM limpa | nenhuma conta real fora do escopo; logs sanitizados | proprietário |
| BKP-09 | executar contrato de backup independente com biblioteca auditada | Argon2id/AEAD, tamper, senha errada, crash e rollback comprovados | segurança + proprietário |
| UPC/UPD | apontar endpoint autorizado e verificar assinatura | update e rollback reproduzíveis | proprietário |
| INS/UI | executar com DPI alto, Narrator e teclado | foco, leitura e ações críticas utilizáveis | QA externo |
| SEG-05 | revisar matriz de risco e exceções | residual documentado e aceito | proprietário |
| QA-02/05/06/07 | rodar suíte completa e anexar relatórios | cobertura honesta, sem testes inventados | QA externo |
| RES-01..06 | importar fixtures sem segredo, atribuir, backup/restore | catálogo íntegro e execução automática ausente | proprietário |

## Comandos locais já preparados

```powershell
pwsh -NoProfile -Command "Invoke-Pester -Path tests/RES-01-ResourceLibrary.Tests.ps1 -Output Detailed"
pwsh -NoProfile -Command "[scriptblock]::Create((Get-Content -Raw claude-contas-gui.ps1)) | Out-Null"
```

Os itens externos permanecem `PENDING_EXTERNAL` até haver evidência assinada ou anexada pelo
responsável. Não inserir tokens, senhas, perfis reais ou dados pessoais nos artefatos.
