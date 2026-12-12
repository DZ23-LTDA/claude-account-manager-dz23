# VIA-06 / UPC supervision limits

This matrix is the deterministic, fixture-only boundary for the current release.
It does not claim that a real Claude account, process, callback, or external
updater was exercised.
This fixture evidence was collected sem conta real, sem processo Claude real e sem credencial.

| Resource | Fixture conclusion | Real-world status |
|---|---|---|
| callback | NÃO TESTADO | Requires an owner-signed login roteiro and a real callback flow |
| MCP | NÃO TESTADO | Provider and transport ownership are external to DZ23 |
| Cowork | NÃO TESTADO | No supported fixture contract exists |
| Claude Code | COMPARTILHADO / FORA DO ESCOPO | The manager does not modify Claude Code state |
| extensões | NÃO TESTADO | Extension storage/upgrade behavior is vendor-controlled |
| notificações | NÃO TESTADO | Windows/Claude notification ownership is external |

The implementation only records an observed version and presents a bounded
state (`DISPONIVEL`, `ADIADO`, `DESCONHECIDO`, or `CONTROLE_EXTERNO`). It never
downloads or installs an update, kills a process, reads credentials, or resumes
a task. VIA-03, VIA-04, and UPC-08 remain manual/observational and require the
owner's roteiro; they are not promoted by fixture evidence.

UI-06 has a PT-BR/EN catalog for the named controls and passes the static
catalog check. Dialog copy added outside that catalog must be added to both
locales before claiming full language coverage.
