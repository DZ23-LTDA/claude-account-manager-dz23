# Modelo de ameaças STRIDE — Claude Account Manager DZ23 V3

**Versão:** 1.0 — fechamento documental do SEG-01  
**Data:** 2026-12-11  
**Escopo:** N1 `USO_PROPRIO_VALIDADO`; as extensões marcadas N2 permanecem fora do gate N1.  
**Fonte de autoridade:** `planning/PLANO_MASTER_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md`, especialmente as seções 4, 6.1–6.13, 7 e 9.  
**Estado da verificação:** este documento satisfaz a estrutura documental do SEG-01. Ele não é evidência de que os controles já foram implementados ou testados.

## 1. Objetivo, método e limites

Este modelo aplica STRIDE aos fluxos locais do gerenciador: CLI, GUI, configuração, identidade de perfil, descoberta do Claude Desktop, processos, locks, journal, backup, restauração, atalhos, instalação, diagnóstico e atualização. Cada ameaça tem um ID atômico, ator, ativo, fronteira de confiança, cenário, controles ligados a requisitos V3, risco residual e decisão do proprietário.

O produto não deve:

- ler, registrar, copiar ou digitar credenciais, tokens, cookies ou URLs de callback;
- modificar binários oficiais do Claude, injetar DLL, instalar proxy de autenticação ou contornar autenticação, cotas ou termos de uso;
- tratar conteúdo de arquivo, página, log ou saída de ferramenta como instrução executável;
- encerrar à força processos do proprietário, do Claude Code, de outro usuário ou não relacionados.

### 1.1 Convenções de estado

- **Controle planejado:** requisito, decisão ou procedimento definido no V3; ainda precisa da evidência do seu teste de aceite.
- **Risco residual:** exposição que permanece mesmo com o controle planejado. `RA-*` identifica o risco e não significa que ele foi ignorado.
- **Decisão default:** decisão registrada em `planning/DECISIONS.md` a partir dos defaults D1–D6 do plano. Não equivale a `owner-signed-off`.
- **Aceite pendente:** o risco exige confirmação explícita do proprietário antes de ser usado como justificativa operacional; não é uma declaração de aprovação.
- **Não verificado:** não há, neste documento, alegação de teste executado, revisão de ACL, teste de processo ou prova de isolamento.

## 2. Ativos e atores

### 2.1 Ativos protegidos

| ID | Ativo | Propriedade de segurança |
|---|---|---|
| `AS-01` | Identidade e associação do perfil | autenticidade, integridade, separação entre perfis |
| `AS-02` | Dados do Claude e arquivos de configuração | confidencialidade, integridade, disponibilidade |
| `AS-03` | Configuração, manifesto, locks e journal | integridade, durabilidade, recuperação idempotente |
| `AS-04` | Backups, staging e chaves de backup | confidencialidade, autenticidade, integridade |
| `AS-05` | Processos e estado de quiescência | autenticidade da instância, segurança de mutação |
| `AS-06` | Credenciais, tokens, cookies e callbacks | confidencialidade; o gerenciador não os possui nem os lê |
| `AS-07` | Pacote, instalador, scripts e metadados de atualização | autenticidade, integridade e cadeia de suprimentos |
| `AS-08` | Logs, diagnóstico, evidências e trilha de auditoria | minimização de dados, integridade e atribuição |
| `AS-09` | Atalhos, tarefas e configurações do usuário | integridade e previsibilidade de execução |

### 2.2 Atores e capacidades

| ID | Ator | Capacidade considerada | Confiança inicial |
|---|---|---|---|
| `ACT-01` | Proprietário / usuário autorizado | usa a GUI/CLI, confirma identidade e decide operações destrutivas | confiável para decisão; pode errar ou ser enganado |
| `ACT-02` | Outro usuário local do Windows | tenta ler, alterar ou abrir dados fora de sua autorização | não confiável |
| `ACT-03` | Processo local do mesmo usuário | pode alterar arquivos, manter handles, abrir o Claude ou competir por locks | não confiável para exclusão mútua |
| `ACT-04` | Arquivo ou pacote malicioso | fornece nomes, caminhos, ZIP, JSON, journal, script ou metadados hostis | não confiável |
| `ACT-05` | Rede/servidor hostil | intercepta, substitui, rebaixa ou atrasa metadados e downloads | não confiável |
| `ACT-06` | Atualização ou cadeia de distribuição comprometida | entrega pacote, ação, dependência ou metadado adulterado | não confiável até verificação |
| `ACT-07` | OS, energia ou processo que termina abruptamente | causa crash, reinício, perda de energia ou interrupção no meio de uma operação | evento não confiável |
| `ACT-08` | Claude Desktop / Claude Code externo ao gerenciador | pode cooperar, ignorar pedido de fechamento ou alterar arquivos próprios | não controlado pelo produto |

## 3. Fronteiras de confiança e fluxos

Uma fronteira indica mudança de autoridade ou de formato confiável. Cruzar a fronteira exige validação; não há confiança implícita por estar no mesmo computador.

| ID | Fronteira | Lado confiável | Lado não confiável / condição | Regra de entrada |
|---|---|---|---|---|
| `TB-01` | Usuário ↔ gerenciador | intenção confirmada pelo usuário e código do gerenciador | nomes, confirmações ambíguas, conteúdo de tela e pedidos não confirmados | confirmação específica para destruição; identidade permanece `DESCONHECIDA` sem confirmação (`LOG-04`, `UI-04`) |
| `TB-02` | CLI/GUI ↔ casos de uso | argumentos normalizados e casos de uso comuns | entrada textual, seleção de perfil, caminho, idioma e estado visual | validação estrita e códigos de saída; GUI e CLI não têm regras de segurança divergentes (`NUC-08`, `UI-01`–`UI-06`) |
| `TB-03` | Gerenciador ↔ raiz de dados | arquivos criados pelo gerenciador com ACL e manifesto | arquivos modificados externamente, reparse points, ADS, UNC, dispositivos e colisões | canonicalização, rejeição e rechecagem imediatamente antes da mutação (`NUC-07`, `SEG-03`, `SEG-04`) |
| `TB-04` | Gerenciador ↔ processo Claude | processo identificado por PID, criação, executável e argumentos parseados | processo com PID reutilizado, Claude Code, outro usuário ou aplicativo não cooperativo | identidade completa; falha de inspeção vira desconhecida; sem encerramento forçado (`QUI-01`–`QUI-06`) |
| `TB-05` | Gerenciador ↔ backup/restauração | envelope autenticado e staging privado após validação integral | backup importado, truncado, adulterado, de outro perfil ou com nomes hostis | autenticar antes de extrair, limites, validação de caminho e journal (`BKP-02`–`BKP-06`, `RST-01`–`RST-04`) |
| `TB-06` | Gerenciador ↔ rede/metadados | somente metadado verificado conforme política | servidor, DNS, proxy, mirror, download e falha de rede | sem execução de script remoto; hash/assinatura quando aplicável; falha não desliga verificação (`UPD-01`, `UPD-02`, `UPD-05`) |
| `TB-07` | Instalador/atalhos ↔ Windows | manifesto conhecido e permissões do usuário | pacote adulterado, política local, associação ou tarefa inesperada | instalação sem elevação, manifesto, rollback e revisão de comando (`INS-01`–`INS-04`, `NUC-12`) |
| `TB-08` | Execução ↔ crash/retomada | estados duráveis do journal | interrupção entre quaisquer dois passos | transições duráveis, estado explícito, retomada idempotente e original preservado (`NUC-06`, `RST-04`) |
| `TB-09` | Evidência ↔ decisão de gate | resultado hashado e commit limpo | saída simulada, artefato trocado, skip ou evidência de outro commit | evidência gerada por ferramenta, hash conferido, `failed=0`, `skipped=0` e revisão independente quando exigida (`QA-01`–`QA-04`, `QA-08`) |

### 3.1 Fluxos de dados relevantes

| ID | Fluxo | Fronteiras cruzadas | Observação de segurança |
|---|---|---|---|
| `DF-01` | comando CLI/GUI → caso de uso → arquivo de configuração | `TB-01`, `TB-02`, `TB-03` | nenhum texto de entrada vira comando de shell |
| `DF-02` | caso de uso → inspeção de processo → decisão de abrir/fechar | `TB-01`, `TB-04` | processo identificado; pedido cooperativo apenas |
| `DF-03` | configuração/perfil → backup → envelope → arquivo de backup | `TB-03`, `TB-05` | dados sensíveis não ficam em ZIP claro durante a criação |
| `DF-04` | backup → autenticação → staging → troca/journal → perfil | `TB-05`, `TB-08` | nenhum arquivo é publicado antes da autenticação completa |
| `DF-05` | pacote/metadado → verificação → instalação/atualização | `TB-06`, `TB-07` | rede não é autoridade de execução |
| `DF-06` | operação → log/journal/evidência → gate | `TB-08`, `TB-09` | saída sanitizada e vinculada a commit/hash |

## 4. Registro STRIDE atômico

Cada linha abaixo é uma ameaça independente. O campo **controle/requisito** liga a ameaça a requisitos V3; o campo **risco residual** explicita o que continua possível; o campo **decisão do dono** identifica a decisão aplicável e seu estado, sem inventar aprovação.

| ID | STRIDE | Cenário e ativo afetado | Ator / fronteira | Controle planejado e requisito V3 | Risco residual (`RA-*`) | Decisão do dono |
|---|---|---|---|---|---|---|
| `S-01` | Spoofing | Nome ou slot é usado para se passar por outro perfil (`AS-01`). | `ACT-03` / `TB-02`, `TB-03` | GUID estável, identidade independente de nome/slot e confirmação do usuário (`NUC-02`, `LOG-04`). | `RA-01`: uma identidade mal confirmada pelo usuário pode permanecer errada; não há prova por log antigo. | `OD-01` / D3: o proprietário confirma a identidade; aceite pendente até roteiro manual. |
| `S-02` | Spoofing | PID é reutilizado e uma instância diferente é tratada como a original (`AS-05`). | `ACT-03` / `TB-04` | PID + hora de criação + executável + argumentos parseados; falha vira desconhecida (`QUI-01`, `QUI-02`). | `RA-02`: uma API de inspeção defeituosa ou mudança futura do processo pode exigir bloqueio conservador. | `OD-02` / D4: nenhuma instância do proprietário pode ser tocada; bloqueio é preferido a ação ambígua. |
| `S-03` | Spoofing | Outro usuário tenta operar ou representar dados do proprietário (`AS-02`, `AS-04`). | `ACT-02` / `TB-03`, `TB-07` | ACL por usuário, sem elevação, descoberta de processo com proprietário e recusa de processo de outro usuário (`QUI-05`, `SEG-04`). | `RA-03`: malware já executando com os mesmos privilégios do usuário pode agir como o usuário. | `OD-03` / D2–D4: N1 limita-se à máquina do proprietário e não promete proteção contra comprometimento do mesmo usuário. |
| `T-01` | Tampering | Configuração JSON, manifesto ou cópia anterior é alterada, truncada ou substituída (`AS-03`). | `ACT-03`, `ACT-04` / `TB-03` | versão de schema, validação estrita, escrita atômica, cópia anterior e recuperação explícita (`NUC-04`). | `RA-04`: alteração entre leitura e commit ainda pode gerar bloqueio ou exigir restauração manual. | `OD-04` / D6: falha fechada e preservação da cópia anterior são obrigatórias; não aceitar reset silencioso. |
| `T-02` | Tampering | Backup malicioso muda cabeçalho, bloco, marcador final, ordem ou origem (`AS-04`). | `ACT-04` / `TB-05` | envelope autenticado, AEAD por blocos, marcador final, chave por backup e autenticação antes de tocar o vivo (`BKP-02`, `BKP-03`, `RST-01`). | `RA-05`: comprometimento do usuário ou da chave/ambiente de teste pode impedir recuperação; não há garantia contra endpoint já comprometido. | `OD-05` / D3: o proprietário fornece e mantém o backup; nunca confiar em arquivo sem autenticação integral. |
| `T-03` | Tampering | Arquivo usa traversal, ADS, reparse, UNC, dispositivo, nome reservado ou sobreposição para redirecionar uma mutação (`AS-02`, `AS-04`). | `ACT-04` / `TB-03`, `TB-05` | canonicalização e rejeição de todos os casos, incluindo ancestrais e sobreposição; rechecagem antes do commit (`NUC-07`, `RST-02`, `RST-06`). | `RA-06`: uma nova semântica do Windows ou uma condição TOCTOU não modelada pode forçar abortamento; segurança absoluta contra outro processo não é prometida. | `OD-06` / D4: abortar é aceitável; nunca compensar uma inspeção incerta com força bruta. |
| `T-04` | Tampering | Instalador, script, ação de CI ou pacote de atualização adulterado executa código ou altera arquivos (`AS-07`, `AS-09`). | `ACT-04`, `ACT-06` / `TB-06`, `TB-07` | sem script remoto bruto, ações fixadas por SHA, versões fixadas, manifesto/hash e política de atualização sem execução implícita (`UPD-01`, `UPD-02`, `UPD-05`, `SUP-02`). | `RA-07`: sem certificado/endpoint reais, N2 não pode provar autenticidade de distribuição; build local comprometido permanece fora do modelo. | `OD-07` / D5: nenhuma publicação, compra ou certificado real no N1; N2 fica bloqueado. |
| `T-05` | Tampering | Crash interrompe uma troca e deixa journal, staging ou destino em estado intermediário (`AS-03`, `AS-04`). | `ACT-07` / `TB-08` | journal durável com estados, publicação atômica, limpeza e retomada idempotente (`NUC-06`, `BKP-11`, `RST-04`). | `RA-08`: perda física de disco ou corrupção simultânea do original e do journal pode exigir restauração externa. | `OD-08` / D6: preservar o original tem precedência sobre concluir a operação; retomar só com estado conhecido. |
| `R-01` | Repudiation | Usuário ou processo nega uma ação porque log/journal não registra operação, identidade ou resultado suficiente (`AS-08`). | `ACT-01`, `ACT-03` / `TB-01`, `TB-08`, `TB-09` | logs sanitizados, journal durável, commit/hash e evidência estruturada com ambiente (`NUC-06`, `SEG-02`, `QA-04`). | `RA-09`: logs podem ser removidos pelo próprio usuário com acesso à pasta; não há auditoria remota imutável no N1. | `OD-09` / D2: auditoria local é suficiente para N1; retenção e rotação devem ser documentadas, não presumidas. |
| `R-02` | Repudiation | Evidência de teste é trocada, simulada ou associada a outro commit (`AS-08`). | `ACT-01`, `ACT-06` / `TB-09` | script gera evidência, hash do resultado, commit limpo, contagens e revisão independente (`QA-01`–`QA-04`, `QA-08`). | `RA-10`: uma ferramenta de execução comprometida pode falsificar o resultado; revisão independente reduz, mas não elimina, o risco. | `OD-10` / D1: nenhum gate fecha por narrativa ou nota; `VERIFIED` exige evidência válida. |
| `I-01` | Information disclosure | Log, diagnóstico, erro ou evidência vaza token, cookie, URL de callback ou conteúdo de login (`AS-06`, `AS-08`). | `ACT-03`, `ACT-05` / `TB-01`, `TB-06`, `TB-09` | proibição de leitura, padrões sensíveis em fixtures, sanitização e pré-visualização com consentimento (`LOG-03`, `SEG-02`, `UI-11`). | `RA-11`: um componente externo pode registrar dados antes do gerenciador; o produto não consegue limpar logs de terceiros. | `OD-11` / D3: o agente nunca recebe credenciais; proprietário deve interromper o roteiro se a tela pedir compartilhamento. |
| `I-02` | Information disclosure | Backup ou staging deixa artefato em claro, parcial ou legível por outro usuário (`AS-04`). | `ACT-02`, `ACT-03` / `TB-03`, `TB-05` | criação sem artefato em claro, DPAPI CurrentUser, ACL, streaming, limpeza de parciais e publicação atômica (`BKP-01`, `BKP-05`, `BKP-06`, `BKP-11`, `RST-03`). | `RA-12`: administrador do Windows ou malware do mesmo usuário pode acessar dados enquanto o perfil está disponível; N1 não é proteção contra administrador comprometido. | `OD-12` / D2–D3: N1 usa o usuário atual e DPAPI; modo portátil/multiplataforma depende de N2/E3. |
| `I-03` | Information disclosure | Um perfil acessa sentinela, configuração ou sessão de outro perfil (`AS-01`, `AS-02`). | `ACT-03`, `ACT-08` / `TB-03`, `TB-04` | raiz única isolável, descoberta efetiva, separação de caminhos e abortamento em caso de versão desconhecida (`NUC-01`, `NUC-09`, `VIA-02`, `VIA-05`). | `RA-13`: o Claude pode compartilhar recursos fora do controle do gerenciador; o isolamento deve ser medido por recurso e versão, não inferido. | `OD-13` / D1–D2: uso real só após G4 e roteiro do proprietário; recursos não testados ficam explicitamente não suportados. |
| `I-04` | Information disclosure | Outro usuário lê ou altera dados por ACL permissiva, atalho ou tarefa criada pelo produto (`AS-02`, `AS-09`). | `ACT-02` / `TB-03`, `TB-07` | ACL por usuário, execução sem elevação, manifesto e inspeção de instalação (`SEG-04`, `INS-01`–`INS-04`). | `RA-14`: políticas corporativas, backup do sistema ou administrador podem ampliar acesso fora da aplicação. | `OD-14` / D2: N1 não promete isolamento contra administrador; qualquer ACL divergente bloqueia o gate. |
| `D-01` | Denial of service | Dois comandos ou um processo externo disputam o mesmo perfil; uma corrida ocorre entre inspeção e mutação (`AS-02`, `AS-03`). | `ACT-03`, `ACT-08` / `TB-03`, `TB-04`, `TB-08` | locks por usuário/perfil, ordem global, timeout, cancelamento, rechecagem antes de cada mutação e journal (`NUC-05`, `QUI-03`, `RST-06`). | `RA-15`: processo externo não cooperativo pode impedir progresso indefinidamente até timeout; não há exclusão mútua absoluta contra ele. | `OD-15` / D4: recusar/abortar é aceitável; nunca encerrar à força o processo do proprietário. |
| `D-02` | Denial of service | Crash, reinício ou energia interrompe backup/restore/remoção e deixa operação indisponível (`AS-02`, `AS-03`, `AS-04`). | `ACT-07` / `TB-08` | estados duráveis, retomada idempotente, original preservado, limpeza e rollback (`NUC-06`, `RST-04`, `RST-07`, `INS-03`). | `RA-16`: corrupção física ou falta de espaço pode exigir intervenção manual; disponibilidade não é garantida. | `OD-16` / D6: integridade vence disponibilidade; estado `DESCONHECIDO` bloqueia operação mutável. |
| `D-03` | Denial of service | ZIP/banco/JSON muito grande, profundamente aninhado ou com razão de expansão causa consumo excessivo (`AS-04`). | `ACT-04` / `TB-05` | limites de entradas, tamanho expandido, profundidade, espaço, streaming e cancelamento (`BKP-04`, `BKP-06`, `UI-03`). | `RA-17`: ataques de consumo no próprio volume ou no OS podem impedir o processo antes da validação. | `OD-17` / D2: limites documentados e falha limpa são aceitáveis; valores não medidos não podem ser prometidos. |
| `D-04` | Denial of service | Atualização externa, janela de login ou callback exige estado que o gerenciador não controla (`AS-02`, `AS-05`). | `ACT-05`, `ACT-08` / `TB-04`, `TB-06` | detectar/avisar/revalidar, serializar login e bloquear múltiplos quando a versão é desconhecida (`VIA-05`, `LOG-01`, `LOG-02`, `UPC-01`–`UPC-04`). | `RA-18`: o fornecedor pode mudar o comportamento e interromper uma sessão; o produto não promete retomada de tarefa. | `OD-18` / D5: N1 não controla o atualizador do Claude nem publica canal próprio; o usuário decide quando revalidar. |
| `E-01` | Elevation of privilege | Script, atalho ou instalador usa elevação, `-ExecutionPolicy Bypass` ou comando interpolado para agir fora da intenção (`AS-07`, `AS-09`). | `ACT-04`, `ACT-01` / `TB-02`, `TB-07` | sem elevação, argumentos por lista, justificativa ADR para ocorrências N1 e remoção em N2 (`NUC-08`, `NUC-12`, `INS-01`–`INS-04`, `SEG-03`). | `RA-19`: política local pode permitir comportamento diferente; uma instalação já comprometida não é reparada por este documento. | `OD-19` / D6: preservar PowerShell em N1 não autoriza bypass sem justificativa; ocorrência inesperada bloqueia release. |
| `E-02` | Elevation of privilege | Nome de perfil, caminho, idioma ou conteúdo importado injeta comando, expressão ou parâmetro (`AS-01`, `AS-02`). | `ACT-04` / `TB-02`, `TB-03` | validação, quoting/argumentos por lista e testes com aspas, `&`, `;`, newline e controles (`NUC-08`, `SEG-03`). | `RA-20`: vulnerabilidade em componente externo chamado pelo sistema pode permanecer fora do alcance do parser local. | `OD-20` / D6: não aceitar interpolação para “facilitar”; casos não cobertos viram bloqueio, não exceção silenciosa. |
| `E-03` | Elevation of privilege | Atualização ou dependência comprometida executa código com os privilégios do usuário (`AS-07`). | `ACT-05`, `ACT-06` / `TB-06`, `TB-07` | atualização do DZ23 indisponível sem canal; hash/assinatura, ações SHA-pinned, dependências fixadas e sem execução de script remoto (`UPD-01`–`UPD-05`, `SUP-02`, `SUP-03`). | `RA-21`: sem endpoint/certificado reais, autenticidade de distribuição pública não é provada no N1; comprometimento de origem continua possível. | `OD-21` / D5: proprietário não autorizou compra/publicação/certificado; N2 permanece bloqueado. |
| `E-04` | Elevation of privilege | Pacote legítimo é rebaixado, misturado ou executado fora de uma cadeia de atualização confiável (`AS-07`). | `ACT-05`, `ACT-06` / `TB-06` | estado “atualização indisponível”, conferência de hash publicado e, em N2, metadados assinados, monotonicidade, expiração e rollback (`UPD-02`, `UPD-04`–`UPD-06`). | `RA-22`: controles completos de freeze/mix-and-match e revogação são N2 e não existem como prova local neste documento. | `OD-22` / D5: não vender N1 como distribuição estável; qualquer pacote sem hash verificável deve ser recusado. |

## 5. Registro de riscos residuais e decisão do proprietário

Esta tabela consolida os riscos `RA-*` que aparecem nas ameaças. O registro distingue a decisão operacional do plano de uma aprovação explícita do proprietário.

| ID | Risco residual | Tratamento mínimo | Estado da decisão |
|---|---|---|---|
| `RA-01` | Identidade de perfil pode ser confirmada incorretamente pelo usuário. | confirmação explícita, `DESCONHECIDA` sem confirmação e roteiro manual. | `OD-01`: default D3 registrado; aceite explícito pendente. |
| `RA-02` | Mudança na forma de identificação do processo pode tornar a inspeção inconclusiva. | bloquear operação mutável e atualizar VIA/QUI após mudança de versão. | `OD-02`: default D4 aplicado; aceite operacional pendente. |
| `RA-03` | Malware com os mesmos privilégios do usuário pode agir como ele. | Windows/EDR do ambiente, menor privilégio e sem elevação pelo produto. | `OD-03`: limitação aceita pelo escopo N1; owner sign-off final pendente. |
| `RA-04` | Corrida entre validação e commit pode exigir abortamento. | locks, rechecagem e journal; nunca apagar/forçar. | `OD-04`: decisão de falha fechada; não é exceção para prosseguir. |
| `RA-05` | Backup não recupera dados já comprometidos ou chave inacessível. | autenticação integral, DPAPI CurrentUser e manual sobre limites. | `OD-05`: D3; modo portátil condicionado a E3/N2. |
| `RA-06` | Processo externo ou semântica nova do Windows pode impedir exclusão mútua absoluta. | detectar, abortar, preservar original e relatar. | `OD-06`: D4; risco residual explícito do plano, sem promessa absoluta. |
| `RA-07` | N2 não prova cadeia de distribuição sem endpoint/certificado reais. | não publicar; manter o pacote como N1 não público até fechar N2. | `OD-07`: D5 bloqueia a promoção. |
| `RA-08` | Falha física simultânea pode destruir original e journal. | backup independente e procedimento de recuperação externa. | `OD-08`: D6; procedimento ainda precisa de aceite manual. |
| `RA-09` | Auditoria local pode ser apagada pelo usuário/admin. | retenção/rotação documentadas e evidência por commit/hash. | `OD-09`: N1 local; não há auditoria remota no escopo. |
| `RA-10` | Ferramenta de execução comprometida pode falsificar resultado. | hash, commit limpo e revisão independente QA-08. | `OD-10`: nenhum gate por narrativa; revisão independente obrigatória. |
| `RA-11` | Componente externo pode registrar credenciais antes do gerenciador. | nunca solicitar ou registrar segredo; parar o roteiro e sanitizar saída. | `OD-11`: D3; o proprietário não entrega credenciais ao agente. |
| `RA-12` | Administrador/malware do mesmo usuário pode acessar dados em uso. | ACL, DPAPI CurrentUser e minimização; não prometer proteção contra admin. | `OD-12`: limitação N1; aceite final pendente. |
| `RA-13` | Claude pode compartilhar recurso fora do controle do gerenciador. | matriz por versão/recurso; marcar não testado e bloquear quando necessário. | `OD-13`: uso real somente após G4. |
| `RA-14` | Políticas de backup/OS podem ampliar leitura fora da aplicação. | inspeção de ACL e documentação da limitação. | `OD-14`: D2; sem promessa contra administrador. |
| `RA-15` | Processo não cooperativo pode impedir progresso indefinidamente. | timeout, cancelamento, estado claro e pedido cooperativo. | `OD-15`: D4; risco aceito como limite testável, não como sucesso. |
| `RA-16` | Corrupção ou disco cheio pode manter indisponibilidade. | rollback, original intacto, limpeza e instrução manual. | `OD-16`: integridade tem prioridade. |
| `RA-17` | Consumo de recursos pelo OS pode ocorrer antes da proteção. | limites antecipados, streaming e volume de teste. | `OD-17`: falha limpa; números só após medição. |
| `RA-18` | Atualização/callback do Claude pode mudar sem controle do produto. | detectar, avisar, revalidar e não afirmar retomada. | `OD-18`: N1 não controla o atualizador externo. |
| `RA-19` | Política local pode alterar comportamento de execução. | ADR, parser estático e bloqueio de release quando houver bypass inesperado. | `OD-19`: D6; nenhuma autorização implícita para elevação. |
| `RA-20` | Dependência externa pode ter vulnerabilidade fora da validação local. | versões fixadas, inventário e revisão de cadeia. | `OD-20`: risco residual; SUP-02/SUP-03 ainda precisam de evidência. |
| `RA-21` | Origem de distribuição comprometida não é resolvida sem N2. | não publicar, não executar pacote sem hash/assinatura aplicável. | `OD-21`: D5; promoção bloqueada. |
| `RA-22` | Freeze, mix-and-match e revogação completas são N2. | manter atualização indisponível em N1 e exigir ADR/assinatura em N2. | `OD-22`: D5; não é risco aceito para release público. |

## 6. Matriz de cobertura do SEG-01

| Cenário obrigatório do plano | Ameaças que cobrem o cenário | Requisitos ligados | Evidência necessária para fechar o controle | Estado atual |
|---|---|---|---|---|
| Mesmo usuário | `S-01`, `S-02`, `T-01`, `I-03`, `D-01`, `E-02` | `NUC-01`, `NUC-02`, `NUC-04`, `NUC-05`, `NUC-08`, `LOG-04` | testes de comportamento na raiz isolada, rechecagem e roteiro de identidade | não verificado neste documento |
| Outro usuário | `S-03`, `I-04`, `E-01` | `QUI-05`, `SEG-04`, `INS-01`–`INS-04` | inspeção de ACL/process owner e execução sem elevação | não verificado neste documento |
| Arquivo malicioso | `T-02`, `T-03`, `D-03`, `I-02`, `E-02` | `BKP-02`–`BKP-06`, `RST-01`–`RST-03`, `RST-07`, `SEG-03` | negativos de autenticação, traversal, reparse, limites e disco cheio | não verificado neste documento |
| Rede hostil | `T-04`, `I-01`, `E-03`, `E-04` | `UPD-01`, `UPD-02`, `UPD-05`, `SUP-02`, `SEG-02` | teste de falha/rede adulterada e verificação de hash/assinatura | não verificado neste documento |
| Atualização comprometida | `T-04`, `D-04`, `E-03`, `E-04` | `UPC-01`–`UPC-04`, `UPD-01`–`UPD-06`, `SUP-02` | metadado/pacote de teste rejeitado e política documentada | N1 limitado; N2 externo |
| Corrida | `T-01`, `T-03`, `D-01`, `T-05` | `QUI-03`, `NUC-05`, `NUC-06`, `RST-06` | fantoche concorrente entre inspeção e commit; original intacto | não verificado neste documento |
| Crash/interrupção | `T-05`, `R-01`, `D-02` | `NUC-06`, `BKP-11`, `RST-04`, `RST-07`, `INS-03` | injeção de falha em cada transição e retomada idempotente | não verificado neste documento |

## 7. Decisões do proprietário usadas pelo modelo

As decisões abaixo são as decisões D1–D6 registradas no planejamento e em `planning/DECISIONS.md`. Foram usadas como defaults para elaborar o threat model; nenhuma linha abaixo deve ser lida como assinatura final do proprietário.

| ID | Decisão aplicada | Efeito no threat model | Limite |
|---|---|---|---|
| `OD-01` / D1 | N1 primeiro; N2 somente após N1 | controles de uso próprio podem ser priorizados | não autoriza release público |
| `OD-02` / D2 | Windows 11 atual com raiz de teste isolada | fronteiras locais e ACL são avaliadas neste ambiente | VM, ARM64 e Windows 10 ficam para N2 |
| `OD-03` / D3 | proprietário executa login/identidade; agente nunca vê credenciais | ameaças a segredo são tratadas por não acesso e sanitização | não há teste automatizado com credencial |
| `OD-04` / D4 | só instâncias de teste abertas pelo agente podem receber pedido de fechamento; nunca forçar | processo do proprietário fica fora do raio de ação | processo externo não cooperativo permanece risco residual |
| `OD-05` / D5 | sem compra, publicação, certificado real ou endpoint real | update público não pode ser declarado confiável em N1 | UPD/INS de N2 continuam bloqueados |
| `OD-06` / D6 | PowerShell mantido até N1; migração depende de ADR medida | controles devem ser implementáveis sem reescrita estética | não autoriza enfraquecer controles por causa da stack |

## 8. Critérios de decisão e limitações

1. Um controle só pode ser marcado `VERIFIED` quando a evidência do requisito correspondente tiver `tree_clean=true`, commit válido, hash conferido, `failed=0` e `skipped=0`, conforme o goal V3.
2. Este documento não promove nenhum requisito a `VERIFIED`, não substitui teste, não substitui a revisão independente `QA-08` e não fecha `SEG-05`.
3. `SEG-01` exige que cada ameaça esteja ligada a requisito ou risco aceito; a coluna de controle liga cada ameaça aos IDs do plano e as tabelas de riscos/decisões tornam explícito quando há somente limitação ou aceite pendente.
4. O risco central não eliminável no N1 é a concorrência com aplicativo externo não cooperativo. O limite testável é: detectar quando possível, recusar ou abortar em estado desconhecido, preservar o original, limpar staging e registrar o motivo (`QUI-03`, `QUI-08`, `RST-06`).
5. A ausência de evidência de credencial é deliberada: o modelo não pede, lê ou registra credenciais. Roteiros manuais devem ser executados pelo proprietário sem entregar segredo ao agente.
6. A ausência de certificado, endpoint, VM limpa, ARM64 e eventos reais de atualização não é tratada como sucesso; são dependências externas do N2 ou limitações explicitamente registradas.

## 9. Parecer documental do SEG-01

**Resultado:** `DOCUMENTO_COMPLETO_COM_LIMITAÇÕES`.

**Cobertura estrutural entregue:** IDs atômicos (`S-*`, `T-*`, `R-*`, `I-*`, `D-*`, `E-*`), nove fronteiras de confiança, ativos e atores, fluxos, cenários obrigatórios do plano, requisito(s) ou risco por ameaça, risco residual por ameaça e decisão do proprietário por ameaça.

**Não afirmado:** execução de testes, eficácia de controles, isolamento real do Claude, aprovação jurídica, assinatura do proprietário, fechamento do SEG-05 ou prontidão de release. Essas conclusões dependem das evidências e gates definidos no planejamento V3.
