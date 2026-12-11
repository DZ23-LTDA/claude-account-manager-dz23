# Atualizações / Updates

## Estado atual

O canal de atualização remota do Claude Contas está **indisponível** nesta distribuição. A
CLI falha de forma segura e a GUI mantém o botão desativado. Nenhum script remoto é
executado, nenhuma instalação é alterada e nenhuma operação local é interrompida.

The remote Claude Contas update channel is **unavailable** in this distribution. The CLI
fails closed and the GUI keeps the update button disabled. No remote script is executed,
no installation is changed, and no local operation is interrupted.

## Procedimento futuro obrigatório

Quando houver um canal DZ23 provisionado, a atualização deverá baixar somente um pacote
de release publicado, comparar o tamanho e o SHA-256 com o manifesto publicado, validar
metadados e assinatura conforme a política de release, e só então instalar de modo
transacional com rollback. Falha de rede, hash divergente, assinatura ausente ou versão
inválida deve preservar a instalação atual.

Until that channel exists, não use comandos irm, iwr, curl ou iex apontando para scripts
remotos. Use um pacote local de release e confira os arquivos SHA256SUMS, SBOM.cdx.json e
PROVENANCE.json antes de distribuir internamente.
