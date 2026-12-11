# 2.4.2 RC4

## 2.5.0 — DZ23 V3 current distribution

- Reconciled current documentation with the 2.5.0 core and marked 2.4.x notes as historical.
- Added protected `.dzbackup` documentation, troubleshooting, rollback and DPAPI user-boundary guidance.
- Added formal CI dependency pinning and backup plaintext/DPAPI verification gates.
- Release readiness remains blocked until the remaining V3 requirements and manual gates are verified.

## Historical 2.4.2 RC4

See RC4-NOTES.md.

# Changelog

## 2.4.1 - DZ23 code-hardening candidate

- Corrected Windows path normalization and component-boundary comparisons, including drive-root handling.
- Rejects profile paths that resolve through reparse-point ancestors, not only a reparse-point profile root.
- Validates profile and principal names read from configuration before using them in shortcut paths.
- Serializes configuration writes with an exclusive inter-process lock and rejects stale read-modify-write snapshots.
- Protects configuration storage and installer destination from reparse-point redirection.
- Rejects a profile path that is an ancestor of the managed profiles directory.
- Rolls back a newly created empty profile folder if config persistence fails; renames persist config before rebuilding shortcuts.
- Serializes backup and restore operations per canonical profile path.
- Upgraded newly created profile archives to manifest v3 with per-file SHA-256, length records and stable GUID account identity.
- Migrates stable GUID IDs into existing profile configuration and preserves them through account renames.
- Verifies restored file lengths and SHA-256 values before replacing the live profile.
- Retains compatibility with structurally validated v1/v2 profile archives.
- Adds ZIP entry, expanded-size, compressed-size, path-length and Windows reserved-name limits.
- Makes restore rollback paths unique and improves explicit recovery reporting.
- Requires exactly one archive manifest and rejects reserved manifest-name collisions.
- Fails closed when Windows cannot provide a Claude Desktop process command line.
- Makes the installer validate source files before touching the installed version and roll back mismatched core/GUI deployments.
- Dashboard labels distinguish log-derived login evidence from real-time authentication and unknown process detection.
- Adds a GUI/CLI open-all action with a global lock, duplicate-open avoidance and bounded process confirmation.
- CI now runs Pester and parser checks on Windows PowerShell 5.1 and PowerShell 7, plus PSScriptAnalyzer errors.

2.3.0-DZ23 - 2026-12-10

- Added a WPF desktop dashboard for profile selection and common operations.
- Configuration writes now stage, parse-validate, and preserve the previous known-good file.
- Invalid JSON fails closed and is preserved to a timestamped recovery copy rather than silently replaced with defaults.
- Profile numbering no longer wraps into an already-used number; the supported limit is explicitly eight extra profiles.
- Profile creation rejects duplicate names and chooses collision-resistant directories.
- Recursive profile deletion is restricted to managed/legacy directories and rejects reparse-point roots; external custom profile data is retained.
- The self-updater keeps a previous script copy and rolls back if post-update repair fails.
- Added Pester static release checks, Windows CI, security notes, and a real-Windows validation checklist.
- Not yet validated on a Windows runtime in this build environment. No claim of release-stable status.

## 2.2.2 - 2026-11-24

- Better clean-up of version 1 leftovers: besides shortcuts to the `.bat`, it now also finds a
  `.bat` saved straight on the Desktop and dead "Claude..." shortcuts whose `.bat` is gone, and
  offers to delete them.
- Tested the upgrade of a version 1 user on a clean profile: old `.bat` and broken shortcut
  removed, the `Claude-Work` folder turned into the "Work" account, new shortcuts created.

## 2.2.1 - 2026-11-24

- Fresh-install fix: when Windows returns an empty Desktop or Start menu path (redirected or
  broken profile folders), the tool falls back to the standard locations instead of failing.
- The installer no longer says "Done" when the setup failed: it tells the user to run the
  command again and where the log is.
- Tested a first-time install on a clean profile through the one-line command: two accounts
  created with shortcuts, icons and the closing summary.

## 2.2.0 - 2026-11-24

- Fix: the English text never showed. The `$pt` parameter of the translation helper hid the
  global `$PT` flag (PowerShell names are case-insensitive), so Portuguese always won.
- `-Renomear <account> -Para <new name>` and `-Idioma pt|en` (or `CLAUDE_CONTAS_IDIOMA`).
- `PROMPT.md` now works with any AI: Prompt A for AIs that run commands (Claude Code, Codex,
  Cursor, Gemini CLI, Copilot agent) and Prompt B for chat-only AIs, which build one command
  for the user to paste.
- README rewritten: what Claude Contas is, everything it does, four ways to install, menu and
  command reference, and what was tested.
- Installer closing message mentions the main account's shortcut.
- Tested: Google sign-in link fired by Windows is caught and handed to the right account;
  self-update from an old version; tray notification; one-line installer end to end; install
  from a downloaded ZIP; menu in both languages; the /claude-contas skill in a Claude Code session.

## 2.1.2 - 2026-11-24

- Claude's own console output (Node `MaxListenersExceededWarning`, Electron deprecation
  notices) no longer floods the menu window: it goes to `%LOCALAPPDATA%\ClaudeContas\saida`,
  cleaned up automatically. Those messages come from Claude Desktop itself and are harmless.
- Verified: after the 45 s wait, a sign-in survives a forced close (Task Manager) and the
  account reopens signed in.

## 2.1.1 - 2026-11-24

- Sign-in helper waits 45 s after the sign-in so Claude writes the session cookie to disk.
  Chromium persists cookies about every 30 s; force-closing Claude (Task Manager) right after
  signing in lost the session and the account asked to sign in again on the next launch.
- Diagnostics recognises that case (`signed_in_at_last_exit: true` with no sign-in cookie at
  start) and explains it.

## 2.1.0 - 2026-11-24

- Scheduled automatic update (`-Agendar "12:00,18:30"`, menu → H): runs hidden at Windows
  sign-in and at the chosen times, catches up after the PC was off, updates the tool,
  rebuilds missing shortcuts and runs the self-test whenever Claude changes version.
  Tray notification only when something matters. No admin needed.
- Shortcut for the main account too (**Claude - Principal**), renameable.
- Two icon styles: Claude logo with colored badge (built locally) or the project's own
  numbered icons (`icons/conta-1..9.ico`, generated by `tools/gerar-icones.ps1`).
- Accounts are numbered 2..9 with a fixed color each; menu shows them by number.
- Install without questions for automation (`-Instalar -Sim -Contas ... -Icones ... -Agendar ...
  -ComSkill -SemEntrar`) and `PROMPT.md`, a prompt that makes Claude Code do the whole install.
- Guided installer asks: main account name, number and names of extra accounts, icon style,
  scheduler and times, Claude Code skill, sign-in.
- Rename accounts (menu → M), install the skill from the menu (K).
- Self-test closes the test instance as soon as the app logs the chosen folder, before its
  window shows up.
- Tested with the main account plus three extra accounts open at the same time.

## 2.0.0 - 2026-11-24

Rewrite after the method stopped working with the Claude Desktop update of 2026-10-20.

What was going on:

- The `.bat` pointed at `C:\Program Files\WindowsApps\Claude_<version>_x64__...\app\claude.exe`.
  Every app update removes that folder, so the shortcut died with each update.
- Signing in the second account with Google or an email link could not work while the
  main Claude was open: the `claude://` link that brings the session back is always
  delivered to the main instance. Google sign-in codes are then dropped; a magic link
  could even sign the main window into the second account.

What changed:

- One-line installer (`irm .../install.ps1 | iex`), no paths to copy, no files to edit.
- Starts Claude through the `claude-desktop.exe` alias the MSIX package registers, which
  does not change between versions. Falls back to the package folder or the legacy install.
- `-Entrar`: guided sign-in that routes the `claude://` link to the right account.
- `-Testar`: live self-test with a throwaway profile; `-Diagnostico`: health report
  (signed in or not, same account twice, old v1 shortcuts).
- Any number of accounts, each with a Desktop and Start menu shortcut and its own icon badge.
- Daily auto-update from GitHub (can be turned off in `contas.json`).
- Claude Code skill (`/claude-contas`) and `tools/investigar.ps1` to analyse a new app
  version when something breaks.
- Reuses the v1 `Claude-Work` folder.

## 1.0.0 - 2026-10

First version: `.bat` with the full program path and `--user-data-dir`.
