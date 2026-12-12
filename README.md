<div align="center">

# 👥 Claude Contas: several Claude Desktop accounts on Windows

**One independent profile per account, each with its own shortcut and icon. Instances can run side by side when the installed Claude Desktop version continues to support the required command-line option.**

![Platform: Windows](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-0078D6?logo=windows&logoColor=white)
![Version](https://img.shields.io/badge/version-2.5.0-blue)
![Validation](https://img.shields.io/badge/validation-fixtures%20verified%20%7C%20external%20pending-orange)
![Unofficial](https://img.shields.io/badge/Anthropic-unofficial-lightgrey)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

**English** · [Português (Brasil)](README.pt-BR.md)

</div>

> [!WARNING]
> This is a **community workaround**, not an official feature, and it is **not affiliated with Anthropic**. "Claude" is a trademark of Anthropic and is mentioned only to say which app this works with.

> [!IMPORTANT]
> **Verification boundary (12 December 2026):** isolated profile management, installation/rollback, Skills/MCP resource handling, and the local inference gateway contract are verified by automated fixtures. Real authenticated accounts, real provider inference, and parity with the official Claude Desktop interface remain **BLOCKED_EXTERNAL** until they are reproduced in a disposable Windows environment with authorized test accounts. This repository does not claim full Claude Desktop parity or release readiness.

## Two distinct operating modes

Claude Account Manager DZ23 keeps two concepts separate:

| Mode | Current state | What the evidence proves |
| --- | --- | --- |
| Official Claude accounts | `PARTIAL` / `BLOCKED_EXTERNAL` | Isolated profile creation, simultaneous fixture launches, registration/rename/removal, preservation and rollback pass. Real sign-in of two authorized accounts has not been run in this environment. |
| Third-party inference | `EXPERIMENTAL` / fixture-verified | Loopback gateway contract, streaming fragments, profile-key authentication, allowlists and SSRF fail-closed behavior pass. A real provider, OAuth flow or external-model parity is not claimed. |

The manager is independent administration around the official app. It does not modify Claude Desktop binaries, replace its interface, share credentials, bypass provider limits, or declare unsupported providers. See the [V4 validation runbook](docs/V4-MANUAL-VALIDATION-RUNBOOK.md), [gateway fixture boundary](docs/V4-GATEWAY-FIXTURE.md), [compatibility audit](docs/V4-POWERSHELL-COMPATIBILITY-AUDIT-2026-12-12.md), and [security policy](SECURITY.md).

### Verification snapshot

- **10/10** targeted V4 tests pass in PowerShell 7 and Windows PowerShell 5.1.
- **8/8** installer, rollback and legal-artifact tests pass in both test environments.
- **45/45** isolated account/profile, Skills/MCP, gateway, inference-policy and VIA fixture tests pass in PowerShell 7.
- The exact CI status and SHA are authoritative on the [GitHub Actions page](https://github.com/DZ23-LTDA/claude-account-manager-dz23/actions); do not infer external homologation from fixture results.

### What is not verified

The following require a disposable Windows VM, an authorized test account or provider, and owner-signed evidence: two real authenticated accounts used concurrently, real external inference in the original Claude interface, Cowork/Computer Use/browser parity, provider-specific OAuth/API behavior, update/soak behavior, and the complete EV1–EV12 external run. Until then, the project remains `NOT_RELEASE_READY`.

## 📌 What Claude Contas is

**Version of this distribution:** 2.5.0. The 2.4.1/2.4.2 notes below are historical and do not replace the current distribution behavior or checklist.

The Claude desktop app keeps one account signed in at a time. **Claude Contas** is a small tool (a PowerShell script, no programs to install) that makes Windows treat each account as a separate app:

```text
Desktop
 ├─ Claude - Principal   → your usual account
 ├─ Claude - Work        → another account, another window
 └─ Claude - Client X    → one more, and so on
```

Each shortcut opens Claude with its own folder, which holds that account's sign-in, local chats and settings. All windows can stay open side by side.

### What you can do

| Feature | How |
| --- | --- |
| **Create as many "Claude apps" as you want** (up to 9 accounts), each with a Desktop and Start menu shortcut | In the installer, or later from the menu → **N** |
| **A different icon per account**: Claude logo with a colored badge and initial, or colored numbered icons | Installer or menu → **I** |
| **Open them all at once**; clicking an account that is already open brings its window forward | Shortcuts |
| **Sign in to each account without mixing them up**, Google sign-in included | Menu → **E** |
| **Rename and remove accounts** without losing the sign-in | Menu → **M** / **R** |
| **Scheduled maintenance**: diagnostics, self-test when Claude version changes, and shortcut repair | Installer or menu → **H** |
| **Self-test**: confirms in seconds that the method works on the installed Claude version | Menu → **T** |
| **WPF visual dashboard** for common operations | Start Menu → **Claude Contas - Painel** |
| **Diagnostics**: version, shortcuts, scheduler, observed state, duplicate accounts | Menu → **D** |
| **Automatic repair** of deleted shortcuts | Menu → **C** (the scheduler does it too) |
| **Claude Code skill** that investigates and fixes things if Claude changes | Installer or menu → **K** |
| Portuguese and English | Follows Windows, or `-Idioma pt/en` |

## ⚡ Install

First: have Claude Desktop installed ([claude.com/download](https://claude.com/download)) and signed in to your main account. Pick **one** way.

### 1. Install from the complete ZIP (recommended)

Download this DZ23 ZIP, extract **all files** to a folder, then right-click `install.ps1` → **Run with PowerShell**. Do not run the installer by itself or use the original upstream one-line install command.

The installer asks, in order:

1. Main account name.
2. How many extra accounts and their names.
3. Icon style.
4. Whether to schedule maintenance, and at which times.
5. Whether to install the Claude Code skill (only asked if you use Claude Code).
6. Whether to sign in to each account now.

### 2. AI-assisted installation

A local coding agent can review the ZIP and guide installation. It must use only files from this DZ23 package and must not replace the core with upstream repository files. It:

1. Reads this repository and the script before running anything.
2. Asks the questions in the chat.
3. Installs and tests.
4. Walks you through each sign-in.



### 3. Ask a chat AI (ChatGPT, Gemini, Claude.ai)

Ask the AI to read the README, review the local scripts, and explain the steps. Installation must still be performed by the `install.ps1` included in this ZIP.



## 🔐 Signing in to the extra accounts

In the menu, press **E**. The helper:

1. Closes the Claude windows while you sign in.
2. Opens only the chosen account.
3. Hands it the sign-in link the browser sends back (with Google sign-in, Windows would send that link to the main account).
4. Waits 45 seconds for Claude to save the sign-in.
5. Reopens the main account.

> [!IMPORTANT]
> Claude writes the sign-in to disk about every 30 seconds. If you force-close it (Task Manager) right after signing in, the sign-in is lost and the account asks you to sign in again. To close an account, use the Claude icon near the clock → **Quit**.

## 🎨 Icons

- **logo** (default): the Claude logo installed on your computer, with a colored badge and the account initial. It is built on your machine from the app itself; this repository does not distribute the logo.
- **numerado** (numbered): the project's own icons, one number and color per account (1 = main). They live in [`icons/`](icons) and are built by [`tools/gerar-icones.ps1`](tools/gerar-icones.ps1).

![Numbered icons](icons/preview.png)

## 🔄 When Claude updates

- **Shortcuts use the app alias** (`claude-desktop.exe`) when available, reducing dependence on versioned package paths. Anthropic may still change this behaviour.
- **Scheduled maintenance** (optional) runs hidden at Windows sign-in and chosen times. It rebuilds missing shortcuts and runs the self-test when a different Claude version is detected.
- **Package updates:** remote updating is disabled. Install future versions only from a reviewed DZ23 ZIP. The `-Atualizar` command reports this block.

Maintenance does not guarantee future compatibility. If Claude changes its handling of `--user-data-dir`, run the self-test and follow the diagnostic procedure.

## 🧰 Menu

Start menu → **Claude Contas → Claude Contas (menu)**:

```text
Claude Contas v2.2.0
  1. Principal  (main, open)
  2. Work       (signed in, open)

  [A] Open an account         [E] Sign in to an account
  [N] New account             [R] Remove account    [M] Rename
  [H] Scheduled update        [I] Icon style
  [D] Diagnostics             [T] Test that the method works
  [C] Fix shortcuts           [U] Update now        [K] Claude Code skill
```

<details>
<summary><b>Command line (for scripts and AIs)</b></summary>

All run as `powershell -NoProfile -ExecutionPolicy Bypass -File "%LOCALAPPDATA%\ClaudeContas\claude-contas.ps1" <options>`:

| Option | What it does |
| --- | --- |
| *(none)* | Opens the menu |
| `-Instalar` | Guided install, with questions |
| `-Instalar -Sim -NomePrincipal X -Contas "A,B" -Icones logo\|numerado -Agendar "12:00" -ComSkill -SemEntrar` | Install with no questions (`-SemAgendador`, `-SemSkill` turn those off) |
| `-Abrir <name>` | Opens an account (what the shortcuts do) |
| `-Entrar <name> [-Sim]` | Sign-in helper |
| `-Adicionar <name> [-Pasta <folder>]` | Adds an account (optionally in an existing folder) |
| `-Renomear <name> -Para <new>` | Renames, keeping the sign-in |
| `-Remover <name>` | Removes it from the menu and shortcuts (asks before deleting its folder) |
| `-Agendar "08:00,12:00"` / `-Desagendar` | Turns on/changes or turns off the scheduled update |
| `-Diagnostico` / `-Testar` / `-Reparar` / `-Atualizar` | Diagnostics, self-test, fix shortcuts, update attempt (disabled in this distribution) |
| `-Idioma pt\|en` | Forces the language (also via the `CLAUDE_CONTAS_IDIOMA` variable) |

</details>

## 🧠 How it works inside

Claude Desktop is an Electron app. The `--user-data-dir` option sets the folder where it keeps sign-in, session and settings. The app treats each folder as a separate instance.

```mermaid
flowchart LR
    S1["Claude - Principal"] --> D1[("App default folder")]
    S2["Claude - Work"] -->|"--user-data-dir"| D2[("ClaudeContas\Work")]
    S3["Claude - Client"] -->|"--user-data-dir"| D3[("ClaudeContas\Client")]
```

The code of Claude Desktop 6.28899.6 reads `--user-data-dir`, keeps the chosen folder (internal label `stay_chosen_folder`) and holds one instance per folder. The `CLAUDE_USER_DATA_DIR` variable is ignored by signed builds, so it is not used.

| What | Where |
| --- | --- |
| Tool, icons, config and log | `%LOCALAPPDATA%\ClaudeContas` |
| Sign-in and data of each extra account | `%USERPROFILE%\ClaudeContas\<name>` (the v1 `Claude-Work` folder is reused) |
| Scheduled task | Task Scheduler → `Claude Contas - Manutencao` |

## 📋 Historical upstream 2.2.2 evidence — does not validate this DZ23 build

The original project README recorded the following tests on 2026-11-24, Windows 11, Claude Desktop 6.28899.6 (MSIX). They have not been repeated for this 2.4.1 distribution:

- **Accounts:** main + 3 extra accounts open at once from their shortcuts, each with its own folder and window.
- **Sign-in:**
  - it survives a forced close of Claude;
  - diagnostics confirm the extra account differs from the main one;
  - a Google sign-in link fired by Windows itself was caught and handed to the right account, not the main one.
- **Install:**
  - the original one-line installer and no-questions install;
  - GitHub downloads preserving accents in the original distribution.
- **Maintenance:**
  - automatic update from an old version to the new one in the original distribution (remote updating is disabled in this DZ23 build);
  - the scheduled task running hidden (no admin);
  - the tray notification.
- **Menu and options:**
  - menu in Portuguese and English;
  - add, rename and remove accounts (accented names included);
  - both icon styles.
- **Claude Code:** the `/claude-contas` skill ran in a Claude Code session and updated, tested and diagnosed on its own.

Not tested: Windows 10, the legacy (non-MSIX) Claude install and corporate SSO sign-in.

## 🤖 Claude Code skill

In Claude Code, type `/claude-contas`. It:

1. Checks the local package; it does not attempt remote updates.
2. Runs diagnostics and the self-test.
3. If Claude changed something, uses [`tools/investigar.ps1`](tools/investigar.ps1) to open the new version's code, find what changed and propose a fix.

## 🩺 Troubleshooting

The detailed diagnostic, backup/restore and rollback procedure is in [`docs/BACKUP-RESTORE.md`](docs/BACKUP-RESTORE.md). Current backups use a `.dzbackup` file protected for the Windows user; do not treat it as an ordinary ZIP.

| Symptom | What to do |
| --- | --- |
| I signed in, closed it, and it asked to sign in again | Claude was force-closed seconds after signing in. Sign in again from the menu → **E** and wait for the countdown; to close, use the icon near the clock → **Quit** |
| The extra account asks to sign in | Menu → **E**. Sessions expire from time to time |
| I signed in and landed in the main account | Use the menu → **E**, which hands the sign-in to the right account |
| Diagnostics says "SAME account" | Menu → **E** and sign in with the other email |
| The shortcut does nothing | Menu → **T**. If it fails, **U**. If it still fails, `/claude-contas` in Claude Code |
| A notification says the accounts stopped | Claude changed something. Run `/claude-contas` in Claude Code or open an issue |
| A shortcut is gone | Menu → **C** (the scheduler also brings it back) |
| "Running scripts is disabled on this system" | Use the install command exactly as above. It changes no Windows policy |

## ⚠️ Limitations

- **Unofficial.** It relies on an Electron option that Anthropic may change. The self-test and the scheduler tell you if it stops working.
- **Desktop app only.** In the browser, use Chrome/Edge profiles.
- **Taskbar:** open windows show the regular Claude icon. The colored badge is on the shortcuts.
- **Cowork, the Chrome extension and other features backed by Windows services or the browser** are shared by all instances and may clash between accounts (not tested in depth).
- **Each account has its own plan and limits.** Check your plan's terms before using this at work.
- **Security:** each account's sign-in lives in a folder of your Windows user. Remote updates are disabled in this distribution. Install future versions only from a reviewed DZ23 ZIP.

## 🧹 Uninstall

1. Menu → **H** → turn off.
2. Menu → **R** for each account (choose whether to delete its folder).
3. Delete `%LOCALAPPDATA%\ClaudeContas`, the **Claude - Principal** shortcut and the **Claude Contas** Start menu folder.

The main account is not affected.

## 🙏 Credits

Original idea (on Mac) by [igorkas on Reddit](https://www.reddit.com/r/ClaudeAI/comments/1rkdigx/comment/oe0kazz/). On macOS: `open -n -a "Claude" --args --user-data-dir="$HOME/Library/Application Support/Claude-Work"` (not tested here).

## 📄 License

[MIT](LICENSE) · [Changelog](CHANGELOG.md) · [Install prompts](PROMPT.md)


## Historical DZ23 2.4.1 distribution notes

These notes describe the historical WPF dashboard and core hardening. The arbitrary eight-extra-profile limit is not valid for the current distribution; consult the current README and V3 plan.

**Important:** the dashboard and 2.4.1 changes still require the real-Windows validation matrix in [`docs/WINDOWS-VALIDATION.md`](docs/WINDOWS-VALIDATION.md). The historical four-instance evidence belongs to upstream 2.2.2, not this modified distribution. Remote updating is disabled until reviewed DZ23 releases exist; see [`SECURITY.md`](SECURITY.md).


### Updates in this DZ23 distribution

Remote self-update is **intentionally disabled** until a DZ23-owned repository with reviewed releases and an adequate trust chain exists. The update action reports this block instead of replacing this distribution with third-party upstream code. Install future versions from a verified DZ23 ZIP.


## Historical DZ23 distribution 2.4.1 additions

- WPF dashboard with session status inferred from local logs and per-profile process detection.
- Dashboard actions wait for child-process completion before refreshing the list.
- Protected backup for closed profiles (`.dzbackup`), with a format and identity manifest.
- Restore validates the manifest, blocks path traversal and symbolic links, and preserves the previous directory as a rollback copy.
- Profile path validation prevents identical/overlapping data directories and sharing with Claude's default profile.
- Remote updates remain disabled until a DZ23 release channel with a signed manifest and signature verification exists.
- Backups contain local session and authentication data. Protect your Windows account and never share `.dzbackup` files.


### Historical additional 2.4.1 hardening

- Correct Windows drive-root normalization and directory-boundary comparisons.
- Rejects junctions/links in any profile or configuration-storage path component.
- Exclusive lock and stale-write detection for concurrent JSON configuration updates.
- Blocks redirected configuration/profile paths and parent paths that contain the managed profiles directory.
- Backup v3 reopens the ZIP and verifies each compressed payload by SHA-256; restore verifies lengths and hashes before replacing the live profile.
- ZIP entry/size limits and rejection of Windows reserved names.
- Transactional installer validates scripts before replacement and attempts rollback if setup fails.
- Dashboard distinguishes log-derived login evidence from live authentication and reports process state as unknown when Windows cannot provide sufficient data.

- Open all registered profiles, skip those already running and confirm each process launch.

`powershell -NoProfile -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\ClaudeContas\claude-contas.ps1" -AbrirTodas` opens every profile that is not already running.


## DZ23 2.4.2 RC4
See `RC4-NOTES.md`.
