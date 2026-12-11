# Threat model STRIDE — DZ23 V3 (rascunho G0)

Escopo: CLI/GUI local, configuração, perfis, backup/restore, atalhos, instalador e atualização. O produto não intercepta credenciais nem modifica binários do Claude.

| Ameaça | Ativo/fronteira | Mitigação planejada | Requisito |
|---|---|---|---|
| Spoofing | identidade do perfil/processo | GUID estável, PID+hora+executável+argumentos, estado desconhecido em falha | VIA, QUI, NUC |
| Tampering | config, staging, backup, pacote | escrita atômica, hashes, envelope autenticado, reparse/TOCTOU, manifesto/hash | NUC, BKP, RST, SEG |
| Repudiation | ações e recuperação | logs sanitizados, journal durável, evidência hashada | NUC-06, SEG-02, QA-04 |
| Information disclosure | sessões, cookies, logs, backups | não ler tokens/cookies, DPAPI, sem ZIP claro, limpeza de parciais | BKP, LOG, SEG |
| Denial of service | perfis e operações | locks, limites, cancelamento, rollback, falha fechada | QUI, BKP, RST |
| Elevation/tampering externo | processo local, instalador, updater | sem admin, ACL, assinatura/canal, sem script remoto bruto | INS, UPD, SEG |

Limite residual: não há garantia absoluta contra aplicativo externo não cooperativo; o critério é detectar, abortar com original preservado e registrar o risco.
