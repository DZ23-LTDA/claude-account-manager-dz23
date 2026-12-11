# NOT_RELEASE_READY

Checkpoint: `.dz23/CHECKPOINT.json` (2026-12-11).

Estado verificado: 11 scripts PowerShell foram parseados sem erros em PowerShell 7.7.0. O harness foi normalizado para o Pester 3.4.0 disponível; a suíte completa passou 35/35, 0 falhas e 0 skips. Evidência: `planning/evidence-pester-v3.xml`. O encerramento forçado foi removido: `Stop-Tree` agora solicita `CloseMainWindow()` e falha fechado. O backup legado agora monta o ZIP em memória antes da proteção DPAPI, sem ZIP legível temporário em disco, e impõe limite de 64 MiB. O restore verifica espaço livre antes do staging e possui journal persistente, contenção nas raízes do usuário, rejeição de reparse points, recuperação sintética de `SWAPPING` e fault/restart checks persistidos para os quatro estados. Foi adicionada desinstalação por usuário que preserva perfis e backups por padrão. Isso valida somente checks estáticos/comportamentais e cenários sintéticos, não homologação runtime completa.

Entregável local adicional: `release/Claude-Account-Manager-DZ23-2.5.0-source.zip`, com SBOM CycloneDX e `SHA256SUMS`; o ZIP foi aberto e os arquivos essenciais foram confirmados. É pacote-fonte não assinado, não um instalador final.

Ainda não verificados: execução em Claude real, isolamento com dois/quatro perfis, backup/restore em runtime, fault injection de journal/crash recovery, resistência a TOCTOU/reparse, instalador em VM limpa, updater confiável, assinatura, CI de release, acessibilidade, performance e R13. Status permanece `NOT_RELEASE_READY`.
