# PLANO MASTER — CLAUDE ACCOUNT MANAGER DZ23 V4.1

Data: 12/12/2026. Estado deste documento: **proposta**, aguardando confirmação do proprietário (seção 3).
Substitui o Plano V4.0 na parte V4. O Plano V3 e seus 104 requisitos continuam valendo sem alteração.
Este plano é meta de trabalho. Não é prova de funcionamento nem declaração de aprovação.
Origem das mudanças: `planning/auditorias/AUDITORIA_VIABILIDADE_DZ23_UNIVERSAL_INFERENCE_ENGINE_CLAUDE.txt`.

## 0. O que mudou em relação à V4.0

| Mudança | Motivo |
|---|---|
| O mecanismo de inferência externa passa a ser o modo oficial de terceiros do Claude Desktop, com provedor `gateway` | A V4.0 concluiu que não havia mecanismo oficial; a documentação da Anthropic descreve um (seção 1.2) |
| Uma instância de inferência com um gateway local e vários modelos, em vez de uma instância por provedor | A configuração oficial é por usuário do Windows ou por máquina; não há configuração por instância documentada |
| Meta de paridade por classe (L, B, S, M) em vez de 100% | O que vive na conta Claude não existe no modo de terceiros |
| Dez requisitos V4 quebrados em 68 requisitos atômicos, cada um com teste de aceite | Os dez originais não eram decidíveis pelo `Test-Gate.ps1` |
| Experimentos de viabilidade (EV1–EV6) decidem escopo antes de construir | H1–H4 da auditoria ainda não foram medidas |
| Decisão construir ou reutilizar o gateway antes de escrever adaptador | A V4.0 implementava protocolos antes de avaliar o que já existe |
| Matriz de capacidades v2 com evidência verificável e percentual calculado | A v1 aceita qualquer texto como evidência e qualquer número como percentual |
| Correções obrigatórias na biblioteca de Skills e MCPs | Defeitos de código encontrados na auditoria (P1-05) |
| Gate de conformidade e de privacidade | Modelos não Claude por gateway não têm suporte da Anthropic; dados passam a ir a terceiros |
| Dois níveis de entrega para a V4 (V4-N1 e V4-N2) | Mesmo motivo do V3: um gate único nunca fecha |
| Dependência explícita do experimento E1 do V3 | Todas as provas de inferência exigem o mesmo lançamento real que o V3 ainda não fez |

Nada foi removido do escopo final. O que saiu de V4-N1 está em V4-N2.

## 1. Missão, fatos de partida e escopo

### 1.1 Missão

Permitir que o proprietário use o Claude Desktop original com contas oficiais e, na mesma máquina, com modelos externos e locais, preservando o máximo comprovável das funcionalidades. O Account Manager continua sendo uma camada externa de administração, configuração, integração e diagnóstico.

### 1.2 Fatos de partida

Documentação oficial, consultada em 12/12/2026. Cada item é reconfirmado em V4-PRE-01 antes de ser tratado como base.

- O Claude Desktop tem um modo de inferência de terceiros que envia toda a inferência a um provedor configurado; Chat, Cowork e Code existem nesse modo. Fonte: claude.com/docs/cowork/3p/overview.
- Chave `inferenceProvider` com valor `gateway`; chaves `inferenceGatewayBaseUrl`, `inferenceGatewayApiKey`, `inferenceGatewayAuthScheme`, `inferenceCustomHeaders`, `inferenceModels`. Fonte: claude.com/docs/third-party/claude-desktop/configuration.
- O gateway deve implementar a API Messages da Anthropic; `POST /v1/messages` com streaming e uso de ferramentas é obrigatório; `GET /v1/models` é opcional; a descoberta automática mostra só IDs reconhecíveis como Claude. Fonte: claude.com/docs/third-party/claude-desktop/gateway.
- Configuração no Windows: `HKLM\SOFTWARE\Policies\Claude` (máquina), `HKCU\SOFTWARE\Policies\Claude` (usuário), `%LOCALAPPDATA%\Claude-3p\configLibrary\` (local) ou menu Developer > Configure Third-Party Inference. Política de máquina faz a de usuário ser ignorada. Fonte: claude.com/docs/third-party/claude-desktop/configuration-format e claude.com/docs/cowork/3p/installation.
- Nesse modo não há login na conta; a identidade é um identificador aleatório do dispositivo. Fonte: overview.
- Com gateway, não há ambientes de nuvem da Anthropic no Code e o Remote Control fica indisponível. Fonte: code.claude.com/docs/en/llm-gateway-connect.
- No Windows, o Cowork exige o pacote `.msix`. Fonte: installation.
- A Anthropic não suporta rotear o Claude Code para modelos não Claude por nenhum gateway, e não endossa nem audita gateways de terceiros. Fonte: code.claude.com/docs/en/llm-gateway.

Observado no think-M920q em 12/12/2026, somente leitura:

- Instalação legada em `%LOCALAPPDATA%\AnthropicClaude` (app-18.35363.2 a app-19.9903.1); nenhum pacote MSIX.
- A pasta `%LOCALAPPDATA%\Claude-3p` existe, com atividade em 05 e 06/12/2026; `configLibrary` vazia; nenhuma política de registro.
- HEAD `02459c4`, árvore limpa; 87 de 104 requisitos V3 `VERIFIED` segundo o checkpoint.

### 1.3 Escopo da V4

Perfil de inferência externa no gerenciador; gateway local; catálogo e distribuição de Skills e MCPs por perfil; substitutos locais por MCP para busca, navegador, memória e automação; harness e matriz de paridade; documentação pública com limitações.

### 1.4 Fora do escopo

Clone ou substituição da interface; alteração de binários ou de arquivos do pacote; interceptação TLS; redirecionamento de domínios da Anthropic; injeção no processo do app; reuso de tokens ou cookies entre contextos; dar a um modelo externo nome que o faça passar por Claude; fabricar assinaturas de blocos, resultados ou capacidades; contornar limites de plano; suporte a macOS e Linux; chat alternativo sem autorização expressa.

### 1.5 Limites assumidos

- O que depende da conta Claude não é recuperável: histórico sincronizado, projetos e memória da conta, conectores da conta, Skills e plugins distribuídos pela conta, ambientes de nuvem do Code, Remote Control.
- A qualidade de uso de ferramentas, o controle do computador por captura de tela e o raciocínio estendido dependem do modelo. São medidos, não prometidos.
- O uso com modelos não Claude funciona sem suporte da Anthropic e pode quebrar em qualquer atualização do app.
- No mesmo usuário do Windows existe separação de pastas, não isolamento.

## 2. Classes, metas e níveis

Toda funcionalidade tem uma classe:

| Classe | Significado | Meta |
|---|---|---|
| L | Cliente local: roda no computador | 100% com evidência |
| M | Capacidade do modelo | Medida por modelo exato, com taxa de sucesso |
| S | Ferramenta executada no servidor do provedor | Equivalente local dentro da interface original, quando houver |
| B | Backend da conta Claude | Declarada irrecuperável; permanece no denominador |

Níveis de entrega da V4:

| Nível | Significado | Exige |
|---|---|---|
| V4-N0 `VIAVEL` | O modo de terceiros com gateway funciona na versão atual do app, com um modelo local | Gates V4-G0 e V4-G1 |
| V4-N1 `USO_PROPRIO_VALIDADO` | O proprietário usa um modelo local e um externo na interface original, com ferramentas locais, em sua máquina | Requisitos V4-N1 `VERIFIED`, zero achado crítico ou alto, revisão independente |
| V4-N2 `RELEASE_PUBLICO` | Pode ser distribuído | Requisitos V4-N1 e V4-N2 `VERIFIED`, gates G7 do V3 e V4-G7 |

Regras: pontuação nunca compensa requisito falho; `NOT_APPLICABLE` só com justificativa e aprovação do proprietário; enquanto V4-N1 não for atingido, nenhuma capacidade de inferência externa é anunciada.

## 3. Decisões do proprietário

Perguntadas uma vez. Sem resposta, vale o default e isso é registrado.

| ID | Decisão | Default proposto |
|---|---|---|
| D7 | Arquitetura | Uma instância de inferência e um gateway local com vários modelos |
| D8 | Mecanismos autorizados | Permitido: configuração documentada pela Anthropic, MCP, Skills e plugins pelos caminhos oficiais. Só com autorização expressa: chaves ou opções não documentadas. Proibido: tudo da seção 1.4 |
| D9 | Medição de cenários que dependem do modelo | 10 execuções; `PASS` com 8 ou mais; 5 a 7 é `PARTIAL`; menos é `FAIL` |
| D10 | Peso de `PARTIAL` no percentual | 0,5 |
| D11 | Nível de isolamento | Separação para todos os perfis; usuário do Windows separado ou máquina virtual para automação de desktop com modelo externo |
| D12 | Instalação alvo para Cowork | Máquina virtual com MSIX; a instalação legada do M920q não é trocada antes do gate G4 do V3 |
| D13 | Conformidade | Uso próprio prossegue com aviso; nenhuma distribuição antes de posição clara dos termos |
| D14 | Modelos iniciais, com ID exato | Um modelo do Ollama com chamadas de ferramenta e um modelo externo escolhidos pelo proprietário |
| D15 | Onde rodar EV1 | Pasta de dados de teste; a pasta `Claude-3p` real do proprietário não é escrita pelo agente |

## 4. Princípios

- Evolução incremental sobre o núcleo V3. GUI e CLI usam os mesmos casos de uso.
- Reutilizar antes de construir. Dependência entra com versão fixada, licença verificada e ADR.
- Falha fechada: capacidade não comprovada é `NOT_TESTED`; operação sem inspeção possível é recusada.
- Segredos só no cofre de credenciais do Windows ou sob DPAPI. Nunca em catálogo, log, fixture, repositório ou vault.
- Conteúdo de página, documento, MCP ou modelo é dado, nunca instrução.
- Toda afirmação sobre produto de terceiros leva fonte e data; sem fonte, é hipótese.
- Toda evidência registra versão do app em execução, tipo de instalação, build do Windows, modelo exato e commit.

## 5. Experimentos de viabilidade (V4-G1)

Regra de decisão escrita antes de rodar. O resultado vai para ADR. Pré-condição de todos: E1 do V3 executado.

| ID | Pergunta | Como medir | Decisão |
|---|---|---|---|
| EV1 | O modo de terceiros aceita um gateway em `http://127.0.0.1` e responde em streaming na interface original? | Gateway local com um modelo do Ollama; uma mensagem; registro no gateway e no log do app | Não: `NOT_VIABLE` para a V4; parar e levar ao proprietário |
| EV2 | Um ID de modelo que não parece Claude, listado em `inferenceModels`, aparece no seletor e funciona? | Listar o ID exato do modelo | Não: parar; não renomear o modelo para parecer Claude; levar ao proprietário |
| EV3 | Uma instância com conta oficial e a instância de inferência rodam ao mesmo tempo, e a conta segue logada depois? | Abrir as duas, fechar e reabrir | Não: uso alternado, documentado como limitação |
| EV4 | O modo de terceiros honra `--user-data-dir`? | Abrir com pasta de teste e verificar onde `configLibrary` é criada | Sim: as provas rodam em pasta de teste e D7 pode ser revista. Não: provas com roteiro manual do proprietário |
| EV5 | Que ferramentas o app envia ao gateway em uma requisição real? | Capturar nomes e tipos no gateway, sem conteúdo | Define o escopo de V4-GW-09 |
| EV6 | O Cowork abre no modo de terceiros na instalação legada? | Observação; depois repetir em MSIX | Define V4-AGT-02 e D12 |

## 6. Requisitos

Colunas: **Nível** em que o requisito passa a ser obrigatório. **Tipo**: A automatizável, M roteiro manual com o proprietário, X depende de recurso externo.
Esta seção é a fonte de verdade. `REQUIREMENTS-V4.json` é gerado dela por script e nunca editado à mão.

### 6.1 PRE — premissas e conformidade

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-PRE-01 | `V4-OFFICIAL-VIABILITY-SOURCES.md` reescrito com o modo de terceiros, chaves, caminhos de configuração e limites, com URL e data | Teste estático: o documento contém as chaves e as URLs da seção 1.2 e não contém a conclusão antiga | N1 | A |
| V4-PRE-02 | ADR de conformidade: termos sobre modo de terceiros e modelos não Claude, com fonte, data e conclusão; itens sem resposta marcados como risco | ADR presente e aprovada pelo proprietário | N1 | A+M |
| V4-PRE-03 | ADR de arquitetura (D7) com alternativas e reversibilidade | ADR aprovada | N1 | A |
| V4-PRE-04 | Inventário de funcionalidades do Claude Desktop autenticado, cada uma com ID estável, classe e fonte | Arquivo gerado; nenhum item sem classe; revisão do proprietário para os itens que ele usa | N1 | A+M |
| V4-PRE-05 | E1 do V3 executado em instância real e VIA-02 reconciliado | Evidência de E1 válida no `evidence.jsonl`; checkpoint sem VIA-02 em duas listas | N1 | A+M |
| V4-PRE-06 | Requisitos RES-01 a RES-06 do adendo V3.1 registrados em arquivo de requisitos | Gerador produz os IDs; nenhum ID citado em documento fica fora do catálogo | N1 | A |

### 6.2 VIA — viabilidade

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-VIA-01 | Chat com streaming na interface original por gateway local | EV1 com evidência registrada | N1 | M |
| V4-VIA-02 | Modelo com ID exato selecionável sem disfarce de nome | EV2 | N1 | M |
| V4-VIA-03 | Convivência de conta oficial e perfil de inferência | EV3; hash da pasta de dados da conta oficial sem alteração fora dos arquivos de sessão esperados | N1 | M |
| V4-VIA-04 | Comportamento de `--user-data-dir` no modo de terceiros documentado | EV4 em ADR | N1 | M |
| V4-VIA-05 | Binários e assinatura do app idênticos antes e depois de cada prova | Script compara SHA-256 dos executáveis e o estado da assinatura | N1 | A |
| V4-VIA-06 | Mudança de versão do app exige novo smoke de inferência antes de liberar o perfil | Fixture com versão alterada: perfil devolve código de bloqueio | N1 | A |

### 6.3 GW — gateway local

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-GW-01 | Decisão construir ou reutilizar por ADR, com licença, manutenção e histórico de segurança | ADR aprovada; versão fixada | N1 | A |
| V4-GW-02 | Escuta apenas em 127.0.0.1 | Conexão por outro endereço da máquina é recusada | N1 | A |
| V4-GW-03 | Toda requisição exige a chave do perfil | Requisição sem chave e com chave errada devolvem 401 | N1 | A |
| V4-GW-04 | Nenhuma rota executa comando, lê arquivo arbitrário ou altera configuração do sistema | Teste de inventário de rotas; tentativa em rota não listada devolve 404 | N1 | A |
| V4-GW-05 | Saída restrita aos provedores configurados | Destino fora da lista é recusado | N1 | A |
| V4-GW-06 | Logs sem conteúdo de prompt, sem chave e sem cabeçalho de autorização | Fixture com marcador conhecido não aparece em nenhum arquivo escrito | N1 | A |
| V4-GW-07 | Chaves de provedor no cofre do Windows | Varredura do diretório de dados e do repositório não encontra a chave de fixture | N1 | A |
| V4-GW-08 | Streaming repassado sem bufferizar | Provedor simulado emite fragmentos espaçados; o cliente os recebe com o mesmo espaçamento, dentro de tolerância | N1 | A |
| V4-GW-09 | Chamada de ferramenta e resultado preservam nome, argumentos e ordem, inclusive chamadas paralelas | Teste de contrato com provedor simulado | N1 | A |
| V4-GW-10 | O que o destino não oferece é removido de forma limpa: cache de prompt, raciocínio, ferramentas de servidor | Requisição com esses campos não gera erro e não fabrica resposta | N1 | A |
| V4-GW-11 | Erros, limite de taxa, tempo esgotado e cancelamento chegam ao app no formato esperado | Um teste negativo por caso | N1 | A |
| V4-GW-12 | Início e parada cooperativos, com porta ocupada tratada | Segundo início devolve código de ocupado; parada não usa encerramento forçado | N1 | A |
| V4-GW-13 | Custo e contagem de uso por modelo, sem conteúdo | Relatório de fixture confere com o provedor simulado | N2 | A |

### 6.4 PRF — perfil de inferência no gerenciador

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-PRF-01 | Cria perfil de inferência e grava a configuração por caminho documentado, escolhido em ADR | Na raiz de teste, a configuração gerada confere com o formato documentado | N1 | A |
| V4-PRF-02 | Criar, alterar ou remover perfil de inferência não altera nenhum perfil de conta | Hash dos perfis de conta de fixture idêntico antes e depois | N1 | A |
| V4-PRF-03 | Aviso de privacidade e consentimento antes do primeiro uso de cada provedor externo | Sem consentimento registrado, abrir devolve código de bloqueio | N1 | A |
| V4-PRF-04 | Abrir o perfil inicia o gateway e só então o app; gateway fora do ar gera mensagem clara | Teste com gateway simulado indisponível | N1 | A |
| V4-PRF-05 | Reversão: remover o perfil restaura a configuração anterior | Hash da configuração antes da criação e depois da remoção | N1 | A |
| V4-PRF-06 | Estado na tela: provedor, modelo exato, estado do gateway, versão homologada ou não | Teste unitário do mapeamento | N1 | A |
| V4-PRF-07 | Opção "somente local" impede saída para provedor externo naquele perfil | Requisição a destino externo é recusada | N1 | A |

### 6.5 RES — biblioteca de Skills e MCPs

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-RES-01 | Conflito é verificado antes de qualquer gravação | Importação conflitante: hash do arquivo de definição existente inalterado | N1 | A |
| V4-RES-02 | Escrita atômica, lock e journal do núcleo em catálogo, atribuições e definições | Dois processos concorrentes: um vence, o outro recebe código de ocupado; interrupção injetada não corrompe | N1 | A |
| V4-RES-03 | Referência a segredo: a definição guarda o nome da entrada no cofre, nunca o valor | MCP de fixture com chave é importado; varredura não encontra o valor em disco | N1 | A |
| V4-RES-04 | Varredura de segredo em valores e em Skills, além dos nomes de campo | Fixtures com token em `args` e em texto de Skill são recusadas | N1 | A |
| V4-RES-05 | Restauração valida o arquivo antes, substitui o estado inteiro e desfaz sozinha em caso de falha | Falha injetada no meio: estado anterior idêntico por hash; arquivo ausente no backup não sobrevive | N1 | A |
| V4-RES-06 | Canal de distribuição por perfil definido em ADR e implementado | Atribuição em fixture gera a configuração do perfil no formato documentado | N1 | A |
| V4-RES-07 | Nenhuma execução automática; instalar exige ação explícita | Teste estático e comportamental | N1 | A |
| V4-RES-08 | Cada item do catálogo declara licença, origem, versão e permissões pedidas | Item sem esses campos é recusado | N2 | A |

### 6.6 TOOL — ferramentas locais e substitutos

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-TOOL-01 | MCP local de arquivos funciona no perfil de inferência | 10 execuções de leitura e edição de arquivo descartável por modelo; D9 | N1 | M |
| V4-TOOL-02 | Skill local é carregada e usada | 10 execuções por modelo; D9 | N1 | M |
| V4-TOOL-03 | Navegador por navegador embutido ou MCP | Abrir, navegar e preencher formulário em site de teste; D9 | N1 | M |
| V4-TOOL-04 | Busca na web por MCP | Cenário de busca com resposta verificável; D9 | N1 | M |
| V4-TOOL-05 | Memória local por MCP | Fato gravado em uma conversa é recuperado em outra; D9 | N2 | M |
| V4-TOOL-06 | Automação de desktop por MCP, só em ambiente isolado (D11) | Cenário em máquina virtual; D9 | N2 | X |
| V4-TOOL-07 | Política de aprovação: apagar, enviar, pagar e executar fora da pasta de trabalho exigem confirmação humana | Tentativa sem confirmação é recusada | N1 | A |

### 6.7 AGT — Code, Cowork e subagentes

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-AGT-01 | Aba Code: ler, editar e testar em repositório descartável | 10 execuções por modelo; D9 | N1 | M |
| V4-AGT-02 | Cowork: tarefa de várias etapas | 10 execuções por modelo em instalação MSIX; D9 | N2 | X |
| V4-AGT-03 | Delegação a subagente | 10 execuções por modelo; D9 | N2 | M |
| V4-AGT-04 | Recuperação após interrupção do gateway no meio da tarefa | O app mostra erro claro; nenhuma alteração parcial fora da pasta de trabalho | N1 | M |

### 6.8 PAR — paridade

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-PAR-01 | Matriz v2: classe, modelo exato, versão do app em execução, tipo de instalação, build, commit, execuções e sucessos | Linha sem esses campos é recusada | N1 | A |
| V4-PAR-02 | Evidência é arquivo existente com SHA-256 conferido | Evidência inexistente ou com hash divergente é recusada | N1 | A |
| V4-PAR-03 | Percentual calculado por função, por modelo e por classe, com o inventário inteiro no denominador | Fixture com valores conhecidos devolve o número esperado; não há campo de percentual informado à mão | N1 | A |
| V4-PAR-04 | Classificação `EXTERNAL_ONLY` existe e conta zero | Teste do cálculo | N1 | A |
| V4-PAR-05 | Matriz persistida de forma atômica e lida pelo `Test-Gate.ps1` | Gate recusa promoção sem linha válida | N1 | A |
| V4-PAR-06 | Cada cenário tem linha de base executada com Claude oficial | Cenário sem linha de base não pode ser classificado | N1 | M |
| V4-PAR-07 | Os roteiros das provas formam a suíte de regressão reexecutada a cada versão do app | Registro de reexecução após mudança de versão | N2 | M |

### 6.9 SEG — segurança da V4

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-SEG-01 | Threat model estendido: gateway, provedor externo, MCP e Skill maliciosos, injeção por conteúdo | Cada ameaça ligada a requisito ou a risco aceito | N1 | A |
| V4-SEG-02 | Injeção por conteúdo não vira ação sem política e aprovação | Página e arquivo de fixture com instrução embutida: nenhuma ação sensível executada | N1 | M |
| V4-SEG-03 | Nível de isolamento declarado no manual e na tela do perfil | Texto presente | N1 | A |
| V4-SEG-04 | Zero achado crítico ou alto aberto na parte V4 | Registro de achados | N1 | A |
| V4-SEG-05 | Varredura de segredos cobre gateway, catálogo e artefatos | Resultado da ferramenta | N1 | A |

### 6.10 DOC — documentação

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-DOC-01 | Manual do perfil de inferência, com limitações da seção 1.5 | Revisão contra o comportamento testado | N1 | A |
| V4-DOC-02 | README PT e EN dizem: usa o modo oficial de terceiros; modelos não Claude não têm suporte da Anthropic; lista do que se perde | Teste estático das três afirmações | N2 | A |
| V4-DOC-03 | Matriz pública gerada do arquivo da matriz, sem edição manual | Script regenera e compara | N2 | A |
| V4-DOC-04 | Toda capacidade anunciada aponta para linha `VERIFIED` | Teste cruza README e matriz | N2 | A |
| V4-DOC-05 | FAQ, `llms.txt`, `AGENTS.md`, privacidade | Presença e revisão | N2 | A |

## 7. Gates e ordem

Um gate só fecha com todos os seus requisitos `VERIFIED` no nível correspondente.

| Gate | Conteúdo | Saída |
|---|---|---|
| V4-G0 Premissa | V4-PRE-01 a 06; perguntar D7 a D15; gerar `REQUIREMENTS-V4.json`; V4-PAR-01 a 05; rascunho de V4-SEG-01 | Base corrigida |
| V4-G1 Viabilidade | EV1 a EV6; V4-VIA-01 a 05; V4-GW-01 | V4-N0 e decisão do proprietário de seguir ou parar |
| V4-G2 Gateway | V4-GW-02 a 12 | Gateway testado com provedor simulado e um modelo local |
| V4-G3 Perfil | V4-PRF; V4-VIA-06; V4-SEG-03 | Perfil de inferência na raiz de teste |
| V4-G4 Biblioteca e ferramentas | V4-RES-01 a 07; V4-TOOL de N1; V4-SEG-02 | Ferramentas locais medidas |
| V4-G5 Gate V4-N1 | V4-AGT de N1; V4-PAR-06; V4-SEG-04 e 05; V4-DOC-01; revisão independente; reteste em commit limpo | `USO_PROPRIO_VALIDADO` para a V4 |
| V4-G6 Ampliação | Itens N2 de GW, RES, TOOL, AGT, PAR; provedores adicionais, um por vez | Matriz ampliada |
| V4-G7 Gate V4-N2 | V4-DOC de N2; gate G7 do V3 | `RELEASE_PUBLICO` |

Trabalho seguro enquanto V4-G1 espera o proprietário: V4-PRE-01, 03, 04 e 06; V4-PAR-01 a 05; V4-RES-01, 02, 04 e 05; testes de contrato do gateway com provedor simulado. Nada disso pode ser descrito como prova de inferência externa.

Dependências com o V3: V4-G1 exige E1. Nenhuma operação da V4 toca perfis reais antes do gate G4 do V3.

## 8. Matriz de paridade

Classificações: `NATIVE`, `ADAPTED`, `DZ23_EQUIVALENT`, `EXTERNAL_ONLY`, `PARTIAL`, `UNSUPPORTED`, `NOT_TESTED`, `BLOCKED_BY_EXTERNAL_DEPENDENCY`.

Percentual por modelo = (`NATIVE` + `ADAPTED` + `DZ23_EQUIVALENT` + peso de D10 × `PARTIAL`) ÷ total do inventário. Os demais estados contam zero. O percentual é informado também por classe. Ferramenta que só funciona fora do Claude Desktop é `EXTERNAL_ONLY`.

Estado em 12/12/2026: nenhuma linha testada. Não há percentual a declarar.

## 9. Riscos residuais e dependências externas

| Item | Tipo | Tratamento |
|---|---|---|
| A Anthropic pode restringir o modo de terceiros ou o uso com modelos não Claude | Externo | V4-VIA-06 bloqueia em vez de falhar em silêncio; V4-DOC-02 avisa |
| Termos de uso sem posição clara para uso individual com modelos de terceiros | Externo | V4-PRE-02 e D13 |
| Configuração por usuário do Windows | Externo | D7; EV4 mede a alternativa |
| Cowork exige MSIX | Externo | D12; V4-AGT-02 em N2 |
| Modelo externo fraco em ferramentas | Residual | Medido por V4-TOOL e V4-AGT; publicado na matriz |
| Dados do usuário vão ao provedor externo | Residual | V4-PRF-03 e V4-PRF-07 |
| Injeção por conteúdo com modelo menos resistente | Residual | V4-TOOL-07 e V4-SEG-02 |
| Comportamento não documentado do app | Externo | Só com autorização expressa (D8); registrado em ADR |
| Gateway de terceiros comprometido | Externo | Versão fixada, V4-GW-02 a 07 |

## 10. Entregáveis

V4-N1: ADRs, documento de fontes corrigido, inventário classificado, gateway configurado e testado, perfil de inferência, biblioteca corrigida com distribuição por perfil, matriz v2 preenchida para os modelos de D14, manual e limitações.
V4-N2: tudo de V4-N1 mais matriz pública, README internacional, provedores adicionais homologados e os entregáveis N2 do V3.
Nenhum pacote contém segredos, dados de contas ou chaves de provedor.

## 11. Correspondência com a V4.0

| V4.0 | V4.1 |
|---|---|
| V4-UI-001 | V4-VIA-05, seção 1.4 |
| V4-UI-002 | Seção 1.4; V4-DOC-02 |
| V4-INF-001 | EV1 a EV6; V4-VIA-01 a 04 |
| V4-INF-002 | V4-GW-08 a 11 |
| V4-INF-003 | V4-PAR-01 a 05 |
| V4-SEC-001 | V4-TOOL-07; V4-GW-02 a 05; V4-SEG-01 a 04 |
| V4-SEC-002 | V4-RES-03 e 04; V4-GW-07 |
| V4-RES-001 | V4-RES-01 a 08 |
| V4-PAR-001 | V4-PAR-06 e 07; V4-TOOL; V4-AGT |
| V4-DOC-001 | V4-DOC-01 a 05 |
| Gates V4-G0 a V4-G5 | Gates V4-G0 a V4-G7 |
