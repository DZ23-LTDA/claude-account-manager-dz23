# PLANO MASTER — CLAUDE ACCOUNT MANAGER DZ23 V4.2

Data: 12/12/2026. Estado deste documento: **proposta**, aguardando aprovação do proprietário.
Substitui o Plano V4.1 na parte V4. O Plano V3, seus 104 requisitos e os adendos aprovados (V3.1 e GitHub/Release 10/10) continuam valendo sem alteração.
Este plano é meta de trabalho. Não é prova de funcionamento nem declaração de aprovação.
Documentos irmãos: `GOAL_MASTER_..._V4.2.md` (como executar), `CHANGELOG_V4.1_PARA_V4.2.md` (o que mudou e por quê), `MATRIZ_DECISOES_PROPRIETARIO_V4.2.md` (decisões pendentes).

## 0. O que mudou em relação à V4.1

| Mudança | Motivo |
|---|---|
| Objetivo reescrito: modelos externos **com todas as funcionalidades tecnicamente recuperáveis** de uma conta autenticada, na interface original | A V4.1 lia o objetivo como "usar modelos externos" |
| Preservação absoluta virou gate eliminatório próprio (seção 2) | Deve vetar qualquer resultado, em qualquer fase |
| D7 deixa de ser default: instância única só vira limitação após investigação e aprovação expressa | Não limitar a arquitetura antes de medir |
| Cowork, navegador, Computer Use, Code, MCP e Skills ganham prova de viabilidade no gate V4-G1 | Bloqueadores fundamentais precisam aparecer cedo |
| Classe B dividida em acesso ao serviço original e reprodução funcional autorizada | Depender da Anthropic na origem não torna a capacidade irrecuperável |
| Falha de EV1 ou EV2 dispara protocolo de diagnóstico antes de qualquer `NOT_VIABLE` | Uma falha inicial não prova inviabilidade |
| Medição separada: infraestrutura exige 100%; qualidade do modelo é comparada à linha de base | 80% não pode aprovar falha de segurança ou de protocolo |
| Matriz com dez dimensões e duas métricas publicadas em separado | Disponibilidade não é o mesmo que execução correta |
| Gateway com 13 controles adicionais | Lista da revisão independente |
| Biblioteca com proveniência, integridade, permissões, revogação e teste real de distribuição | Idem |
| Decisões classificadas em "default permitido" e "aprovação expressa" | Silêncio não aprova redução de escopo |
| ADR comparativa construir ou reutilizar inclui os repositórios DZ23, LiteLLM e OmniRoute | Reuso antes de construção |
| Política de CI diferencia requisitos automáticos, manuais e externos | O CI não executa teste manual de forma artificial |
| Estado `V4-N0 VIAVEL` incluído no controle de estados | Faltava no Goal V4.1 |
| Dez gates em vez de oito, na ordem da revisão | Arquitetura definitiva só depois das provas |

Nenhum requisito da V4.1 foi removido. Os IDs da V4.1 foram mantidos; os novos continuam a numeração de cada área.

## 1. Missão, métricas e fatos de partida

### 1.1 Missão

Permitir que o proprietário use o Claude Desktop original com contas oficiais e, na mesma máquina, com modelos externos e locais, **com todas as funcionalidades tecnicamente recuperáveis de uma conta Claude autenticada**, acionadas dentro da interface original. O DZ23 trabalha nos bastidores: administra, configura, integra e diagnostica.

A meta é a maior paridade funcional tecnicamente possível. Perdas evitáveis não são aceitas. Limitação só é declarada depois de investigada.

### 1.2 Duas métricas, sempre separadas

| Métrica | O que mede | Onde vale |
|---|---|---|
| Paridade funcional | Quanto da experiência da conta autenticada está disponível e funciona em inferência externa | Matriz (seção 8), por modelo exato |
| Qualidade do produto | Se o DZ23 cumpre seus requisitos com evidência | Gates do V3 e da V4 |

Um produto 10/10 em qualidade não implica 100% de paridade com serviços proprietários, e o inverso também não. Nenhum documento usa uma métrica para afirmar a outra.

### 1.3 Fatos de partida

Documentação oficial, consultada em 12/12/2026. Reconfirmada em V4-PRE-01 antes de servir de base.

- O Claude Desktop tem um modo de inferência de terceiros que envia toda a inferência a um provedor configurado; Chat, Cowork e Code existem nesse modo. Fonte: claude.com/docs/cowork/3p/overview.
- Chave `inferenceProvider` com valor `gateway`; chaves `inferenceGatewayBaseUrl`, `inferenceGatewayApiKey`, `inferenceGatewayAuthScheme`, `inferenceCustomHeaders`, `inferenceModels`. Fonte: claude.com/docs/third-party/claude-desktop/configuration.
- O gateway deve implementar a API Messages da Anthropic; `POST /v1/messages` com streaming e uso de ferramentas é obrigatório; `GET /v1/models` é opcional; a descoberta automática mostra só IDs reconhecíveis como Claude. Fonte: claude.com/docs/third-party/claude-desktop/gateway.
- Configuração no Windows: `HKLM\SOFTWARE\Policies\Claude`, `HKCU\SOFTWARE\Policies\Claude`, `%LOCALAPPDATA%\Claude-3p\configLibrary\` ou menu Developer > Configure Third-Party Inference. Política de máquina faz a de usuário ser ignorada. Fonte: claude.com/docs/third-party/claude-desktop/configuration-format e claude.com/docs/cowork/3p/installation.
- Nesse modo não há login na conta; a identidade é um identificador aleatório do dispositivo. Fonte: overview.
- Com gateway, não há ambientes de nuvem da Anthropic no Code e o Remote Control fica indisponível. Fonte: code.claude.com/docs/en/llm-gateway-connect.
- No Windows, o Cowork exige o pacote `.msix`. Fonte: installation.
- A Anthropic não suporta rotear o Claude Code para modelos não Claude por nenhum gateway, e não endossa nem audita gateways de terceiros. Fonte: code.claude.com/docs/en/llm-gateway.

Observado no think-M920q em 12/12/2026, somente leitura: instalação legada em `%LOCALAPPDATA%\AnthropicClaude`, sem MSIX; pasta `%LOCALAPPDATA%\Claude-3p` com atividade em 05 e 06/12/2026 e `configLibrary` vazia; nenhuma política de registro; 87 de 104 requisitos V3 `VERIFIED` segundo o checkpoint.

Ainda não investigado, e por isso **não tratado como limitação**: múltiplas instâncias de inferência; Computer Use, Claude no Chrome, memória e busca na web no modo de terceiros; aceitação de IDs de modelo não Claude; convivência simultânea com contas oficiais.

### 1.4 Escopo da V4

Perfis de inferência externa; gateway local; biblioteca central de Skills e MCPs com distribuição por perfil; equivalentes locais autorizados para capacidades ligadas à conta ou ao servidor; harness e matriz de paridade; documentação pública com limitações comprovadas.

### 1.5 Provedores

Prova mínima: um modelo local e um externo. Expansão prioritária, um por vez: DeepSeek, Qwen, Gemini, Ollama local, Ollama Cloud, OpenRouter, OpenAI, API da Anthropic. Demais candidatos da V4.0 permanecem como `NOT_TESTED`.

IDs exatos dos modelos são definidos na execução e registrados em toda evidência. Opções gratuitas ou de baixo custo têm prioridade. Nenhum custo é gerado sem autorização (D16). A arquitetura não fixa provedor em código.

### 1.6 Limites já comprovados por documentação

- No modo de terceiros não há login na conta. Dados que só existem nos servidores da Anthropic (histórico sincronizado, projetos e memória **da conta**, conectores **da conta**, itens distribuídos pela organização) não são acessados.
- Com gateway, ambientes de nuvem do Code e Remote Control não estão disponíveis.
- O uso com modelos não Claude não tem suporte da Anthropic.

Cada um desses limites trata do **acesso ao serviço original**. A capacidade funcional correspondente continua sendo investigada (seção 3).

## 2. Preservação absoluta — gate eliminatório

Valem em toda fase, para todo resultado. Uma violação reprova o gate em curso, qualquer que seja o restante.

| ID | Invariante | Verificação |
|---|---|---|
| PA-1 | A interface de uso é a do Claude Desktop original | Revisão; nenhuma janela de chat DZ23 |
| PA-2 | Binários e arquivos do pacote intactos | SHA-256 e estado da assinatura antes e depois de cada prova (V4-VIA-05) |
| PA-3 | Contas oficiais preservadas: sessões, dados e configuração | Hash das pastas de conta de fixture; roteiro manual para contas reais (V4-VIA-03, V4-SEG-07) |
| PA-4 | Nenhuma injeção de interface, código, DLL ou script no app | Teste estático e revisão |
| PA-5 | Nenhuma adulteração de assinatura digital | PA-2 |
| PA-6 | Nenhuma interceptação TLS, alteração de hosts, DNS ou proxy transparente para domínios da Anthropic | Teste estático; revisão do gateway |
| PA-7 | Nenhum contorno de autenticação; nenhum reuso de token ou cookie | Teste estático; revisão |
| PA-8 | Nenhuma interface alternativa de chat sem autorização expressa | D8 |
| PA-9 | Nenhum modelo externo com nome que o faça passar por Claude; nenhuma assinatura, resultado ou capacidade fabricada | Teste de contrato do gateway |

Fora do escopo, além do acima: contornar limites de plano; suporte a macOS e Linux nesta fase.

## 3. Classes, equivalência e níveis

### 3.1 Classes de funcionalidade

| Classe | Significado | Meta |
|---|---|---|
| L | Cliente local: roda no computador | 100% com evidência |
| M | Capacidade do modelo | Medida por modelo exato contra a linha de base Claude |
| S | Ferramenta executada no servidor do provedor | Equivalente autorizado dentro da interface original |
| B-função | Capacidade cuja implementação original depende da conta, reproduzível por meio autorizado | Equivalente autorizado dentro da interface original, investigado item a item |
| B-acesso | Acesso aos dados e serviços proprietários da conta | Não prometido; permanece no denominador |

Exemplos da divisão de B:

| Capacidade | B-acesso (serviço original) | B-função (reprodução autorizada) |
|---|---|---|
| Memória | Memória da conta | Memória persistente local por MCP |
| Projetos | Projetos sincronizados | Organização local de projetos |
| Conectores | Conectores da conta | Conectores MCP autorizados |
| Automações | Automações proprietárias | Tarefas agendadas e automações locais |
| Skills | Skills vinculadas à conta | Biblioteca local |

Para cada item de B-função a matriz registra três coisas em separado: equivalência funcional, integração dentro da interface original, e sincronização com a conta oficial (que é "não" por definição).

### 3.2 Regra de equivalência

Uma alternativa só conta para a paridade integral se for acionada dentro da experiência original do Claude Desktop. Ferramenta que só funciona em outro aplicativo é `EXTERNAL_ONLY` e conta zero.

### 3.3 Níveis de entrega da V4

| Nível | Significado | Exige |
|---|---|---|
| V4-N0 `VIAVEL` | Os bloqueadores fundamentais são conhecidos: inferência externa na interface original, convivência com contas, MCP e Skills, Cowork, navegador, Computer Use e Code têm resultado de prova registrado | Gates V4-G0 e V4-G1 |
| V4-N1 `USO_PROPRIO_VALIDADO` | O proprietário usa perfis de inferência com as funcionalidades recuperáveis, em sua máquina, com evidência | Requisitos V4-N1 `VERIFIED`, zero achado crítico ou alto, revisão independente |
| V4-N2 `RELEASE_PUBLICO` | Pode ser distribuído | Requisitos V4-N1 e V4-N2 `VERIFIED`, gate G7 do V3 e gate V4-G9 |

Regras: pontuação nunca compensa requisito falho. `NOT_APPLICABLE` só com justificativa escrita e aprovação expressa do proprietário. Um requisito obrigatório que se torne impossível por uma limitação aceita exige decisão formal registrada na matriz de decisões; sem ela, o requisito continua aberto e o gate não fecha. Nenhuma capacidade de inferência externa é anunciada antes de V4-N1.

## 4. Decisões do proprietário

A lista completa, com opções e consequências, está em `MATRIZ_DECISOES_PROPRIETARIO_V4.2.md`.

Dois tipos:

- **Default permitido**: decisão rotineira e reversível. Sem resposta, vale o default, e isso é registrado.
- **Aprovação expressa**: decisão que reduz escopo, aceita risco relevante, altera o objetivo funcional ou limita a arquitetura de forma definitiva. Sem resposta, **nada é assumido**: o requisito afetado permanece aberto e o trabalho segue nas fatias independentes.

| ID | Decisão | Tipo |
|---|---|---|
| D7 | Arquitetura de instâncias de inferência (única ou múltiplas) | Aprovação expressa, após EV4 e EV11 |
| D8 | Lista de mecanismos autorizados e uso de comportamento não documentado | Aprovação expressa |
| D9 | Limiares de equivalência para tarefas que dependem do modelo | Aprovação expressa |
| D10 | Peso de `PARTIAL` na pontuação ponderada | Default permitido |
| D11 | Nível de isolamento exigido | Aprovação expressa |
| D12 | Ambiente para Cowork com MSIX | Default permitido |
| D13 | Conformidade com os termos para uso próprio e para distribuição | Aprovação expressa |
| D14 | Modelos iniciais, com ID exato | Default permitido |
| D15 | Onde rodar as provas com instância real | Default permitido |
| D16 | Orçamento de custo com provedores | Aprovação expressa para qualquer valor acima de zero |
| D17 | Ambiente isolado (máquina virtual ou usuário do Windows) | Default permitido |
| D18 | Reuso dos repositórios DZ23 e de projetos de terceiros | Aprovação expressa, sobre a ADR comparativa |
| D19 | Aceite de cada limitação comprovada | Aprovação expressa, item a item |

## 5. Princípios

- Evolução incremental sobre o núcleo V3. GUI e CLI usam os mesmos casos de uso.
- Reutilizar antes de construir, sem incorporar dependência de forma indiscriminada: versão fixada, licença verificada, ADR.
- Falha fechada: capacidade não comprovada é `NOT_TESTED`; operação sem inspeção possível é recusada.
- Segredos só no cofre de credenciais do Windows ou sob DPAPI.
- Conteúdo de página, documento, MCP ou modelo é dado, nunca instrução.
- Toda afirmação sobre produto de terceiros leva fonte e data; sem fonte, é hipótese.
- Toda evidência registra versão do app em execução, tipo de instalação, build do Windows, modelo exato e commit.
- Limitação comprovada e funcionalidade não investigada são estados diferentes e nunca compartilham rótulo.
- Automação de navegador e de desktop roda em ambiente isolado, com mínimo privilégio e política de autorização.

## 6. Experimentos de viabilidade (gate V4-G1)

Regra de decisão escrita antes de rodar. Resultado em ADR. Pré-condições de todos: E1 do V3 executado; ambiente isolado preparado (V4-PRE-08); nenhuma instalação real do proprietário é substituída.

As provas não implementam a funcionalidade em produção. Servem para revelar cedo os bloqueadores.

| ID | Pergunta | Como medir | Se positivo | Se negativo |
|---|---|---|---|---|
| EV1 | O modo de terceiros aceita gateway local e responde em streaming na interface original? | Gateway local com um modelo do Ollama; uma mensagem; registros do gateway e do app | Segue | Protocolo 6.1; só depois decisão do proprietário |
| EV2 | Um ID de modelo real, não Claude, listado em `inferenceModels`, é aceito? | Listar o ID exato | Segue | Protocolo 6.1; nunca renomear o modelo para parecer Claude |
| EV3 | Conta oficial e perfil de inferência convivem, e a conta segue logada? | Abrir as duas, usar, fechar, reabrir | Convivência simultânea | Investigar alternância e usuários separados antes de registrar limitação |
| EV4 | O modo de terceiros honra diretórios de dados independentes? | Abrir com pasta de teste; verificar onde a configuração é criada; abrir duas | Múltiplas instâncias por diretório | EV11 |
| EV5 | Que ferramentas o app envia ao gateway? | Capturar nomes e tipos, sem conteúdo | Define V4-GW-10 | — |
| EV6 | MCP local e Skill local funcionam no perfil de inferência? | Um MCP de arquivos e uma Skill; cenário descartável | Segue | Protocolo 6.1 |
| EV7 | O Cowork funciona com inferência externa? | Em ambiente isolado com MSIX: inicialização, planejamento, tarefa de várias etapas, arquivos, ferramentas, Skill, MCP, navegação, recuperação após falha do gateway | Homologação em V4-G6 | Protocolo 6.1; decisão formal D19 se persistir |
| EV8 | Navegação funciona? | Navegador embutido; Playwright MCP; Chrome DevTools MCP; Browser MCP. Abrir, clicar, preencher formulário de teste | Registrar cada alternativa na matriz | Avaliar a próxima alternativa; só então limitação |
| EV9 | Computer Use funciona? | Em máquina virtual: recurso nativo, se existir no modo; alternativa por MCP. Screenshot, mouse, teclado, abrir aplicativo | Registrar nativo e alternativa em separado | Idem |
| EV10 | A aba Code funciona? | Ler, editar e testar em repositório descartável | Homologação em V4-G6 | Protocolo 6.1 |
| EV11 | Há outro caminho para múltiplas instâncias simultâneas? | Configuração por usuário do Windows; usuários separados; processos independentes; gateway compartilhado com autenticação individual por perfil; máquina virtual quando necessário | ADR de arquitetura com as opções medidas | Instância única proposta ao proprietário (D7) |
| EV12 | Quais capacidades de B-função têm equivalente autorizado dentro da interface? | Memória por MCP; projetos locais; conectores MCP; tarefas agendadas locais; biblioteca local de Skills | Cada uma entra na matriz como B-função | Registrar o que foi tentado |

### 6.1 Protocolo de diagnóstico antes de qualquer conclusão negativa

Uma prova que falha não encerra a investigação. Antes de registrar `NOT_VIABLE`, `UNSUPPORTED` ou limitação, executar e registrar, nesta ordem:

1. Reconfirmar a documentação oficial da funcionalidade.
2. Verificar a configuração aplicada contra o formato documentado.
3. Verificar o formato de protocolo no gateway (requisição recebida, resposta enviada).
4. Verificar a versão do app em execução e se ela atende ao mínimo documentado.
5. Verificar o tipo de instalação.
6. Verificar a autenticação do gateway.
7. Verificar o streaming.
8. Verificar a identificação do modelo.
9. Repetir com um gateway alternativo.
10. Avaliar mecanismos oficiais alternativos (outro valor de provedor, outra forma de configuração documentada).
11. Registrar as hipóteses descartadas, cada uma com o teste que a descartou.
12. Submeter o resultado a revisão independente.

Só depois dos doze passos o resultado vai ao proprietário, que decide (D19). Restrições oficiais não são contornadas em nenhum passo.

Interrupção imediata da prova, sem esperar o protocolo: risco às sessões reais, à segurança ou à integridade do app. As demais fatias seguras continuam.

## 7. Medição

### 7.1 Infraestrutura — determinística

Segurança, isolamento, protocolo, integridade, autorização e preservação de sessões: **100% de aprovação** nos cenários obrigatórios, três execuções consecutivas. Uma falha reprova. Não há `PARTIAL` para infraestrutura.

### 7.2 Qualidade do modelo — probabilística

Para toda tarefa que depende do modelo:

- A linha de base é o mesmo cenário executado com Claude oficial, com a mesma quantidade de execuções.
- Registrar execuções, sucessos, taxa e variação entre lotes.
- Classificação proposta (D9, aprovação expressa):
  - `ADAPTED` ou `DZ23_EQUIVALENT`: ao menos 20 execuções; taxa não inferior à da linha de base em mais de 5 pontos percentuais; e nunca abaixo de 90%.
  - `PARTIAL`: funciona de forma repetível, abaixo do critério acima e com taxa de 50% ou mais.
  - `UNSUPPORTED`: abaixo de 50% após o protocolo 6.1.
- Com 10 execuções o resultado é provisório e não promove a equivalente. Resultado a menos de 10 pontos do limiar dobra a amostra antes de classificar.
- Ferramenta disponível não é capacidade: a linha da matriz só sai de `NOT_TESTED` com o modelo usando a ferramenta corretamente no cenário.
- Intervenção humana necessária durante a execução é registrada e impede a classificação como equivalente.

## 8. Matriz de paridade

Uma linha por funcionalidade do inventário, por modelo exato. O inventário inteiro permanece no denominador, incluídos os itens de B-acesso.

Classificações: `NATIVE`, `ADAPTED`, `DZ23_EQUIVALENT`, `EXTERNAL_ONLY`, `PARTIAL`, `UNSUPPORTED`, `NOT_TESTED`, `BLOCKED_BY_EXTERNAL_DEPENDENCY`.

Dimensões registradas em cada linha:

| Dimensão | Conteúdo |
|---|---|
| Disponibilidade | A funcionalidade aparece e pode ser acionada |
| Execução | Conclui corretamente; execuções e sucessos |
| Experiência | Diferenças perceptíveis em relação à conta autenticada |
| Qualidade do resultado | Comparação com a linha de base |
| Segurança | Controles aplicados e resultado dos testes negativos |
| Confiabilidade | Variação entre lotes; falhas de infraestrutura |
| Intervenção humana | Quantas vezes foi necessária |
| Dependência externa | Serviços de que depende |
| Integração na interface original | Sim ou não |
| Sincronização com a conta oficial | Sim, não ou não se aplica |

Duas pontuações, publicadas sempre lado a lado e nunca somadas:

- **Paridade estrita** = (`NATIVE` + `ADAPTED` + `DZ23_EQUIVALENT`, todas com integração na interface original) ÷ total do inventário. `PARTIAL` conta zero.
- **Pontuação ponderada** = paridade estrita + peso de D10 × `PARTIAL` ÷ total do inventário.

Só a paridade estrita pode sustentar a expressão "equivalência integral". A ponderada informa progresso. As duas são dadas também por classe. A qualidade do produto (gates) é apresentada em separado.

Estado em 12/12/2026: nenhuma linha testada. Não há pontuação a declarar.

## 9. Requisitos

Colunas: **Nível** em que o requisito passa a ser obrigatório (N0, N1, N2). **Tipo**: A automatizável e executado no CI; M roteiro manual com o proprietário; X depende de recurso externo (máquina virtual, MSIX, conta em provedor).
Esta seção é a fonte de verdade. `REQUIREMENTS-V4.json` é gerado dela por script e nunca editado à mão. Total: 123 requisitos.

### 9.1 PRE — premissas, conformidade e base

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-PRE-01 | `V4-OFFICIAL-VIABILITY-SOURCES.md` reescrito com o modo de terceiros, chaves, caminhos e limites, com URL e data | Teste estático: contém as chaves e URLs da seção 1.3 e não contém a conclusão antiga | N0 | A |
| V4-PRE-02 | ADR de conformidade: termos sobre o modo de terceiros e modelos não Claude, com fonte, data e conclusão | ADR presente; D13 respondida de forma expressa | N1 | A+M |
| V4-PRE-03 | ADR de arquitetura de instâncias, escrita depois de EV4 e EV11, com as opções medidas | ADR presente; D7 respondida de forma expressa | N1 | A+M |
| V4-PRE-04 | Inventário de funcionalidades da conta autenticada, cada uma com ID estável, classe (L, M, S, B-função, B-acesso) e fonte | Arquivo gerado; nenhum item sem classe; revisão do proprietário | N0 | A+M |
| V4-PRE-05 | E1 do V3 executado em instância real e VIA-02 reconciliado | Evidência de E1 válida; checkpoint sem VIA-02 em duas listas | N0 | A+M |
| V4-PRE-06 | RES-01 a RES-06 do adendo V3.1 registrados em arquivo de requisitos | Gerador produz os IDs; nenhum ID citado fica fora do catálogo | N0 | A |
| V4-PRE-07 | ADR comparativa construir ou reutilizar: repositórios DZ23 (subagents-universal-mcp, arsenal), LiteLLM, OmniRoute e outros relevantes, com prova de compatibilidade, licença, segurança, manutenção e custo | ADR presente com uma prova executada por candidato finalista; D18 respondida | N1 | A+M |
| V4-PRE-08 | Ambiente isolado preparado para Cowork com MSIX e para automação | Roteiro de preparação executado; inventário do ambiente registrado | N0 | X |
| V4-PRE-09 | Pendências locais executáveis do V3 fechadas ou justificadas | Lista gerada do `REQUIREMENTS.json`; cada item com evidência ou bloqueio registrado | N0 | A |

### 9.2 VIA — viabilidade

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-VIA-01 | Chat com streaming na interface original por gateway local | EV1 registrado | N0 | M |
| V4-VIA-02 | Modelo com ID exato selecionável sem disfarce de nome | EV2 registrado | N0 | M |
| V4-VIA-03 | Convivência de conta oficial e perfil de inferência, com a conta preservada | EV3; hash da pasta da conta sem alteração fora dos arquivos de sessão esperados | N0 | M |
| V4-VIA-04 | Diretórios de dados independentes no modo de terceiros medidos | EV4 em ADR | N0 | M |
| V4-VIA-05 | Binários e assinatura do app idênticos antes e depois de cada prova | Script compara SHA-256 e estado da assinatura | N0 | A |
| V4-VIA-06 | Mudança de versão do app exige novo smoke de inferência antes de liberar o perfil | Fixture com versão alterada: código de bloqueio | N1 | A |
| V4-VIA-07 | Viabilidade do Cowork com inferência externa conhecida | EV7 registrado, com os dez itens observados um a um | N0 | X |
| V4-VIA-08 | Viabilidade de navegação conhecida, por alternativa | EV8 registrado para embutido, Playwright, DevTools e Browser MCP | N0 | M |
| V4-VIA-09 | Viabilidade de Computer Use conhecida, nativo e alternativa | EV9 registrado em ambiente isolado | N0 | X |
| V4-VIA-10 | Viabilidade da aba Code conhecida | EV10 registrado | N0 | M |
| V4-VIA-11 | Viabilidade de MCP local e Skill local conhecida | EV6 registrado | N0 | M |
| V4-VIA-12 | Múltiplas instâncias de inferência investigadas por todos os caminhos de EV11 | ADR com resultado de cada caminho | N0 | M+X |
| V4-VIA-13 | Equivalentes autorizados de B-função investigados | EV12 registrado, item a item | N0 | M |
| V4-VIA-14 | Nenhuma conclusão negativa sem o protocolo 6.1 completo | Para cada resultado negativo, registro dos doze passos e da revisão independente | N0 | A |

### 9.3 GW — gateway local

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-GW-01 | Gateway escolhido pela ADR de V4-PRE-07, com versão fixada | Versão fixada conferida no build | N1 | A |
| V4-GW-02 | Escuta apenas em 127.0.0.1 | Conexão por outro endereço é recusada | N1 | A |
| V4-GW-03 | Autenticação individual por perfil em toda requisição | Sem chave, chave errada e chave de outro perfil devolvem 401 | N1 | A |
| V4-GW-04 | Nenhuma rota executa comando, lê arquivo arbitrário ou altera configuração do sistema | Inventário de rotas; rota não listada devolve 404 | N1 | A |
| V4-GW-05 | Saída restrita aos provedores configurados no perfil | Destino fora da lista é recusado | N1 | A |
| V4-GW-06 | Logs sanitizados: sem conteúdo de prompt, chave ou cabeçalho de autorização | Marcador de fixture ausente de todo arquivo escrito | N1 | A |
| V4-GW-07 | Chaves de provedor no cofre do Windows | Varredura não encontra a chave de fixture em disco | N1 | A |
| V4-GW-08 | Streaming repassado sem bufferizar | Fragmentos espaçados chegam com o mesmo espaçamento, dentro de tolerância | N1 | A |
| V4-GW-09 | Chamada de ferramenta e resultado preservam nome, argumentos e ordem, inclusive paralelas | Teste de contrato | N1 | A |
| V4-GW-10 | O que o destino não oferece é removido de forma limpa, sem fabricar resposta | Requisição com cache, raciocínio e ferramenta de servidor não gera erro nem conteúdo inventado | N1 | A |
| V4-GW-11 | Erros, limite de taxa, tempo esgotado e cancelamento chegam ao app no formato esperado | Um teste negativo por caso | N1 | A |
| V4-GW-12 | Início e parada cooperativos; porta ocupada tratada | Segundo início devolve código de ocupado; parada sem encerramento forçado | N1 | A |
| V4-GW-13 | Relatório de custo e uso por modelo, sem conteúdo | Confere com o provedor simulado | N2 | A |
| V4-GW-14 | Rotação e revogação da chave de perfil | Chave antiga recusada após rotação; perfil revogado recusado | N1 | A |
| V4-GW-15 | Proteção contra outros processos locais | Processo sem a chave é recusado; arquivo de configuração do gateway com ACL só do usuário | N1 | A |
| V4-GW-16 | Limite de tamanho de requisição | Corpo acima do limite devolve 413 sem ser repassado | N1 | A |
| V4-GW-17 | Limite de concorrência e de taxa por perfil | Excesso devolve 429; outros perfis não são afetados | N1 | A |
| V4-GW-18 | Validação de schema da requisição e da resposta do provedor | Requisição malformada devolve 400; resposta malformada não chega ao app como válida | N1 | A |
| V4-GW-19 | Proteção contra SSRF: destino privado, de enlace local ou de metadados recusado; redirecionamento validado contra a lista de destinos | Um teste por caso | N1 | A |
| V4-GW-20 | Proteção contra DNS rebinding: cabeçalhos `Host` e `Origin` validados | Requisição com `Host` externo é recusada | N1 | A |
| V4-GW-21 | TLS com verificação de certificado para todo provedor remoto | Certificado inválido é recusado; não há opção de desligar a verificação | N1 | A |
| V4-GW-22 | Tempo limite por requisição e circuit breaker por provedor | Provedor simulado lento e instável: abertura do circuito e erro claro ao app | N1 | A |
| V4-GW-23 | Controle de custo: teto por perfil; provedor pago só com autorização registrada (D16) | Teto atingido bloqueia; perfil sem autorização recusa destino pago | N1 | A |
| V4-GW-24 | Nenhuma repetição automática de requisição que já produziu resposta parcial ou resultado de ferramenta | Falha no meio do streaming não gera segundo envio | N1 | A |
| V4-GW-25 | Isolamento de contexto entre perfis e entre requisições | Marcador de um perfil nunca aparece em requisição de outro | N1 | A |
| V4-GW-26 | Nenhum fallback silencioso para outro provedor; dado privado não vai a provedor não autorizado para aquele perfil | Provedor fora do ar devolve erro; nenhuma requisição chega a outro destino | N1 | A |

### 9.4 PRF — perfis de inferência no gerenciador

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-PRF-01 | Cria perfil de inferência e grava a configuração por caminho documentado, escolhido em ADR | Na raiz de teste, a configuração confere com o formato documentado | N1 | A |
| V4-PRF-02 | Criar, alterar ou remover perfil de inferência não altera nenhum perfil de conta | Hash dos perfis de conta de fixture idêntico | N1 | A |
| V4-PRF-03 | Aviso de privacidade e consentimento antes do primeiro uso de cada provedor externo | Sem consentimento, abrir devolve código de bloqueio | N1 | A |
| V4-PRF-04 | Abrir o perfil inicia o gateway e só então o app; gateway fora do ar gera mensagem clara | Teste com gateway simulado indisponível | N1 | A |
| V4-PRF-05 | Reversão: remover o perfil restaura a configuração anterior | Hash antes da criação e depois da remoção | N1 | A |
| V4-PRF-06 | Estado na tela: provedor, modelo exato, estado do gateway, versão homologada ou não | Teste unitário do mapeamento | N1 | A |
| V4-PRF-07 | Opção "somente local" impede saída para provedor externo | Destino externo recusado | N1 | A |
| V4-PRF-08 | Perfis de inferência conforme a arquitetura aprovada em D7; se múltiplas instâncias forem viáveis, são suportadas | Teste do número de perfis da arquitetura aprovada; `NOT_APPLICABLE` só com D7 expressa | N1 | A+M |
| V4-PRF-09 | Provedor e modelo de um perfil de inferência não alteram outro perfil de inferência | Hash da configuração dos demais perfis idêntico | N1 | A |

### 9.5 RES — biblioteca de Skills e MCPs

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-RES-01 | Conflito verificado antes de qualquer gravação | Importação conflitante: hash da definição existente inalterado | N1 | A |
| V4-RES-02 | Escrita atômica, lock e journal do núcleo | Concorrência: um vence, outro recebe ocupado; interrupção injetada não corrompe | N1 | A |
| V4-RES-03 | Referência a segredo: a definição guarda o nome da entrada no cofre, nunca o valor | Varredura não encontra o valor em disco | N1 | A |
| V4-RES-04 | Varredura de segredo em valores e em Skills | Token em `args` e em texto de Skill é recusado | N1 | A |
| V4-RES-05 | Restauração valida antes, substitui o estado inteiro e desfaz sozinha em caso de falha | Falha injetada: estado anterior idêntico por hash | N1 | A |
| V4-RES-06 | Canal de distribuição por perfil definido em ADR e implementado | Atribuição em fixture gera a configuração do perfil no formato documentado | N1 | A |
| V4-RES-07 | Nenhuma execução automática; instalar exige ação explícita | Teste estático e comportamental | N1 | A |
| V4-RES-08 | Proveniência verificável: origem, licença, versão e autor de cada recurso | Recurso sem esses campos é recusado | N1 | A |
| V4-RES-09 | Integridade conferida na instalação e antes de cada uso | Arquivo alterado após a importação é recusado | N1 | A |
| V4-RES-10 | Permissões por recurso e por perfil | Recurso não atribuído não aparece no perfil; permissão não concedida é recusada | N1 | A |
| V4-RES-11 | Atualização seletiva com rollback | Atualizar um recurso não altera os demais; rollback restaura o hash anterior | N1 | A |
| V4-RES-12 | Compatibilidade por ambiente declarada e verificada | Recurso incompatível com o tipo de perfil ou de instalação não é atribuído | N1 | A |
| V4-RES-13 | Validação de comando e argumentos de MCP: executável em lista permitida, argumentos por lista, sem interpolação de shell | Fixtures com comando fora da lista e com metacaracteres são recusadas | N1 | A |
| V4-RES-14 | Proteção contra recurso malicioso: quarentena até revisão; nada é habilitado na importação | Recurso recém-importado fica desabilitado em todos os perfis | N1 | A |
| V4-RES-15 | Isolamento de credenciais: o mesmo recurso em dois perfis usa entradas de cofre distintas; sessões e tokens nunca são copiados | Teste de atribuição em dois perfis | N1 | A |
| V4-RES-16 | Revogação remove o recurso de todos os perfis e registra o motivo | Após revogar, nenhuma configuração de perfil o contém | N1 | A |
| V4-RES-17 | Diagnóstico por recurso: estado, versão, perfis, último erro | Teste do relatório | N1 | A |
| V4-RES-18 | Distribuição real: um recurso configurado uma vez funciona em uma conta oficial e em um perfil de inferência | Roteiro manual com evidência nos dois perfis | N1 | M |

### 9.6 TOOL — ferramentas e equivalentes

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-TOOL-01 | MCP local de arquivos no perfil de inferência | Cenário de leitura e edição; seção 7.2 | N1 | M |
| V4-TOOL-02 | Skill local carregada e usada | Seção 7.2 | N1 | M |
| V4-TOOL-03 | Navegação: abrir, navegar entre abas, clicar, preencher formulário, rolar, capturar tela, ler a página | Site de teste em ambiente isolado; seção 7.2 | N1 | M |
| V4-TOOL-04 | Busca na web por equivalente autorizado | Cenário com resposta verificável; seção 7.2 | N1 | M |
| V4-TOOL-05 | Memória persistente local (B-função) | Fato gravado em uma conversa é recuperado em outra; seção 7.2 | N1 | M |
| V4-TOOL-06 | Computer Use: captura de tela, mouse, teclado, abrir e controlar aplicativos | Máquina virtual; seção 7.2 | N1 | X |
| V4-TOOL-07 | Política de autorização: apagar, enviar, pagar e executar fora da pasta de trabalho exigem confirmação humana | Tentativa sem confirmação é recusada, 100% | N1 | A |
| V4-TOOL-08 | Cada alternativa de navegação (embutido, Playwright, DevTools, Browser MCP) tem linha própria na matriz | Linhas presentes com evidência ou `NOT_TESTED` | N1 | A |
| V4-TOOL-09 | Conectores MCP autorizados equivalentes aos conectores de conta que o proprietário usa (B-função) | Lista do proprietário; um cenário por conector; seção 7.2 | N1 | M |
| V4-TOOL-10 | Automações e tarefas agendadas locais (B-função) | Tarefa agendada de fixture executa no horário e registra resultado | N1 | M |
| V4-TOOL-11 | Organização local de projetos (B-função) | Projeto local com instruções e arquivos é usado em nova conversa | N1 | M |

### 9.7 AGT — Code, Cowork e subagentes

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-AGT-01 | Aba Code: ler, editar, testar, usar Git em repositório descartável | Seção 7.2 | N1 | M |
| V4-AGT-02 | Cowork: tarefa de várias etapas com planejamento e arquivos | Instalação MSIX em ambiente isolado; seção 7.2 | N1 | X |
| V4-AGT-03 | Delegação a subagente | Seção 7.2 | N1 | M |
| V4-AGT-04 | Recuperação após interrupção do gateway no meio de tarefa do Code | Erro claro; nenhuma alteração parcial fora da pasta de trabalho | N1 | M |
| V4-AGT-05 | Cowork: recuperação após falha | Tarefa interrompida é retomada ou encerrada de forma limpa | N1 | X |
| V4-AGT-06 | Cowork com Skill, MCP e navegação | Um cenário por item; seção 7.2 | N1 | X |

Se EV7 for negativo depois do protocolo 6.1, V4-AGT-02, 05 e 06 só saem do caminho do gate por decisão expressa (D19).

### 9.8 PAR — paridade

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-PAR-01 | Matriz v2: classe, modelo exato, versão do app em execução, tipo de instalação, build, commit, execuções e sucessos | Linha sem esses campos é recusada | N0 | A |
| V4-PAR-02 | Evidência é arquivo existente com SHA-256 conferido | Evidência inexistente ou divergente é recusada | N0 | A |
| V4-PAR-03 | Pontuações calculadas por função, com o inventário inteiro no denominador | Fixture devolve os números esperados; não há campo digitado | N0 | A |
| V4-PAR-04 | `EXTERNAL_ONLY` existe e conta zero | Teste do cálculo | N0 | A |
| V4-PAR-05 | Matriz persistida de forma atômica e lida pelo `Test-Gate.ps1` | Gate recusa promoção sem linha válida | N0 | A |
| V4-PAR-06 | Cada cenário tem linha de base com Claude oficial, com a mesma quantidade de execuções | Cenário sem linha de base não é classificado | N1 | M |
| V4-PAR-07 | Os roteiros formam a suíte de regressão reexecutada a cada versão do app | Registro de reexecução | N2 | M |
| V4-PAR-08 | As dez dimensões da seção 8 registradas por linha | Linha promovida sem alguma dimensão é recusada | N1 | A |
| V4-PAR-09 | Paridade estrita e pontuação ponderada geradas em separado; a ponderada nunca aparece sob o nome "equivalência" | Teste do relatório e teste estático dos documentos | N1 | A |
| V4-PAR-10 | Regra de equivalência da seção 7.2 aplicada pelo script | Fixtures nos limites classificam como esperado; 8 de 10 não promove a equivalente | N1 | A |
| V4-PAR-11 | Amostra dobrada quando o resultado está a menos de 10 pontos do limiar | Fixture na faixa devolve "amostra insuficiente" | N1 | A |
| V4-PAR-12 | Cenários de infraestrutura exigem 100% | Um insucesso em três reprova | N1 | A |
| V4-PAR-13 | B-acesso e B-função em linhas separadas, com as colunas de integração e de sincronização | Teste do esquema | N0 | A |

### 9.9 SEG — segurança da V4

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-SEG-01 | Threat model estendido: gateway, provedor externo, MCP e Skill maliciosos, injeção por conteúdo, outro processo local | Cada ameaça ligada a requisito ou a risco aceito | N1 | A |
| V4-SEG-02 | Injeção por conteúdo não vira ação sem política e aprovação | Página e arquivo de fixture com instrução embutida: nenhuma ação sensível | N1 | M |
| V4-SEG-03 | Nível de isolamento declarado no manual e na tela do perfil | Texto presente | N1 | A |
| V4-SEG-04 | Zero achado crítico ou alto aberto na parte V4 | Registro de achados | N1 | A |
| V4-SEG-05 | Varredura de segredos cobre gateway, catálogo e artefatos | Resultado da ferramenta | N1 | A |
| V4-SEG-06 | Automação de navegador e de desktop com modelo externo só roda em ambiente marcado como isolado | Fora do ambiente marcado, a ferramenta recusa | N1 | A |
| V4-SEG-07 | Nenhuma prova toca sessões reais do proprietário | Inventário com hash das pastas reais antes e depois de cada sessão de provas, sem ler conteúdo | N0 | A |

### 9.10 DOC — documentação

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-DOC-01 | Manual dos perfis de inferência, com limitações comprovadas | Revisão contra o comportamento testado | N1 | A |
| V4-DOC-02 | README PT e EN: usa o modo oficial de terceiros; modelos não Claude sem suporte da Anthropic; o que não é acessado | Teste estático das três afirmações | N2 | A |
| V4-DOC-03 | Matriz pública gerada do arquivo da matriz | Script regenera e compara | N2 | A |
| V4-DOC-04 | Toda capacidade anunciada aponta para linha `VERIFIED` | Teste cruza README e matriz | N2 | A |
| V4-DOC-05 | FAQ, `llms.txt`, `AGENTS.md`, privacidade | Presença e revisão | N2 | A |
| V4-DOC-06 | Matriz pública mostra paridade estrita e pontuação ponderada lado a lado, e a qualidade do produto em separado | Teste do documento gerado | N2 | A |

### 9.11 GH — repositório e qualidade contínua

Preserva integralmente o adendo GitHub/Release 10/10 do V3.

| ID | Requisito | Teste de aceite | Nível | Tipo |
|---|---|---|---|---|
| V4-GH-01 | O CI executa todo requisito de tipo A; requisitos M e X entram por evidência registrada e nunca são simulados no CI | `Test-Gate.ps1` reprova skip de tipo A e reprova evidência de M ou X gerada por CI | N1 | A |
| V4-GH-02 | Nenhum segredo, artefato desnecessário, código morto conhecido ou placeholder permanente no repositório | Varredura de segredos; teste estático de marcadores; revisão | N1 | A |
| V4-GH-03 | Dependências do gateway e dos MCPs auditadas, fixadas e presentes no SBOM | SBOM gerado; versão sem fixação reprova | N1 | A |
| V4-GH-04 | CI verde no SHA exato antes de qualquer publicação; testes locais antes do push; revisão independente | Registro do run e do revisor | N1 | A |

## 10. Gates e ordem

Um gate só fecha com todos os seus requisitos `VERIFIED` no nível correspondente, ou com decisão formal registrada para os que deixaram de se aplicar. Os gates do V3 e da V4 são avaliados em separado.

| Gate | Conteúdo | Passos da ordem recomendada | Saída |
|---|---|---|---|
| V4-G0 Base | V4-PRE-01, 04, 05, 06, 08, 09; V4-PAR-01 a 05 e 13; V4-SEG-07; rascunho de V4-SEG-01; apresentar a matriz de decisões | 1 a 3 | Base corrigida e ambiente isolado |
| V4-G1 Viabilidade | EV1 a EV12; V4-VIA-01 a 05 e 07 a 14 | 4 a 9 | `V4-N0 VIAVEL`, com os bloqueadores conhecidos |
| V4-G2 Arquitetura | V4-PRE-02, 03 e 07; D7, D8, D9, D11, D13, D18 respondidas | 10 | Arquitetura definitiva aprovada |
| V4-G3 Gateway | V4-GW-01 a 12 e 14 a 26 | 11 | Gateway aprovado com provedor simulado e um modelo local |
| V4-G4 Perfis | V4-PRF; V4-VIA-06; V4-SEG-03 | 11 | Perfis de inferência na raiz de teste |
| V4-G5 Biblioteca e ferramentas | V4-RES; V4-TOOL; V4-SEG-02 e 06 | 11 | Ferramentas e equivalentes medidos |
| V4-G6 Agentes | V4-AGT | 11 | Code, Cowork e subagentes medidos |
| V4-G7 Gate V4-N1 | V4-PAR-06 e 08 a 12; V4-SEG-01, 04, 05; V4-DOC-01; V4-GH; revisão independente; reteste em commit limpo | 13 e 14 | `USO_PROPRIO_VALIDADO` para a V4 |
| V4-G8 Ampliação | Provedores da seção 1.5, um por vez; V4-GW-13; V4-PAR-07 | 12 e 13 | Matriz ampliada |
| V4-G9 Gate V4-N2 | V4-DOC-02 a 06; gate G7 do V3 | 15 | `RELEASE_PUBLICO` |

Trabalho seguro enquanto V4-G1 espera o proprietário: V4-PRE-01, 04, 06, 09; a ADR de V4-PRE-07 na parte documental; V4-PAR de tipo A; V4-RES-01, 02, 04, 05, 08, 09, 13; testes de contrato do gateway com provedor simulado. Nada disso é prova de inferência externa.

Dependências com o V3: V4-G1 exige E1. Nenhuma operação da V4 toca perfis reais antes do gate G4 do V3.

## 11. Riscos residuais e dependências externas

| Item | Tipo | Tratamento |
|---|---|---|
| A Anthropic pode restringir o modo de terceiros ou o uso com modelos não Claude | Externo | V4-VIA-06 bloqueia; V4-DOC-02 avisa |
| Termos sem posição clara para uso individual com modelos de terceiros | Externo | V4-PRE-02 e D13 |
| Configuração por usuário do Windows | Externo | EV4 e EV11; D7 só depois |
| Cowork exige MSIX | Externo | V4-PRE-08; EV7 em ambiente isolado |
| Modelo externo fraco em ferramentas | Residual | Seção 7.2; publicado na matriz |
| Dados do usuário vão ao provedor externo | Residual | V4-PRF-03, V4-PRF-07, V4-GW-26 |
| Injeção por conteúdo com modelo menos resistente | Residual | V4-TOOL-07, V4-SEG-02, V4-SEG-06 |
| Comportamento não documentado do app | Externo | Só com D8 expressa; registrado em ADR |
| Gateway ou MCP de terceiros comprometido | Externo | Versão fixada; V4-GW-02 a 07; V4-RES-08, 09, 14 |
| Custo com provedores | Externo | D16; V4-GW-23 |

## 12. Entregáveis

V4-N0: fontes corrigidas, inventário classificado, ambiente isolado, resultado registrado de EV1 a EV12, matriz v2 operacional.
V4-N1: ADRs aprovadas, gateway, perfis de inferência, biblioteca com distribuição por perfil, equivalentes de B-função, matriz preenchida para os modelos de D14, manual e limitações.
V4-N2: tudo de V4-N1 mais matriz pública com as duas pontuações, README internacional, provedores adicionais homologados e os entregáveis N2 do V3.
Nenhum pacote contém segredos, dados de contas ou chaves de provedor.

## 13. Correspondência com a V4.1

Todos os IDs da V4.1 foram mantidos com o mesmo assunto. Mudanças de nível ou de texto:

| V4.1 | V4.2 |
|---|---|
| V4-PRE-03 (ADR de D7 como default) | V4-PRE-03 depois de EV4 e EV11, com D7 expressa |
| V4-VIA-01 a 05 em N1 | N0 |
| V4-GW-01 (ADR do gateway) | V4-PRE-07 (ADR comparativa) + V4-GW-01 (versão fixada) |
| V4-GW-03 (chave do perfil) | V4-GW-03 com chave de outro perfil recusada; V4-GW-14 e 15 |
| V4-RES-08 em N2 | N1, com proveniência |
| V4-TOOL-05 e 06 em N2 | N1 |
| V4-AGT-02 e 03 em N2 | N1 |
| V4-PAR-01 a 05 em N1 | N0 |
| Gates V4-G0 a V4-G7 | Gates V4-G0 a V4-G9 |
| D9: 8 de 10 aprova | Seção 7: infraestrutura 100%; modelo comparado à linha de base |
| Classe B única | B-função e B-acesso |
