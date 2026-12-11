# Security model and responsible use

Claude Contas is an unofficial local Windows utility. It does not bypass Claude authentication, subscription limits, account controls, or Anthropic access restrictions. Each profile must be an account the operator is authorized to use and use must comply with applicable Anthropic terms and organizational policies.

## Sensitive data handled

- Claude profile folders can contain authentication state, cookies, local conversations, settings, caches and other private data.
- `%LOCALAPPDATA%\ClaudeContas\contas.json` stores profile names and local folder paths.
- Local diagnostic logs can expose usernames, paths, account identifiers and process details. Review before sharing.
- Profile backup ZIPs contain sensitive authentication/session data. This release does not encrypt ZIP contents. Store them only on access-controlled, encrypted storage and do not upload or share them.
- The manifest's SHA-256 values detect accidental file corruption during restore. They are not a digital signature and do not prove who created or modified the archive.

## Security controls in 2.4.1

- Configuration is staged, parsed and backed up before replacement.
- Configuration writes use an exclusive inter-process lock and a source-hash check to reject stale concurrent updates.
- The configuration directory, installer destination and all profile path components are checked for reparse-point redirection.
- Malformed configuration is preserved and causes a fail-closed error rather than silently generating empty profiles.
- Profile and principal names loaded from configuration are validated before shortcut or filesystem operations.
- Profile paths are canonicalized; identical/overlapping paths, the default profile, roots, files, paths that contain the managed profiles root, and paths through reparse-point ancestors are rejected.
- Profile creation enforces the maximum of eight extra profiles and does not wrap numeric identifiers.
- Backup, restore and account removal are serialized per canonical profile path.
- Process termination is verified by PID polling; removal and guided sign-in stop if the target process remains active.
- Backup reopens the finished ZIP and verifies the decompressed payload against per-file SHA-256 values before publishing it.
- Backup rejects reparse points and records a versioned manifest with per-file SHA-256 and length.
- Restore checks the manifest, hashes, file sizes, archive bounds, path traversal, Windows reserved names, duplicate/case-colliding paths and symbolic links before swapping the profile.
- Restore preserves the prior profile directory as a uniquely named rollback copy.
- Installer source scripts are parsed before replacing installed files; both scripts are staged, validated and rolled back if setup fails.
- The GUI describes authentication as log-derived evidence, not live session verification.
- Remote self-update is disabled until a DZ23-owned signed release channel is implemented.

## Residual risks and limits

- A user can still start Claude manually while a backup is running. The utility checks process state before and after snapshot creation, but cannot lock the external Claude process itself. Close Claude and avoid launching it until backup/restore completes.
- The backup format is not encrypted. SHA-256 does not prevent a malicious party with write access from replacing both the content and its manifest.
- Windows PowerShell, WPF, NTFS reparse-point behavior, process command lines and Claude's internal log/CLI behavior require real Windows integration tests.
- Multi-instance operation depends on Claude Desktop continuing to honor `--user-data-dir`; Anthropic may change this without notice.
- Remote self-update is intentionally disabled. Do not re-enable it without signed release metadata, trusted key distribution, signature verification, rollback and CI release provenance.
- The tool is not an Anthropic product and does not guarantee that running multiple accounts concurrently is supported by Anthropic.

## Report a vulnerability

Do not include credentials, profile archives, tokens or private logs in public issues. Contact the repository maintainer privately and provide a minimal reproduction.
