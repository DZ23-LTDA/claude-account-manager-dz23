# 2.4.2 RC4

Shared lifecycle lock across cooperating commands; process-based launch confirmation; explicit failures for invalid names and unconfirmed login; callback logging redaction; configuration shape checks and atomic replacement; GUI rename validation; Pester CI exit enforcement and behavioral tests.

Limitations: external Claude launches do not honor the manager lock. Windows execution, login, WPF, backup and restore still require validation. Existing backups are not encrypted; remote signed updates and signed installer remain outstanding. This is not a final release.
