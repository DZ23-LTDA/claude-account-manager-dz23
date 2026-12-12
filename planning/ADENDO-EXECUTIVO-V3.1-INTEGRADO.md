# Adendo Executivo V3.1 — incorporação auditável

Data: 2026-12-12  
Escopo: continuidade até esgotar pendências executáveis, preservando os 104 requisitos
originais e adicionando IDs próprios para a biblioteca de Skills/MCPs.

## Fatias executadas nesta retomada

1. `RES-01..RES-06`: biblioteca central, atribuição seletiva, versão/hash/conflito,
   backup/restore/rollback, rejeição de segredo e ausência de execução automática.
2. `NUC-13`: ADR comparativo PowerShell/WPF versus C#/.NET e decisão limitada ao N1.
3. Homologação: roteiro externo, pré-condições e comandos reproduzíveis.

## Estado honesto

Os IDs RES possuem testes locais, mas sua promoção formal para verificados depende do portão
de requisitos e do CI. NUC-13 não foi promovido apenas por existir ADR. BKP-09 permanece sem
implementação criptográfica declarada até que uma biblioteca Argon2id/AEAD auditada seja fixada;
não é aceitável inventar criptografia. QA-02 original continua medido separadamente.

EVIDENCE: `Invoke-Pester tests/RES-01-ResourceLibrary.Tests.ps1` -> 3 passed, 0 failed (tests/RES-01-ResourceLibrary.Tests.ps1)
