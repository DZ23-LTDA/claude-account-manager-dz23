# SUP-05 — revisão do manual e dos procedimentos

- Data: 2026-12-11
- Revisor: Codex (self-verified por teste estático e revisão contra o código atual)
- Escopo: manual do usuário, solução de problemas, backup/restauração, rollback e limitações conhecidas
- Critério: a documentação deve descrever o fluxo publicado atual e separar comportamento testado de validação manual ainda pendente.

## Resultado

**DOCUMENTO_REVISADO_COM_LIMITACOES**

O README em português e em inglês contém instalação, operação, manutenção, solução de problemas, limitações e desinstalação. O manual de backup descreve o artefato `.dzbackup` protegido por DPAPI do usuário Windows, a exigência de perfil fechado, o staging, a validação por manifesto/hash, a pasta de rollback e o journal de recuperação. A política de suporte orienta o relato sanitizado e não promete suporte fora do escopo validado.

## Matriz de aceite

| Item | Evidência documental | Evidência de comportamento | Resultado |
| --- | --- | --- | --- |
| Manual do usuário | `README.pt-BR.md` e `README.md` | `tests/SUP-05.Tests.ps1` verifica seções e links | ✅ |
| Solução de problemas | seção de troubleshooting nos dois READMEs | `tests/SUP-05.Tests.ps1` verifica sintomas e ação segura | ✅ |
| Backup e restauração | `docs/BACKUP-RESTORE.md` | `tests/Release.Tests.ps1`, `tests/NUC-11-B.Tests.ps1`, `tests/NUC-06-FaultInjection.Tests.ps1` e `tests/NUC-06-Journal.Tests.ps1` cobrem partes do fluxo | ✅ com limites |
| Rollback | `docs/BACKUP-RESTORE.md`, `restore-journals` e cópia `.pre-restore-*` | testes de journal/fault injection cobrem recuperação simulada | ✅ com limites |
| Limitações conhecidas | README, `docs/BACKUP-RESTORE.md`, `docs/SUPPORT-POLICY.md` | teste verifica que a limitação de exclusão mútua externa permanece explícita | ✅ |

## Limitações que permanecem explícitas

- A exclusão mútua contra o Claude ou outro aplicativo externo não é garantida; o usuário deve fechar os aplicativos antes de operar.
- Login, isolamento de contas reais, compatibilidade de recursos externos e matriz Windows ainda exigem validação manual do proprietário.
- O backup protegido é vinculado ao usuário Windows que o criou; isso não substitui uma estratégia de exportação portátil.
- A documentação não é prova de que o Claude Desktop real foi aberto com sucesso em cada versão; os testes automatizados são estáticos, de fixture ou de fault injection quando indicado.

## Checagem

`tests/SUP-05.Tests.ps1` deve passar em Windows PowerShell 5.1 e PowerShell 7. A aprovação deste requisito é `self-verified`; não é assinatura manual do proprietário.
