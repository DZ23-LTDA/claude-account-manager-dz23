# Adendo obrigatório ao Goal V3 — GitHub, qualidade contínua e release 10/10

Este arquivo registra a incorporação do texto fornecido pelo proprietário em 11/12/2026.

Fonte original recebida como anexo do proprietário; sua localização privada não é reproduzida neste repositório.

- SHA-256 da fonte: `70E8022D4AC040B7BC13E56CCC6328B4381EC7FC0E2330C5E66D16D5150DCEAB`
- 364 linhas; conteúdo integral preservado na fonte acima.

## Instruções incorporadas

1. Repositório oficial: `https://github.com/DZ23-LTDA/claude-account-manager-dz23`, branch `main`, remoto local `origin` configurado. A auditoria de sanitização foi executada antes do primeiro push; pushes posteriores são feitos somente após validação local.
2. O ciclo de trabalho obrigatório é: auditar, entender, planejar, implementar, testar, inspecionar, corrigir, retestar, commit, CI, revisar, publicar e verificar.
3. Antes do primeiro push: auditar árvore, histórico, arquivos ignorados, licenças, segredos, permissões, dependências e sanitização; nunca usar force push.
4. O repositório público deve excluir credenciais, sessões, caminhos pessoais, logs sensíveis, backups, caches, binários intermediários, checkpoints privados e ZIPs antigos.
5. CI real deve validar Windows PowerShell 5.1 e PowerShell 7, parser, Pester, PSScriptAnalyzer, segurança, testes de isolamento, recuperação, backup/restauração, instalação, smoke, dependências, licenças, SBOM e integridade, conforme aplicável.
6. Nenhuma alteração é concluída sem verificações locais, commit atômico, CI efetivamente executado e inspeção do resultado. Falha, cancelamento ou skip não é sucesso.
7. Auditar 100% dos arquivos de código, registrar responsabilidade, dependências, riscos, correções, testes e evidências; não inventar cobertura.
8. Metas: medir 90% de linhas e 85% de branches do núcleo quando tecnicamente possível; se não for mensurável, documentar limitação e evidência alternativa.
9. Manter documentação profissional, dependências justificadas/fixadas, revisão independente, releases SemVer e proteção das sessões do proprietário.
10. Estado final só pode ser `USO_PROPRIO_VALIDADO`, `RELEASE_CANDIDATE` ou `RELEASE_READY` quando os gates correspondentes e as evidências reais forem satisfeitos. `CI verde` sozinho não autoriza release.

## Distinção entre documento e solicitação

O texto acima é instrução de governança e critérios de execução, não evidência de que os critérios já foram atendidos. A solicitação ativa é continuar o Goal V3 integralmente, aplicar essas regras ao repositório local e sincronizar com o GitHub somente após a auditoria e autorização operacional segura.

## Estado inicial da incorporação

- `origin` foi configurado e consultado; a árvore pública sanitizada está sincronizada em `main` no commit `29eb819`.
- O projeto permanece `NOT_RELEASE_READY`.
- O CI remoto executado no run `48810191912` está verde nos dois shells; os gates de implementação, homologação manual, cobertura medida e release permanecem abertos.
- Nenhum processo Claude foi encerrado, nenhuma credencial foi lida e nenhum segredo foi publicado.
