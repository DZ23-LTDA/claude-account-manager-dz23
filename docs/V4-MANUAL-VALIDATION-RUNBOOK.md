# Runbook de homologação manual — V3 E1/E2 e V4 EV1–EV12

Estado: roteiro preparado; nenhuma prova deste documento foi executada pelo agente.

Este roteiro deve ser executado pelo proprietário ou por um responsável autorizado,
em ambiente descartável. Ele não autoriza leitura de credenciais, alteração da
instalação real, alteração de políticas do Windows ou uso de dados pessoais.

## Regras de segurança

1. Não executar enquanto houver risco de a instância de teste abrir a sessão de uma
   conta real. Se houver dúvida, parar.
2. Usar uma pasta descartável fora de qualquer perfil real, por exemplo
   `%TEMP%\DZ23-Homologacao-<data>`, e remover a pasta somente depois de guardar os
   hashes e logs sanitizados.
3. Não copiar cookies, tokens, URLs de callback, arquivos de sessão ou conteúdo de
   conversa para o repositório.
4. Para EV1/EV2, o gateway deve escutar somente em `127.0.0.1`; usar apenas um
   modelo local ou uma chave que o proprietário inserir diretamente no cofre.
5. Não renomear um modelo externo para parecer Claude. Registrar o ID exato.
6. Se um passo puder afetar uma conta oficial, fechar o roteiro e registrar
   `BLOCKED_EXTERNAL`; não improvisar uma alternativa.

## Inventário antes da sessão

Registrar no formulário abaixo, sem abrir arquivos de configuração ou sessão:

| Campo | Valor |
|---|---|
| Data/hora UTC | |
| Windows build/arquitetura | |
| PowerShell 5.1 / 7 | |
| Commit do repositório | |
| Tipo de instalação do Claude | |
| Versão instalada | |
| Versão do processo em execução | |
| Pasta de teste | |
| Pasta `Claude-3p` existe? (sim/não) | |
| Política `HKLM/HKCU\SOFTWARE\Policies\Claude` existe? (sim/não) | |
| Responsável pela execução | |

Antes e depois, registrar somente existência, tamanho e SHA-256 das pastas de
fixture. Não calcular ou registrar hash de conteúdo de sessão real.

## E1 — `--user-data-dir` e VIA-02

Pré-condições: Claude Desktop fechado para o perfil de teste; nenhum perfil real
será aberto pelo roteiro; executável obtido do inventário.

1. Criar `TestRoot` com subpastas `principal`, `sentinel`, `logs` e `evidence`.
2. Colocar um marcador descartável conhecido somente em `sentinel`.
3. Registrar o estado e os hashes dos demais perfis de fixture.
4. Iniciar o executável publicado com `--user-data-dir <TestRoot>\principal`.
5. Confirmar, pela observação do processo e pela árvore de arquivos descartável,
   que a instância iniciou usando exatamente o diretório de teste.
6. Não fazer login real. Fechar a instância de modo cooperativo e registrar PID,
   versão, linha de comando sanitizada e horário.
7. Comparar os hashes dos demais perfis de fixture e verificar que nenhum mudou.

Aceite: os dados de teste aparecem somente em `principal`, os demais hashes são
idênticos e a instância foi encerrada sem tocar processo do proprietário.

Falha: `NOT_VIABLE` não deve ser declarado automaticamente. Registrar o fato,
versão, instalação e logs sanitizados; a decisão exige o protocolo de diagnóstico
V4 e revisão independente.

## E2 — sonda de quiescência

Executar somente depois de E1 positivo e ainda usando a instância descartável.

1. Com a instância de teste aberta, observar somente PID, executável, usuário,
   `UserDataDir` e handles do diretório de teste.
2. Tentar a abertura exclusiva de um arquivo descartável criado pelo roteiro;
   nunca tentar fechar ou suspender processo.
3. Repetir após encerramento cooperativo.
4. Registrar se a sonda é estável e se a enumeração de processos é suficiente.

Aceite: sonda reproduzível ou limitação documentada. Não usar CPU, mtime ou
heurística de ociosidade como substituto de identidade/processo.

## EV1 — gateway local e streaming na interface original

Pré-condições: E1 positivo; gateway de fixture implementa somente `POST /v1/messages`
em `127.0.0.1`, sem encaminhar dados para a internet e sem executar ferramentas.

1. Registrar versão do app e hash dos binários antes da prova.
2. Configurar o modo 3P somente pelo caminho oficial documentado pela Anthropic;
   não editar binário, hosts, TLS, proxy transparente ou sessão real.
3. Iniciar o gateway de fixture e guardar o PID criado pelo responsável.
4. Enviar uma mensagem descartável pela interface original do Claude Desktop.
5. Verificar no gateway apenas método, rota, nomes de campos e ordem dos fragmentos;
   sanitizar todo conteúdo antes de guardar.
6. Confirmar streaming em pelo menos três fragmentos espaçados e cancelamento
   cooperativo.
7. Fechar o gateway, verificar que a interface mostra erro compreensível e repetir
   a comparação de hashes dos binários.

Aceite: resposta aparece na interface original, streaming e cancelamento preservam
o contrato, o gateway recebeu somente fixture e os binários permaneceram idênticos.

## EV2 — ID real do modelo

1. Repetir EV1 com o ID exato fornecido pelo provedor local/externo.
2. Registrar o ID, versão, provedor, configuração aplicada e resultado do seletor.
3. Se o app recusar o ID, registrar a recusa. Não alterar o nome para conter
   `Claude`, `Anthropic` ou variante enganosa.

Aceite: o ID real é exibido e usado, ou a célula permanece `NOT_TESTED`/bloqueada
com a mensagem e versão registradas.

## EV3 — convivência com conta oficial

Somente com contas descartáveis/autorizadas e confirmação explícita do proprietário.

1. Registrar hashes das pastas de conta de fixture antes da prova.
2. Abrir a conta oficial em seu perfil próprio e o perfil 3P no diretório isolado.
3. Usar somente marcadores não sensíveis, um diferente por perfil.
4. Fechar e reabrir cada instância; confirmar que os marcadores não cruzaram.
5. Registrar qualquer alteração de sessão ou perda de login.

Aceite: a conta autorizada permanece logada e isolada. Sem conta autorizada,
preencher `BLOCKED_EXTERNAL`; não simular sucesso.

## EV4 — diretórios independentes e instâncias

1. Repetir EV1 com dois diretórios de teste independentes.
2. Observar onde a configuração 3P é realmente criada, sem ler seu conteúdo real.
3. Abrir as instâncias sequencialmente e, somente se E1/E3 estiverem seguros,
   testar simultaneidade.
4. Registrar se `--user-data-dir` é honrado, ignorado ou parcialmente honrado.

Aceite: resultado reproduzível com hashes e versão. A arquitetura só será decidida
depois deste resultado; não assumir uma instância única como limitação definitiva.

## EV5 — ferramentas enviadas ao gateway

1. Usar um cenário descartável que solicite uma ferramenta local já autorizada.
2. Registrar apenas nome, tipo, ordem, IDs e formato dos argumentos; remover valores.
3. Confirmar que nenhuma ferramenta de servidor ou chamada paralela é fabricada.
4. Encerrar o gateway e guardar o relatório sanitizado com SHA-256.

Aceite: inventário de chamadas reproduzível, sem prompt, conteúdo de arquivo,
token ou cabeçalho de autorização.

## EV6 — MCP local e Skill local

1. Usar um MCP de fixture que só leia/escreva dentro da pasta descartável.
2. Usar uma Skill de fixture que não contenha segredo nem instrução de execução
   fora da pasta de trabalho.
3. Confirmar, pela interface original, instalação/ativação explícita e resultado.
4. Testar desligamento/reinício do gateway e registrar se a configuração persiste.

Aceite: MCP e Skill funcionam no perfil testado sem execução automática, sem acesso
fora da raiz permitida e sem alteração da conta oficial.

## Registro de resultado

Para cada EV, preencher:

| EV | Estado (`PASS`/`FAIL`/`BLOCKED_EXTERNAL`/`NOT_TESTED`) | Versão/ID | Evidência | SHA-256 | Responsável |
|---|---|---|---|---|---|
| E1 | | | | | |
| E2 | | | | | |
| EV1 | | | | | |
| EV2 | | | | | |
| EV3 | | | | | |
| EV4 | | | | | |
| EV5 | | | | | |
| EV6 | | | | | |

## EV7 — Cowork com inferência externa

Pré-condições: VM Windows descartável, instalação MSIX isolada, gateway de fixture
ou provedor autorizado, e confirmação de que nenhum perfil real está aberto.

1. Registrar versão do Windows, MSIX, Claude em execução, gateway/modelo e hashes
   das fixtures.
2. Executar uma tarefa de várias etapas que crie somente arquivos descartáveis.
3. Repetir com Skill e MCP de fixture, navegação de teste e gateway interrompido.
4. Observar inicialização, planejamento, arquivos, ferramentas, recuperação e
   encerramento; registrar cada um dos dez itens separadamente.
5. Verificar que nenhuma credencial ou conteúdo real saiu da VM.

Aceite: todos os itens têm resultado observável e logs sanitizados. Sem VM/MSIX,
estado `BLOCKED_EXTERNAL`; não substituir por simulação no CI.

## EV8 — Navegação por alternativa

Executar, separadamente, navegador embutido, Playwright MCP, Chrome DevTools MCP e
Browser MCP em um site de teste local. Para cada alternativa registrar abrir,
navegar entre abas, clicar, preencher formulário, rolar, capturar tela e ler página.

Aceite: cada alternativa recebe linha própria na matriz, com versão, ambiente,
resultado e limitações. Falha de uma alternativa não prova incompatibilidade das
demais.

## EV9 — Computer Use

Em VM isolada, testar recurso nativo se disponível e, separadamente, alternativa
por MCP autorizado: screenshot, mouse, teclado, abertura e controle de aplicativo.
Usar somente aplicativos e arquivos de fixture. Confirmar política humana para
apagar, enviar ou executar fora da raiz.

Aceite: nativo e alternativa são classificados separadamente; sem VM, `BLOCKED_EXTERNAL`.

## EV10 — Aba Code

Em repositório descartável, usar a aba Code para ler, editar e testar uma mudança
inofensiva. Registrar modelo/provedor, comandos solicitados, confirmações humanas,
diff e resultado dos testes. Não abrir o repositório de produção nem dados reais.

Aceite: leitura, edição e teste têm evidência separada; qualquer comando fora da
raiz exige confirmação e é registrado como intervenção humana.

## EV11 — Múltiplas instâncias

Medir em sequência controlada: diretórios independentes, usuários Windows
separados, processos independentes com gateway compartilhado e VM. Para cada opção
registrar isolamento de dados, porta, autenticação por perfil, simultaneidade,
encerramento e recuperação.

Aceite: ADR compara todas as opções medidas antes de responder D7. Se uma opção
não puder ser testada, fica `BLOCKED_EXTERNAL`, sem inferir arquitetura definitiva.

## EV12 — Equivalentes autorizados de B-função

Inventariar com o proprietário os conectores, Skills, memória, projetos e tarefas
que ele usa. Para cada item testar, em fixture, memória por MCP, projeto local,
conector MCP autorizado, tarefa agendada local e biblioteca de Skills. Registrar
capacidade, qualidade, intervenção humana, limitação e evidência individual.

Aceite: cada B-função entra na matriz como linha própria. Ausência de inventário do
proprietário deixa a linha `NOT_TESTED`; não declarar equivalência por documentação.

Um roteiro preenchido não promove sozinho nenhum requisito. A promoção exige
evidência sanitizada, commit/árvore verificáveis, revisão independente quando
prevista e execução do `Test-Gate.ps1`. Consulte também a documentação oficial
do [Claude Desktop on third-party](https://support.claude.com/en/articles/18426225-move-from-claude-enterprise-to-claude-desktop-on-a-cloud-provider).
