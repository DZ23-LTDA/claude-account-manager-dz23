---
name: claude-contas
description: Diagnose and repair the local Claude Contas DZ23 2.3.0 installation on Windows. Use when a Claude Desktop profile stops opening, opens the wrong profile, loses its sign-in, or after Claude Desktop updates.
---

# Claude Contas DZ23 — diagnose and repair

This is a local Windows utility. Do not fetch or execute scripts from the original upstream repository. Remote self-update is intentionally disabled in this distribution.

## Installed paths

- Core: `%LOCALAPPDATA%\ClaudeContas\claude-contas.ps1`
- WPF dashboard: `%LOCALAPPDATA%\ClaudeContas\claude-contas-gui.ps1`
- Config: `%LOCALAPPDATA%\ClaudeContas\contas.json`
- Config backup: `%LOCALAPPDATA%\ClaudeContas\contas.json.bak`
- Profiles: paths recorded in `contas.json`; newly created profiles are under `%USERPROFILE%\ClaudeContas`

## Safe workflow

1. Run `-Diagnostico` and read the local log.
2. Run `-Testar` to check whether the installed Claude Desktop still honours `--user-data-dir`. This creates a temporary profile and removes it after the test.
3. If shortcuts are missing, run `-Reparar`.
4. If a profile is signed out, ask the user before running `-Entrar <name>` because the sign-in helper may close all Claude Desktop windows. Never kill Claude Code CLI processes.
5. If configuration is invalid, preserve all copies and inspect `contas.json.corrompido-*.bak` and `contas.json.bak`. Do not replace it with an empty config.
6. For an app-version regression, use `tools/investigar.ps1` from the local extracted package. It inspects the installed MSIX app archive and does not modify the installed app.
7. Do not claim a fix until `-Testar` and `-Diagnostico` pass and the user's actual profile launch has been verified.

## Destructive actions

Never delete a profile directory, clear browser cookies, or reset authentication without explicit user approval and a verified backup. The normal remove action deregisters a profile and its shortcuts; external custom profile folders are retained by the hardened core.

## Release boundary

The WPF panel and 2.3.0 changes require validation on the user's actual Windows build. Follow `docs/WINDOWS-VALIDATION.md`. If Windows/PowerShell/WPF or Claude Desktop is unavailable, report `BLOCKED_BY_EXTERNAL_DEPENDENCY`. Do not report the package as production-ready based only on static inspection.
