# Windows validation checklist — DZ23 2.4.1 RC3

Nothing in this checklist is claimed as executed or passed. Run on a disposable Windows 11 machine first, then repeat on each supported Windows build. Record OS build, PowerShell version, Claude Desktop version, test date, commit and logs.

## Static checks
- [ ] `Invoke-Pester ./tests/Release.Tests.ps1 -Output Detailed` in Windows PowerShell 5.1.
- [ ] `Invoke-Pester ./tests/Release.Tests.ps1 -Output Detailed` in PowerShell 7.
- [ ] Parse every `.ps1` in both PowerShell engines.
- [ ] Run PSScriptAnalyzer; triage warnings and fail on errors.
- [ ] Verify installer validates source before replacing installed scripts.
- [ ] Force a core replacement failure and a GUI replacement failure; verify prior scripts are restored.
- [ ] Install over RC2 and verify config, profiles, shortcuts and logs are preserved.

## Path and concurrency
- [ ] Test `C:\`, drive-root, UNC, relative, nested and sibling paths.
- [ ] Test exact duplicate, ancestor/descendant overlap and case-only path collisions.
- [ ] Test existing file path, missing parent and inaccessible path.
- [ ] Test junction/symlink at profile root, parent component and nested child.
- [ ] Launch simultaneous config writes from separate PowerShell processes; verify no lost/corrupt JSON.
- [ ] Launch simultaneous backup/restore operations for the same profile; second operation must fail clearly.
- [ ] Verify separate profile operations do not block unrelated profiles.

## Per-user data ACL (SEG-04)
- [ ] Run `Invoke-Pester ./tests/SEG-04.Tests.ps1` from Windows PowerShell 5.1 and PowerShell 7.
- [ ] Use only a disposable directory under `%TEMP%`; the test must inspect the root, profiles,
  backups, locks, journals, skill and principal directories.
- [ ] Every inspected directory must grant `FullControl` to the current Windows user and have
  no other access identity; failure to apply or verify the ACL must abort the operation.
- [ ] Confirm the core contains no administrator elevation request (`RunAs` or
  `#Requires -RunAsAdministrator`) and that no Claude process is started by the focused test.

## Account isolation
- [ ] Create two extra profiles and verify unique canonical directories.
- [ ] Try duplicate names with different casing and reserved names; ensure rejection.
- [ ] Open main + two extra profiles simultaneously; inspect command lines and profile logs.
- [ ] Confirm no Claude Code CLI process is terminated by any action.
- [ ] Test Google, email magic link and corporate SSO where available.
- [ ] Rename a profile and verify session data remains unchanged.
- [ ] Remove registration only; verify local profile data remains.
- [ ] Confirm custom external folders are never recursively deleted.

## Backup / restore
- [ ] Back up a closed disposable profile with nested, hidden, Unicode and empty directories.
- [ ] Verify manifest v3 contains file path, byte length and SHA-256 for every file.
- [ ] Compare every restored file SHA-256 and length with source.
- [ ] Verify backup refuses open profiles and reparse points in any path component.
- [ ] Verify backup detects files changed during the snapshot.
- [ ] Restore a valid v3 archive; verify the previous directory remains as `.pre-restore-*`.
- [ ] Restore legacy v1 and v2 archives; verify compatibility (v1 has no per-file hashes; v2 has hashes but no stable account ID).
- [ ] Try another profile's archive; ensure rejection.
- [ ] Try ZIP entries with `../`, rooted paths, drive letters, UNC paths, reserved names, invalid characters, duplicate/case-colliding paths and symbolic-link attributes.
- [ ] Try corrupt/truncated ZIP, missing manifest, altered manifest, altered payload and mismatched file hash.
- [ ] Try archive over compressed/expanded limits and excessive entry count.
- [ ] Force failure during directory swap and verify automatic rollback or explicit preserved rollback location.
- [ ] Verify backup ZIPs are stored only in an access-controlled, encrypted location.

## GUI and lifecycle
- [ ] Test 100%, 125%, 150% DPI and small laptop resolution.
- [ ] Verify login labels are explicitly log-derived, not represented as live verification.
- [ ] Verify WMI/CIM permission failures display `Não verificado`, not `Fechado`.
- [ ] Verify busy state disables actions and refresh happens only after process exit.
- [ ] Test add, rename, remove, backup, restore, diagnostics, self-test and repair.
- [ ] Confirm remote update remains disabled.
- [ ] Restart Windows and verify shortcuts and scheduled maintenance.
- [ ] Update Claude Desktop and run `-Testar`; record exact result.

## Release gate
Do not mark stable until all applicable checks pass and evidence is attached to the release. If Claude changes `--user-data-dir`, protocol callback or log semantics, mark the affected feature `BLOCKED_BY_EXTERNAL_DEPENDENCY` until reproduced and corrected.
