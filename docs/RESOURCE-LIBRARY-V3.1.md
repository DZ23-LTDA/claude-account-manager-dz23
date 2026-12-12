# Biblioteca central de Skills e MCPs — V3.1

## Escopo entregue localmente

A biblioteca em `tools/ResourceLibrary.ps1` mantém um catálogo central por `DataRoot`,
definições versionadas, hash de conteúdo, histórico de importação, atribuições seletivas por
`ProfileId` e backups/restore com rollback. Skills são armazenadas como conteúdo; MCPs são
validados como JSON seguro.

Importações nunca carregam credenciais, cookies, sessões, tokens, chaves ou campos com nomes
equivalentes. Cada item importado tem `executable=false`; não há mecanismo de execução ou sync
automático. A UI apenas consulta o catálogo e deixa explícito que ações futuras exigem ação
explícita.

## Contratos e limites

- conflitos de mesmo ID são detectados por versão/hash e rejeitados antes de qualquer gravação;
- atribuições são independentes por perfil;
- catálogo e atribuições são publicados por substituição atômica, sem deixar estado temporário publicado;
- importação e atribuição usam lock exclusivo e falham fechadas quando outra operação está ativa;
- backup cobre catálogo, atribuições e definições, sem copiar a própria pasta de backups;
- restore cria rollback fora da raiz restaurada antes de substituir o estado;
- restore rejeita entradas ZIP absolutas ou com `..` antes de extrair;
- nenhum segredo é persistido ou “mascarado” para permitir importação;
- instalação, sincronização externa e recuperação com credenciais continuam fora do escopo
  local até homologação e decisão do proprietário.

## Evidência local

EVIDENCE: `pwsh -NoProfile -Command "Invoke-Pester -Path tests/RES-01-ResourceLibrary.Tests.ps1 -CI"` -> 4 passed, 0 failed, 0 skipped (tests/RES-01-ResourceLibrary.Tests.ps1)
EVIDENCE: `pwsh -NoProfile -Command "[scriptblock]::Create((Get-Content -Raw claude-contas-gui.ps1))"` -> parse-ok (claude-contas-gui.ps1)
