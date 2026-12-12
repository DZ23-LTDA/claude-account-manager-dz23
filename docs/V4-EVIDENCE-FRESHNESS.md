# V4 — frescor da evidência

`tools/Test-EvidenceFreshness.ps1` fornece a checagem estrita exigida pelo adendo V4.2.1: a evidência deve apontar para o `HEAD` real do repositório, a árvore real deve estar limpa, o resultado deve estar dentro da raiz de evidência, sem reparse point no caminho, e o SHA-256 deve ser calculado por stream controlado.

O verificador é separado do `Test-Gate.ps1` legado, que continua aceitando commits ancestrais para não invalidar retroativamente o fluxo V3. Para promoção V4, a checagem estrita deve ser executada junto do gate aplicável.

Alterações relevantes no código, dependências, versão do Claude, gateway ou modelo exigem novo registro e novo resultado; não há promoção automática por evidência histórica.
