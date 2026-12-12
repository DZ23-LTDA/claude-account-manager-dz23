# STATUS — CLAUDE ACCOUNT MANAGER DZ23 V3

Data: 2026-12-12
Estado do projeto: NOT_RELEASE_READY
Gate atual: G0 BASELINE (parcial) + CI público em execução + 87 requisitos VERIFIED pelo Test-Gate; gates N1 ainda pendentes

Atualização 2026-12-12: UI-09 promovida pelo Test-Gate no commit `ee84aa7` após 4 testes, incluindo execução fixture dos seis destinos de navegação e filtro comportamental. DPI, Narrator, contraste e temas permanecem nos limites de UI-07/UI-08.

Atualização 2026-12-12: VIA-05 e QUI-07 promovidos pelo Test-Gate. VIA-05 agora bloqueia abertura múltipla e mutações quando o smoke de versão falha; QUI-07 integra Restart Manager para detectar arquivos em uso. A validação não toca processos Claude reais.

Atualização 2026-12-12: UI-06 e UI-10 promovidos pelo Test-Gate após 4/4 testes focados, parser sem erros e PSScriptAnalyzer sem erros. A validação permanece local/TestMode; UI Automation real, DPI, contraste e Narrator continuam fora desta promoção.

## Fonte de verdade

- Plano: planning/PLANO_MASTER_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md
- Goal: planning/GOAL_MASTER_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md
- Revisão independente: planning/REVISAO_INDEPENDENTE_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md
- Requisitos: planning/REQUIREMENTS.json (104 requisitos atômicos gerados do Plano V3)
- Decisões: planning/DECISIONS.md
- Checkpoint: .dz23/CHECKPOINT.json

Os documentos V3 também estão na raiz da pasta de trabalho. V3 substitui V1/V2. Os documentos V2 em planning são históricos e não são fonte de verdade.

## Baseline real do think-M920q

- Windows 11 Pro, build 26300, x64.
- Windows PowerShell 5.1.26100.10248.
- Git disponível; repositório local inicializado.
- Commits de baseline local: a325d80 (V2), seguido pelos commits G0 V3 `cf1a760`, `3875280` e `375a779`.
- .NET runtime 8.0.34 presente; nenhum SDK .NET listado. Migração .NET não é requisito N1.
- Pester 3.4.0 disponível no Windows PowerShell; PSScriptAnalyzer ainda não instalado.
- Claude Desktop instalado como legado em %LOCALAPPDATA%\AnthropicClaude; nenhum pacote AppX detectado e alias claude-desktop.exe ausente.
- Pastas de versões do Claude observadas: 18.35363.2, 18.57950.2, 19.9903.0 e 19.9903.1.
- 14 processos Claude Desktop ativos apontavam para app-18.57950.2; 9 processos adicionais eram Claude Code. Nenhum processo foi encerrado.

## Execução e evidências desta sessão

- LOG-01: lock global de login assistido exercitado em raiz temporária; segundo login foi recusado antes de tocar o perfil. Evidência formal gerada por `Invoke-Evidence.ps1` e promoção pelo `Test-Gate.ps1` no commit `e062362`.
- BKP-11: publicação atômica, ACL privada, cancelamento sem artefato parcial, retenção configurável e inventário com SHA-256 implementados e exercitados; 2 testes passaram em Windows PowerShell 5.1 e PowerShell 7. Evidência formal e promoção pelo `Test-Gate.ps1` no commit `e062362`.
- QA-03: `Test-Gate.ps1` agora reprova evidência com `skipped != 0`, mesmo com `exit_code=0`; regressão dedicada passou 5/5 e a validação sintética passou nos dois hosts. Evidência formal e promoção no commit `e062362`.
- QUI-06: revisão de código foi delimitada para não confundir `LastWriteTimeUtc` de inventário com prova de ociosidade; teste focado 3/3 passou em PowerShell 7. O requisito já estava `VERIFIED` e não foi contado novamente.
- SEG-04: diretórios de dados gerenciados e perfis criados/importados recebem ACL exclusiva do usuário atual; teste focado 2/2 passou em PowerShell 5.1 e PowerShell 7, sem elevação ou processo Claude. Após a falha do CI por ACL herdada em subdiretório, a criação de cada diretório passou a aplicar e verificar a ACL; evidência formal regenerada no commit `10317fd`.
- LOG-02: fechamento de outras instâncias durante callback exige confirmação e é exclusivamente cooperativo; recusa do processo-fantoche aborta a operação. Teste focado 2/2 passou em PowerShell 5.1 e PowerShell 7; Test-Gate promoveu no commit `d2c58c8`.
- UI-11: exportação de diagnóstico estruturado é sanitizada, possui pré-visualização e exige consentimento antes do salvamento; fixture sensível não aparece no export. Teste focado 2/2 passou em PowerShell 5.1 e PowerShell 7; Test-Gate promoveu no commit `d2c58c8`.
- LOG-04: identidade do perfil exige confirmação explícita, ignora log antigo e retorna a DESCONHECIDA após reinício até revalidação. Teste focado 1/1 passou em PowerShell 5.1 e PowerShell 7; Test-Gate promoveu no commit `dfbbb59`.
- UPC-02: mudança de versão executa o smoke VIA-05 antes de liberar múltiplos perfis; smoke falho ou versão desconhecida mantém a abertura bloqueada. Teste focado 1/1 passou em PowerShell 5.1 e PowerShell 7; Test-Gate promoveu no commit `270b49b`.
- UPC-03: política de atualização documenta canais, fontes e datas, explicita o limite de controle externo e mantém a atualização remota DZ23 indisponível. Teste focado 2/2 passou; Test-Gate promoveu no commit `26ccc58`.
- INS-04: licença MIT, atribuição ao upstream e aviso de produto não oficial aparecem na documentação, GUI, instalador e pacote. Teste focado 3/3 passou; Test-Gate promoveu no commit `26ccc58`.
- SEG-06: varredura determinística de segredos cobre repositório e pacote sem registrar valores. Teste focado 2/2 passou; Test-Gate promoveu no commit `26ccc58`.
- UI-01: estados da GUI derivam da inspeção QUI (`Aberto`, `Fechado`, `Iniciando`, `Erro`, `Desconhecido`) e não de log antigo. Teste focado 2/2 passou; Test-Gate promoveu no commit `a28080e`.
- BKP-04: perfis grandes usam backup/restore em streaming com memória limitada; fixture controlada de 1 GiB passou. Teste focado 1/1 passou; Test-Gate promoveu no commit `a28080e`.
- RST-07: falha determinística de disco cheio durante staging preserva o original, limpa staging e não publica substituto. Teste focado 1/1 passou; Test-Gate promoveu no commit `a28080e`.
- UI-02/UI-04: ações da GUI têm estados visíveis para bloqueio, busy, sucesso/erro e confirmações específicas para remoção, exclusão e restauração. Testes focados 3/3 e 2/2 passaram em Pester 3.4/6.3; Test-Gate promoveu com evidência formal no commit `3c38d6c`.
- INS-01/02/03: instalação, desinstalação preservando dados e rollback determinístico por usuário foram cobertos em fixtures. Testes focados 3/3 passaram; Test-Gate promoveu com evidência formal no commit `3c38d6c`.
- BKP-02/03/08: envelope v2 autenticado, rejeição de adulteração/reordenação, identidade do perfil e importação legada v1–v3 foram cobertos. Testes focados 4/4 passaram; Test-Gate promoveu com evidência formal no commit `3c38d6c`. BKP-04 não foi recontado nesta fatia.
- QA-08: contrato documental de revisão independente foi reconciliado após parecer independente; contagem de 2 testes, reteste fechado e C05 limitado ao que o teste comprova. Teste 2/2 passou; Test-Gate promoveu com `reviewer=independent` no commit `6ed002d5`.
- UI-03/UI-05: recuperação conservadora, cancelamento cooperativo, foco/teclado, nomes de automação e status acessível foram cobertos em fixtures. Testes 3/3 e 3/3 passaram; Test-Gate promoveu no commit `6ed002d5`. Renderização WPF real/UI Automation continuam limites declarados.

- Parser PowerShell 5.1: 14 arquivos PowerShell analisados, 0 erros.
- Pester 3.4.0: 35 aprovados, 0 falhas, 0 ignorados; artefato planning/evidence-v3-current.xml; execução concluída com exit code 0.
- Gerador V3: 104 requisitos, 13 áreas, 0 IDs duplicados.
- NUC-01: `-DataRoot` opcional e `-TestMode` com limites em `%TEMP%` implementados; núcleo + GUI testados, 4 aprovados, 0 falhas; nenhum processo Claude foi iniciado.
- VIA-01: inventário estruturado somente leitura detectou instalação legada e launcher; não leu credenciais nem iniciou processo.
- SEG-01: threat model STRIDE estruturado em `planning/THREAT-MODEL.md`; revisão independente, controles de runtime e SEG-05 ainda pendentes.
- NUC-03: teto arbitrário de 8 perfis removido; fixture com slots 2..13 retorna 14 e cor determinística, 5 testes aprovados.
- NUC-04: corrupção de `contas.json` preservada em backup e rejeitada sem reset silencioso, 1 teste aprovado.
- NUC-02: migração de GUIDs estáveis agora persiste corretamente no Windows PowerShell 5.1 usando o backup preparado; fixture legada, renomeação e mudança de slot preservam IDs, 1 teste aprovado em cada host.
- NUC-05: concorrência de lock global e por perfil verificada com processos auxiliares e raiz temporária; mesmo perfil é recusado enquanto outro perfil prossegue, 2 testes aprovados em cada host.
- NUC-02/03/04/05: evidências geradas por `Invoke-Evidence.ps1`, hashes e commits conferidos por `Test-Gate.ps1`; quatro requisitos promovidos a `VERIFIED` sem corrupção de UTF-8 no catálogo.
- NUC-06: journal de restauração exercitado nos estados PREPARED, STAGED, SWAPPING e COMMITTED; cada recuperação foi repetida para verificar idempotência; 5 testes focados aprovados e promoção formal pelo Test-Gate em `2dcb05d`.
- NUC-11-A: fatia isolada de gestão cadastral implementada em `2bb6edf`: criar, importar, renomear, reordenar e remover cadastro preservando dados; 5 testes comportamentais aprovados em raiz temporária.
- NUC-11: ciclo de vida completo de perfis (criar, importar, abrir, abrir todos, fechar, renomear, reordenar, remover cadastro e exclusão protegida) coberto por 11 testes comportamentais em raiz temporária; promoção formal pelo Test-Gate em `9c3e2bd`. A GUI delega essas ações ao mesmo núcleo; validação visual real permanece fora deste aceite.
- NUC-08: GUI e CLI continuam usando o mesmo núcleo; a GUI agora expõe fechar, importar, reordenar e exclusão protegida, encaminha argumentos por `ArgumentList` e observa códigos não zero. Contrato binário `0/1` documentado em `docs/EXIT-CODES.md`; suíte dedicada passou 4/4 nos dois hosts e o requisito foi promovido pelo Test-Gate em `3589d15`.
- NUC-07: canonicalização rejeita UNC, dispositivo, ADS, nomes reservados, aliases 8.3 e reparse points; testes focados passaram 3/3, incluindo fixture NTFS real com junction, symlink e nome curto 8.3; promovido pelo Test-Gate em `59b14ae`.
- NUC-09: VIA-01 descobre raiz efetiva por fixture fora do caminho padrão, processo ou marcadores de instalação; diagnóstico e inventário publicam raiz, origem e marcadores sem credenciais; 3 testes focados passaram e foi promovido pelo Test-Gate em `7050d6a`.
- VIA-01: inventário estruturado publica tipo (`MSIX/Store`, legado, alias ou não detectado), versão, arquitetura, executável, alias e diretório de dados efetivo; 1 teste focado passou em PowerShell 5.1 e 7 e foi promovido pelo Test-Gate em `14167f5`.
- NUC-12: ADR documenta e limita o `ExecutionPolicy Bypass` atual em N1, registra alternativas e exige remoção/assinatura antes de N2; teste estático passou e foi promovido pelo Test-Gate em `6ee4522`.
- QUI-08: manual de backup/restauração e os diálogos da GUI declaram que o lock não garante exclusão mútua contra o Claude ou outro aplicativo externo; teste focado passou 1/1 e foi promovido pelo Test-Gate em `caf9b39`.
- QUI-06: revisão de código delimitou as decisões de processo/operação e confirmou que CPU e mtime não são usados como prova de ociosidade; teste focado passou 3/3 em Windows PowerShell 5.1 e PowerShell 7 e foi promovido pelo Test-Gate em `d7ea51e`.
- QUI-04: teste estático e fantoche não cooperativo confirmam fechamento cooperativo, timeout e falha segura sem `taskkill`, `Stop-Process` ou `/F`; teste focado passou 2/2 e foi promovido pelo Test-Gate em `c645fed`.
- UPC-04: revisão limitada ao caminho de atualização remota bloqueado confirma ausência de encerramento forçado, alteração de binário, firewall ou segurança; teste focado passou 2/2 e foi promovido pelo Test-Gate em `3910b21`.
- VIA-07: fontes oficiais atuais e ADR registram que não há autorização explícita para múltiplas contas; uso fica condicionado a titularidade, não compartilhamento, limites de automação e confirmação do proprietário; teste passou 1/1 e foi promovido pelo Test-Gate em `5917928`.
- SEG-01: revisão independente somente leitura conferiu 22 ameaças STRIDE, seis categorias e sete cenários obrigatórios; teste documental passou 1/1 e foi promovido pelo Test-Gate com `reviewer=independent` em `3e159ee`. A revisão não afirma eficácia dos controles nem prontidão de release.
- SUP-05: revisão do manual em português/inglês alinhou troubleshooting, backup/restauração, rollback, journal e limitações ao comportamento atual; teste focado passou 4/4 em Windows PowerShell 5.1 e PowerShell 7 e foi promovido pelo Test-Gate em `113441e` como `self-verified`. A revisão não substitui validação manual de contas reais.
- BKP-05: roundtrip do caminho real `Protect-BackupBytes`/`Open-ProtectedBackup` passou no mesmo usuário e rejeitou adulteração; teste focado passou 2/2 em Windows PowerShell 5.1 e PowerShell 7 e foi promovido pelo Test-Gate em `7173ff9` como `self-verified`.
- BKP-01: fixture com marcador conhecido não deixou ZIP legível, parcial ou marcador em nenhum arquivo; teste focado passou 2/2 em Windows PowerShell 5.1 e PowerShell 7 e foi promovido pelo Test-Gate em `1ada3a6` como `self-verified`.
- SUP-02: teste estático confirmou SHA completo para cada Action e versões fixas de Pester/PSScriptAnalyzer; 2 testes passaram em Windows PowerShell 5.1 e PowerShell 7 e o requisito foi promovido pelo Test-Gate em `cc55905` como `self-verified`.
- SUP-01: revisão do repositório reconciliou a versão corrente 2.5.0, documentação histórica, licença MIT e limitações de release; 2 testes passaram em Windows PowerShell 5.1 e PowerShell 7 e o requisito foi promovido pelo Test-Gate em `6f19fff` como `self-verified`.
- SUP-03: build atual gerou pacote fonte, SHA-256, SBOM CycloneDX 1.5 e proveniência vinculada ao commit; teste focado passou 2/2 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `3d814e2` como `self-verified`. O artefato permanece source-only e não assinado.
- BKP-06: backup/restauração passaram a limitar entradas, tamanho expandido, profundidade, razão de expansão e espaço livre antes/durante staging; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `6e1e481` como `self-verified`.
- BKP-07: caches e logs dispensáveis passaram a ser excluídos por padrão com lista documentada; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `bd837fe` como `self-verified`.
- QUI-01: identidade de processo Desktop agora inclui PID, hora de criação UTC, executável, linha de comando, argumentos e `UserDataDir`; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `7a45c92` como `self-verified`.
- QUI-02: falha na inspeção de processos agora é exercitada como bloqueio fail-closed da operação mutável; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `1ba577a` como `self-verified`.
- QUI-03: restauração e exclusão rechecavam o estado do processo imediatamente antes da mutação/commit, com journal de `SWAPPING`; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `193303a` como `self-verified`.
- QUI-05: processos Desktop agora carregam e filtram o SID do proprietário; processos de outro usuário não entram no conjunto mutável; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `e0f587d` como `self-verified`.
- RST-02: restauração rejeita traversal, ADS, nomes reservados, colisões de caixa/Unicode e atributos reparse; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `a06f73e` como `self-verified`.
- RST-03: staging de restauração recebe ACL privada do usuário atual e verificação explícita; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `d073186` como `self-verified`.
- RST-04: journal durável foi exercitado em `SWAPPING`, com rollback e segunda recuperação idempotente até `CLEANED`; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `a258f84` como `self-verified`.
- RST-05: verificação pós-extração foi extraída para rotina comum e exercitada com arquivos Unicode, ocultos, aninhados e caminho longo, incluindo adulteração negativa; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `d747f89` como `self-verified`.
- RST-06: commit de restauração aborta se a pasta-alvo for recriada externamente antes da troca; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `cadcf1e` como `self-verified`.
- RST-01: adulteração do artefato protegido falha antes da criação do staging; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `60434c4` como `self-verified`.
- BKP-10: manual e tela informam que o backup inclui dados locais de autenticação, cookies, histórico e configurações, e explicitam a fronteira DPAPI do mesmo usuário Windows; teste focado passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `d7a8328` como `self-verified`.
- LOG-03: o sink central sanitiza tokens, cookies e URLs antes de persistir logs; teste comportamental com fixtures sensíveis e teste estático de handlers passou 2/2 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `24a9a7e` como `self-verified`.
- UPC-01: fixture de versão anterior confirmou detecção de mudança, execução de um smoke e persistência da nova versão; segunda execução sem mudança não repete o smoke. Teste passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `b74fc39` como `self-verified`.
- SEG-02: fixture sensível foi sanitizada e o log central foi rotacionado para o limite de retenção; teste passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `ba4810d` como `self-verified`.
- SEG-03: nomes com &, ;, pipe, quebra de linha e controle são rejeitados; caminho com & é tratado literalmente e persistido. Teste passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `9f33b4d` como `self-verified`.
- UPD-01: varredura estática não encontrou URLs raw ou caminhos remotos de script no código, atalhos ou documentação; o repositório remoto permanece vazio/fail-closed. Teste passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `17a5242` como `self-verified`.
- UPD-02: CLI falha fechada, botão da GUI permanece desativado e procedimento futuro documenta pacote, manifesto, SHA-256 e rollback; teste passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `35ed418` como `self-verified`.
- QA-04: o gerador de evidências foi exercitado e registrou build Windows, PowerShell, estado do Claude, UTC, commit, hash e contagens; teste passou 1/1 em Windows PowerShell 5.1 e foi promovido pelo Test-Gate em `2f4886a` como `self-verified`.
- QA-01: evidência formal reexecutou parser/Pester/PSScriptAnalyzer localmente e confirmou o run CI `48822827224` com os dois jobs `success`; promovido a `VERIFIED`.
- Git: baseline local criado em a325d80.
- As verificações de parser/Pester foram executadas, mas ainda não promovidas a VERIFIED pelo protocolo de evidência e Test-Gate V3.
- QA-01 self-verified em 11/12/2026: Windows PowerShell 5.1 e PowerShell 7, ambos com Pester 6.3.0 e PSScriptAnalyzer 1.25.0, parser 20 arquivos sem erros, Pester 41/41 sem falhas/skip e PSScriptAnalyzer 0 erros (warnings registrados nos artefatos locais ignorados).
- QA-01 atualizado self-verified após NUC-02/NUC-05/governança: parser 23 arquivos sem erros, Pester 48/48 sem falhas/skip e PSScriptAnalyzer 0 erros nos dois hosts; warnings permanecem registrados e não foram ocultados.
- CI público self-verified: run `48835903158`, commit público `5d63eb5`, jobs `powershell` e `pwsh` concluídos com sucesso; 57 testes, parser sem erros e PSScriptAnalyzer sem erros nos dois jobs. Avisos do analyzer e de Node.js permanecem registrados; isso não autoriza release sem os demais gates.
- CI público self-verified: runs `48847918567` (código), `48849221825` (catálogo NUC-08) e `48850492356` (catálogo NUC-11), commits públicos `af3331e`, `dd03eb6` e `14f2022`, jobs `powershell` e `pwsh` concluídos com sucesso; 63 testes, parser sem erros e PSScriptAnalyzer sem erros nos dois jobs. A nova fatia NUC-07/NUC-09 ainda precisa ser publicada e verificada no CI público. Avisos do analyzer e de Node.js permanecem registrados; isso não autoriza release sem os demais gates.
- CI público self-verified após a correção de compatibilidade: run `48858481992`, commit público `a4febea`, jobs `powershell` e `pwsh` concluídos com sucesso; 68 testes, parser sem erros e PSScriptAnalyzer sem erros nos dois jobs. Avisos do analyzer permanecem registrados; isso não autoriza release sem os demais gates.
- CI público self-verified após VIA-01: run `48860114524`, commit público `ccfa268`, jobs `powershell` e `pwsh` concluídos com sucesso; 69 testes, parser sem erros e PSScriptAnalyzer sem erros nos dois jobs. Avisos do analyzer permanecem registrados; isso não autoriza release sem os demais gates.
- CI público self-verified após NUC-12: run `48861472123`, commit público `1f0a854`, jobs `powershell` e `pwsh` concluídos com sucesso; 70 testes, parser sem erros e PSScriptAnalyzer sem erros nos dois jobs. Avisos do analyzer permanecem registrados; isso não autoriza release sem os demais gates.
- CI público self-verified após QUI-06 e correção de compatibilidade UTF-8 do QUI-08: run `48864483080`, commit público `014330d`, jobs `powershell` e `pwsh` concluídos com sucesso; 74 testes, parser sem erros e PSScriptAnalyzer sem erros nos dois jobs. Avisos do analyzer permanecem registrados; isso não autoriza release sem os demais gates.
- CI público self-verified após VIA-07: run `48866865314`, commit público `d8d632c`, jobs `powershell` e `pwsh` concluídos com sucesso; 79 testes, parser sem erros e PSScriptAnalyzer sem erros nos dois jobs. Avisos do analyzer permanecem registrados; isso não autoriza release sem os demais gates.
- CI público self-verified após BKP-05: run `48873699526`, commit público `4bd9fa7`, jobs `powershell` e `pwsh` concluídos com sucesso; 86 testes, parser sem erros e PSScriptAnalyzer sem erros nos dois jobs. Avisos do Node.js das actions permanecem registrados; isso não autoriza release sem os demais gates.
- CI público self-verified após integração das fatias offline: run `48923792977`, commit público `564769f`, jobs `powershell` e `pwsh` concluídos com sucesso; Pester, parser e PSScriptAnalyzer verdes. Test-Gate local no commit `ed65876` promoveu VIA-02, UPC-05/06/07, UPD-03/04/05/06/07, INS-05 e SUP-04; 82/104 requisitos VERIFIED, 22 pendentes. Itens externos continuam não promovidos.

## Observação de atualização do Claude

A função atual Get-ClaudeVersion retorna 19.9903.1 pela pasta instalada mais alta, enquanto os 14 processos ativos observados executam app-18.57950.2. Isto comprova divergência entre versão instalada detectada e versão dos processos ativos neste snapshot; não comprova quando ou por que ocorreu a atualização, nem se alguma tarefa foi interrompida. UPC-01 precisa modelar separadamente versão instalada e versões em execução.

## Decisões padrão aplicadas

- D1: N1 USO_PROPRIO_VALIDADO primeiro; N2 somente depois.
- D2: esta máquina Windows 11, com raiz de teste isolada.
- D3: o proprietário executa login e confirma identidade; o agente não lê credenciais.
- D4: o agente só poderá abrir instâncias com pasta de teste e só poderá pedir fechamento normal das instâncias que ele próprio abriu; nenhuma instância do proprietário será tocada.
- D5: sem compra, publicação, certificado real ou endpoint real.
- D6: manter PowerShell até N1; reavaliar stack por ADR medida para N2.

## Próximas fatias

1. Continuar as promoções N1 restantes: VIA, LOG, QUI, NUC, BKP/RST, INS/UI, SEG, QA e SUP.
2. Continuar as demais fatias N1 de processo, backup/restauração, UX e segurança; NUC-07/NUC-09 já estão formalmente VERIFIED.
4. G0.5 E1/E2 só após ambiente de teste seguro sem risco de roteamento para as instâncias ativas do proprietário.
5. Preparar roteiros manuais E3/E4/VIA-03/VIA-04 sem acessar credenciais.
