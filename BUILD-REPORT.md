# RC4 verification

See RC4-NOTES.md for changes and limitations. Previous RC3 report retained below for history.

# DZ23 2.4.1 RC3 — build and verification report

## Scope
This release continues the RC2 hardening work. It closes additional source-level defects and adds stronger integrity checks. It remains a candidate pending Windows execution and Claude Desktop integration tests.

## Changes in 2.4.1
- Correct Windows root normalization and path overlap detection.
- Reject profile paths whose existing ancestors contain reparse points.
- Validate configured principal/extra names before creating shortcuts or operating on profiles.
- Serialize configuration writes with an exclusive inter-process lock.
- Serialize backup/restore/removal per canonical profile path.
- Migrate stable GUID identities into principal and extra-account records.
- Create backup manifest v3 with per-file SHA-256, byte length and stable profile GUID.
- Allow v3 backups to survive account renames while preventing accidental cross-profile restore; retain v1/v2 name-based compatibility.
- Reopen the completed ZIP and verify each compressed payload against the manifest before publishing it.
- Verify extracted file hashes and lengths before the live profile is swapped.
- Preserve restore v1/v2 compatibility with path validation (v1 has no per-file hash manifest; v2 has hashes but no stable account GUID).
- Bound restore archive sizes and entry counts; reject traversal, Windows-reserved names, symbolic links, duplicate manifests and case-colliding entries.
- Fail closed if Windows cannot provide Claude Desktop process command lines.
- Verify `taskkill` termination by polling the PID; account removal and guided sign-in stop if the target process remains active.
- Recheck process state immediately before recursive profile deletion to avoid deleting a profile reopened after deregistration.
- Serialize account removal with the same per-profile lock used by backup/restore.
- Use unique rollback names and report rollback recovery location.
- Validate installer source scripts before modifying installed files; stage both scripts and roll back on setup failure.
- Dashboard distinguishes log-derived authentication evidence and unknown process status.
- Adds an open-all-profiles action that skips already-running profiles and confirms each launch within a bounded wait.
- CI matrix covers Windows PowerShell 5.1 and PowerShell 7, plus PSScriptAnalyzer errors.

## Verification performed in this environment
- Source ZIP extracted and inspected.
- Files edited and packaged; ZIP integrity and file inventory are checked at packaging.
- No PowerShell 5.1/7, WPF runtime, Pester, PSScriptAnalyzer, Windows host, Claude Desktop installation or signing certificate is available in this environment.
- No Windows test is claimed as passed.

## Mandatory remaining tests
Follow `docs/WINDOWS-VALIDATION.md`. In particular:
- Run Pester and parser checks on both PowerShell engines.
- Run PSScriptAnalyzer and review any warnings.
- Test path overlap and junction/symlink rejection on NTFS.
- Test backup/restore round-trip with Unicode, hidden and nested files; compare every SHA-256.
- Test corrupt, truncated, oversized, duplicate-path, traversal and reserved-name ZIP files.
- Test installation over RC2 and force failures at each replacement/setup stage to confirm rollback.
- Test concurrent configuration and profile operations from separate PowerShell processes.
- Test multiple Claude Desktop profiles and Google/email/SSO sign-in callback behavior.
- Test WPF at 100%, 125%, 150% scaling and supported display sizes.

## Known limitations / external dependencies
- The package is source plus PowerShell/WPF scripts; no signed EXE/MSIX is included.
- Remote updates remain disabled until a DZ23-owned signed release channel exists.
- Backup ZIPs are not encrypted. They contain sensitive local session data and must be protected with Windows account ACLs and encrypted storage.
- SHA-256 in the archive manifest detects accidental corruption; it is not a signature and does not prove the archive publisher's identity.
- Session status is inferred from Claude local logs and may be unavailable if Anthropic changes log formats.
- Multi-instance behavior depends on the Claude Desktop build continuing to honor `--user-data-dir`; this must be verified against supported versions.
