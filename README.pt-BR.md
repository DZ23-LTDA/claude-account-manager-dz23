<div align="center">

# 👥 Claude Contas: várias contas do Claude Desktop no Windows

**Um perfil independente por conta, com atalho e ícone próprios. As instâncias podem ficar abertas lado a lado quando a versão do Claude Desktop mantém suporte ao parâmetro usado.****

![Plataforma: Windows](https://img.shields.io/badge/plataforma-Windows%2010%20%7C%2011-0078D6?logo=windows&logoColor=white)
![Versão](https://img.shields.io/badge/vers%C3%A3o-2.5.0-blue)
![Validação](https://img.shields.io/badge/valida%C3%A7%C3%A3o-fixtures%20verificadas%20%7C%20externa%20pendente-orange)
![Não oficial](https://img.shields.io/badge/Anthropic-n%C3%A3o%20oficial-lightgrey)
![Licença: MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-green)

[English](README.md) · **Português (Brasil)**

</div>

> [!WARNING]
> Este é um **contorno técnico da comunidade**, não um recurso oficial, e **não tem vínculo com a Anthropic**. "Claude" é marca da Anthropic e é citada aqui só para dizer com qual app o método funciona.

> [!IMPORTANT]
> **Limite de verificação (12 de dezembro de 2026):** gerenciamento de perfis isolados, instalação/rollback, recursos de Skills/MCP e o contrato do gateway local de inferência foram verificados por fixtures automatizadas. Contas reais autenticadas, inferência real de provedor e paridade com a interface oficial do Claude Desktop continuam **BLOCKED_EXTERNAL** até serem reproduzidas em um Windows descartável com contas de teste autorizadas. Este repositório não declara paridade integral nem prontidão para release.

## Dois modos de operação distintos

O Claude Account Manager DZ23 mantém separados dois conceitos:

| Modo | Estado atual | O que as evidências comprovam |
| --- | --- | --- |
| Contas oficiais do Claude | `PARTIAL` / `BLOCKED_EXTERNAL` | Criação de perfis isolados, aberturas simultâneas em fixture, registro/renomeação/remoção, preservação e rollback passam. Login real de duas contas autorizadas ainda não foi executado neste ambiente. |
| Inferência de terceiros | `EXPERIMENTAL` / verificado por fixture | Contrato do gateway local, fragmentos de streaming, autenticação por perfil, allowlists e comportamento fail-closed contra SSRF passam. Não se declara provedor real, OAuth ou paridade com modelos externos. |

O gerenciador administra o entorno do aplicativo oficial. Ele não modifica binários do Claude Desktop, substitui sua interface, compartilha credenciais, contorna limites de provedores nem anuncia provedores não suportados. Consulte o [roteiro de validação V4](docs/V4-MANUAL-VALIDATION-RUNBOOK.md), o [limite do gateway fixture](docs/V4-GATEWAY-FIXTURE.md), a [auditoria de compatibilidade](docs/V4-POWERSHELL-COMPATIBILITY-AUDIT-2026-12-12.md) e a [política de segurança](SECURITY.md).

### Resumo verificável

- **10/10** testes V4 direcionados passam no PowerShell 7 e no Windows PowerShell 5.1.
- **8/8** testes de instalação, rollback e artefatos legais passam nos dois ambientes.
- **45/45** testes fixture de contas/perfis isolados, Skills/MCP, gateway, política de inferência e VIA passam no PowerShell 7.
- O SHA e o estado exatos do CI estão na [página de GitHub Actions](https://github.com/DZ23-LTDA/claude-account-manager-dz23/actions); resultados de fixture não provam homologação externa.

### O que ainda não foi verificado

Exigem VM Windows descartável, conta ou provedor de teste autorizado e evidência assinada pelo proprietário: duas contas reais autenticadas em simultâneo, inferência externa real na interface original do Claude, paridade de Cowork/Computer Use/navegador, OAuth/API específico de provedor, atualização/soak test e a execução externa completa de EV1–EV12. Até lá, o projeto permanece `NOT_RELEASE_READY`.

## 📌 O que é o Claude Contas

**Versão desta distribuição:** 2.5.0. As notas 2.4.1/2.4.2 abaixo são históricas e não substituem o comportamento nem o checklist da distribuição atual.

O app de desktop do Claude só deixa uma conta logada por vez. O **Claude Contas** é uma ferramenta pequena (um script do PowerShell, sem instalar programas) que faz o Windows tratar cada conta como um aplicativo separado:

```text
Área de Trabalho
 ├─ Claude - Principal   → sua conta de sempre
 ├─ Claude - Trabalho    → outra conta, outra janela
 └─ Claude - Cliente X   → mais uma, e assim por diante
```

Cada atalho abre o Claude com uma pasta própria, onde ficam o login, as conversas locais e as configurações daquela conta. Todas as janelas podem ficar abertas lado a lado.

### O que dá para fazer

| Recurso | Como |
| --- | --- |
| **Criar quantos "aplicativos Claude" quiser** (até 9 contas), cada um com atalho na Área de Trabalho e no menu Iniciar | No instalador, ou depois no menu → **N** |
| **Ícone diferente para cada conta**: logo do Claude com selo colorido e inicial, ou ícones numerados coloridos | Instalador ou menu → **I** |
| **Abrir todas ao mesmo tempo**; clicar numa conta já aberta traz a janela dela para frente | Atalhos |
| **Fazer login em cada conta sem bagunçar as outras**, inclusive pelo Google | Menu → **E** |
| **Renomear e remover contas** sem perder o login | Menu → **M** / **R** |
| **Manutenção agendada**: diagnóstico, autoteste quando a versão do Claude muda e reparo de atalhos | Instalador ou menu → **H** |
| **Autoteste**: confirma em segundos se o método funciona na versão atual do Claude | Menu → **T** |
| **Painel visual WPF** para operações comuns | Menu Iniciar → **Claude Contas - Painel** |
| **Diagnóstico**: versão, atalhos, agendador, estado observado e contas repetidas | Menu → **D** |
| **Conserto automático** de atalhos apagados | Menu → **C** (o agendador também faz) |
| **Skill para o Claude Code** que investiga e corrige se o Claude mudar algo | Instalador ou menu → **K** |
| Português e inglês | Segue o Windows, ou `-Idioma pt/en` |

## ⚡ Instalar

Antes: tenha o Claude Desktop instalado ([claude.com/download](https://claude.com/download)) e logado na sua conta principal. Escolha **uma** das formas.

### 1. Instalação pelo ZIP completo (recomendado)

Baixe o ZIP desta distribuição, extraia **todos os arquivos** para uma pasta e clique com o botão direito em `install.ps1` → **Executar com o PowerShell**. Não execute o instalador isolado nem use o comando de instalação do repositório original.

O instalador pergunta, em ordem:

1. Nome da conta principal.
2. Quantas contas extras e o nome de cada uma.
3. Estilo dos ícones.
4. Se quer a manutenção agendada e em quais horários.
5. Se quer a skill do Claude Code (só pergunta se você usa o Claude Code).
6. Se quer entrar em cada conta agora.

### 2. Instalação assistida por IA

Você pode pedir a um agente local para revisar o pacote e orientar a instalação. O agente deve usar somente os arquivos do ZIP DZ23 e nunca substituir o núcleo por arquivos do repositório upstream. Ele:

1. Lê este repositório e o script antes de rodar.
2. Faz as perguntas no chat.
3. Instala e testa.
4. Acompanha o login de cada conta.



### 3. Pedindo para uma IA de chat (ChatGPT, Gemini, Claude.ai)

Peça à IA para ler o README, revisar os scripts locais e explicar os passos. A instalação deve continuar sendo feita pelo `install.ps1` incluído no ZIP.



## 🔐 Fazer login nas contas extras

No menu, tecla **E**. O assistente:

1. Fecha as janelas do Claude enquanto você entra.
2. Abre só a conta escolhida.
3. Entrega a ela o link de login que o navegador devolve (no login pelo Google, o Windows mandaria esse link para a conta principal).
4. Espera 45 segundos para o Claude gravar o login.
5. Reabre a principal.

> [!IMPORTANT]
> O Claude grava o login no disco a cada ~30 segundos. Se você fechar à força (Gerenciador de Tarefas) logo depois de entrar, o login se perde e a conta pede para entrar de novo. Para fechar uma conta, use o ícone do Claude perto do relógio → **Sair**.

## 🎨 Ícones

- **logo** (padrão): o logo do Claude instalado no seu computador, com um selo colorido e a inicial da conta. É montado na sua máquina a partir do próprio app; este repositório não distribui o logo.
- **numerado**: ícones próprios do projeto, um número e uma cor por conta (1 = principal). Ficam em [`icons/`](icons) e são gerados por [`tools/gerar-icones.ps1`](tools/gerar-icones.ps1).

![Ícones numerados](icons/preview.png)

## 🔄 Quando o Claude atualiza

- **Os atalhos usam o alias do app** (`claude-desktop.exe`) quando disponível, reduzindo a dependência do caminho versionado do pacote. A Anthropic ainda pode alterar esse comportamento.
- **A manutenção agendada** (opcional) roda escondida ao entrar no Windows e nos horários escolhidos. Ela refaz atalhos apagados e executa o autoteste quando detecta uma versão diferente do Claude.
- **Atualização deste pacote:** remota desabilitada. Instale uma nova versão somente por um ZIP DZ23 revisado. O comando `-Atualizar` informa esse bloqueio.

A manutenção não garante compatibilidade futura: se o Claude mudar o suporte a `--user-data-dir`, execute o autoteste e siga o procedimento de diagnóstico.

## 🧰 Menu

Menu Iniciar → **Claude Contas → Claude Contas (menu)**:

```text
Claude Contas v2.2.0
  1. Principal  (principal, aberta)
  2. Trabalho   (logada, aberta)

  [A] Abrir uma conta        [E] Entrar (login) numa conta
  [N] Nova conta             [R] Remover conta     [M] Mudar nome
  [H] Manutenção agendada   [I] Estilo dos ícones
  [D] Diagnóstico            [T] Testar se o método funciona
  [C] Consertar atalhos      [U] Atualizar agora   [K] Skill do Claude Code
```

<details>
<summary><b>Comandos (para scripts e IAs)</b></summary>

Todos rodam com `powershell -NoProfile -ExecutionPolicy Bypass -File "%LOCALAPPDATA%\ClaudeContas\claude-contas.ps1" <opções>`:

| Opção | O que faz |
| --- | --- |
| *(nenhuma)* | Abre o menu |
| `-Instalar` | Instalação guiada, com perguntas |
| `-Instalar -Sim -NomePrincipal X -Contas "A,B" -Icones logo\|numerado -Agendar "12:00" -ComSkill -SemEntrar` | Instalação sem perguntas (`-SemAgendador`, `-SemSkill` desligam) |
| `-Abrir <nome>` | Abre uma conta (é o que os atalhos fazem) |
| `-Entrar <nome> [-Sim]` | Assistente de login |
| `-Adicionar <nome> [-Pasta <pasta>]` | Cria conta (opcionalmente numa pasta que já existe) |
| `-Renomear <nome> -Para <novo>` | Renomeia, mantendo o login |
| `-Remover <nome>` | Remove do menu e dos atalhos (pergunta antes de apagar a pasta) |
| `-Agendar "08:00,12:00"` / `-Desagendar` | Liga/muda ou desliga a manutenção agendada |
| `-Diagnostico` / `-Testar` / `-Reparar` / `-Atualizar` | Diagnóstico, autoteste, consertar atalhos, tentativa de atualização (desabilitada nesta distribuição) |
| `-Idioma pt\|en` | Força o idioma (também pela variável `CLAUDE_CONTAS_IDIOMA`) |

</details>

## 🧠 Como funciona por dentro

O Claude Desktop é um app Electron. A opção `--user-data-dir` define a pasta onde ele guarda login, sessão e configurações. O app trata cada pasta como uma instância separada.

```mermaid
flowchart LR
    S1["Claude - Principal"] --> D1[("Pasta padrão do app")]
    S2["Claude - Trabalho"] -->|"--user-data-dir"| D2[("ClaudeContas\Trabalho")]
    S3["Claude - Cliente"] -->|"--user-data-dir"| D3[("ClaudeContas\Cliente")]
```

O código do Claude Desktop 6.28899.6 lê `--user-data-dir`, mantém a pasta escolhida (rótulo interno `stay_chosen_folder`) e trava uma instância por pasta. A variável `CLAUDE_USER_DATA_DIR` é ignorada nas versões assinadas, por isso não é usada.

| O quê | Onde |
| --- | --- |
| Ferramenta, ícones, configuração e log | `%LOCALAPPDATA%\ClaudeContas` |
| Login e dados de cada conta extra | `%USERPROFILE%\ClaudeContas\<nome>` (a pasta `Claude-Work` da versão 1 é reaproveitada) |
| Tarefa agendada | Agendador de Tarefas → `Claude Contas - Manutencao` |

## 📋 Evidência histórica do projeto original (2.2.2) — não valida esta versão DZ23

O README do projeto original registrava os testes abaixo em 24/11/2026, Windows 11, Claude Desktop 6.28899.6 (MSIX). Eles não foram repetidos nesta distribuição 2.4.1:

- **Contas:** principal + 3 contas extras abertas ao mesmo tempo pelos atalhos, cada uma com sua pasta e janela.
- **Login:**
  - continua salvo mesmo depois de fechar o Claude à força;
  - o diagnóstico confirma que a conta extra é diferente da principal;
  - o link de login do Google, disparado pelo próprio Windows, foi capturado e entregue à conta certa, e não à principal.
- **Instalação:**
  - instalação de uma linha e instalação sem perguntas na versão original;
  - download do GitHub preservando os acentos na versão original.
- **Manutenção:**
  - atualização automática de uma versão antiga para a nova na versão original (a atualização remota está desabilitada nesta distribuição);
  - tarefa agendada rodando escondida (sem administrador);
  - aviso perto do relógio.
- **Menu e opções:**
  - menu em português e inglês;
  - criar, renomear e remover conta (inclusive com acento no nome);
  - os dois estilos de ícone.
- **Claude Code:** a skill `/claude-contas` rodou numa sessão do Claude Code, atualizou, testou e diagnosticou sozinha.

Não testado: Windows 10, instalação antiga (não MSIX) do Claude e login por SSO corporativo.

## 🤖 Skill para o Claude Code

No Claude Code, digite `/claude-contas`. Ele:

1. Confere o pacote local; não tenta atualização remota.
2. Roda o diagnóstico e o autoteste.
3. Se o Claude tiver mudado algo, usa [`tools/investigar.ps1`](tools/investigar.ps1) para abrir o código da versão nova, achar o que mudou e propor a correção.

## 🩺 Solução de problemas

O procedimento detalhado de diagnóstico, backup/restauração e rollback está em [`docs/BACKUP-RESTORE.md`](docs/BACKUP-RESTORE.md). Os backups atuais usam `.dzbackup` protegido pelo usuário Windows; não trate esse arquivo como um ZIP comum.

| Sintoma | O que fazer |
| --- | --- |
| Fiz login, fechei e ao reabrir pediu login de novo | O Claude foi fechado à força segundos depois do login. Entre de novo pelo menu → **E** e espere a contagem; para fechar, use o ícone perto do relógio → **Sair** |
| A conta extra abre pedindo login | Menu → **E**. A sessão expira de tempos em tempos |
| Fiz login e caiu na conta principal | Use o menu → **E**, que entrega o login à conta certa |
| O diagnóstico diz "MESMA conta" | Menu → **E** e entre com o outro e-mail |
| O atalho não faz nada | Menu → **T**. Se falhar, **U**. Se continuar, `/claude-contas` no Claude Code |
| Aviso perto do relógio dizendo que as contas pararam | O Claude mudou algo. Rode `/claude-contas` no Claude Code ou abra uma *issue* |
| Sumiu um atalho | Menu → **C** (o agendador também refaz) |
| "A execução de scripts foi desabilitada" | Extraia o ZIP completo e execute install.ps1. Ele não muda nenhuma política do Windows |

## ⚠️ Limitações e cuidados

- **Não é oficial.** Depende de uma opção do Electron que a Anthropic pode mudar. O autoteste e o agendador avisam se parar de funcionar.
- **Só o app de desktop.** No navegador, use perfis do Chrome/Edge.
- **Barra de tarefas:** as janelas abertas usam o ícone normal do Claude. O selo colorido fica nos atalhos.
- **Cowork, extensão do Chrome e outros recursos ligados a serviços do Windows ou ao navegador** são compartilhados pelas instâncias e podem se confundir entre as contas (não testado a fundo).
- **Cada conta tem plano e limites próprios.** Confira as regras do seu plano antes de usar no trabalho.
- **Segurança:** o login de cada conta fica numa pasta do seu usuário do Windows. A atualização remota está desabilitada nesta distribuição. Instale futuras versões somente por um ZIP DZ23 revisado.

## 🧹 Desinstalar

1. Menu → **H** → desligar.
2. Menu → **R** em cada conta (escolha se apaga a pasta).
3. Apague `%LOCALAPPDATA%\ClaudeContas`, o atalho **Claude - Principal** e a pasta **Claude Contas** do menu Iniciar.

A conta principal não é afetada.

## 🙏 Créditos

Ideia original (em Mac) de [igorkas no Reddit](https://www.reddit.com/r/ClaudeAI/comments/1rkdigx/comment/oe0kazz/). No macOS: `open -n -a "Claude" --args --user-data-dir="$HOME/Library/Application Support/Claude-Work"` (não testado aqui).

## 📄 Licença

[MIT](LICENSE) · [Histórico de versões](CHANGELOG.md) · [Prompts de instalação](PROMPT.md)


## Histórico DZ23 2.4.1 — notas herdadas

As notas desta seção descrevem a evolução histórica do painel WPF e do endurecimento do núcleo. O limite arbitrário de oito perfis não é válido para a distribuição atual; consulte o README e o plano V3.

**Importante:** o painel e as alterações 2.4.1 ainda precisam passar pela matriz de validação em Windows real descrita em [`docs/WINDOWS-VALIDATION.md`](docs/WINDOWS-VALIDATION.md). A evidência histórica de quatro instâncias refere-se à versão original 2.2.2, não a esta distribuição modificada. O atualizador remoto foi desabilitado até haver releases DZ23 revisadas; veja [`SECURITY.md`](SECURITY.md).


### Atualizações nesta distribuição DZ23

A atualização remota está **desabilitada intencionalmente** até existir um repositório DZ23 próprio com releases revisadas e cadeia de confiança adequada. O botão de atualização informa esse bloqueio em vez de substituir esta distribuição pelo código do repositório original de terceiros. Para instalar uma nova versão, use um novo ZIP DZ23 verificado.


## Recursos históricos adicionados na distribuição DZ23 2.4.1

- Painel WPF com status de sessão inferido dos logs locais e detecção de processo por perfil.
- Ações do painel aguardam a conclusão do processo antes de atualizar a lista (sem temporizador fixo de 500 ms).
- Backup protegido de perfil fechado (`.dzbackup`), incluindo manifesto de formato e identidade.
- Restauração com validação de manifesto, bloqueio de path traversal e links simbólicos; o diretório anterior é preservado como rollback.
- Validação de caminhos para impedir perfis com diretórios de dados iguais/sobrepostos ou compartilhados com o perfil padrão.
- Atualização remota permanece desativada até existir canal DZ23 com manifesto assinado e verificação de assinatura.
- Backups contêm cookies, sessões e dados locais sensíveis. Proteja o acesso à conta Windows e não compartilhe os arquivos `.dzbackup`.


### Endurecimento histórico adicional 2.4.1

- Normalização correta de raízes Windows e comparação de limites de diretórios.
- Rejeição de junctions/links em qualquer componente do caminho dos perfis e do armazenamento de configuração.
- Lock exclusivo e detecção de gravação concorrente desatualizada no JSON de configuração.
- Bloqueio de caminhos de configuração/perfil redirecionados por junctions e proteção contra caminhos-pai que englobem a pasta gerenciada.
- Backup v3 reabre o ZIP e verifica o SHA-256 do conteúdo compactado; restauração verifica tamanho e hash antes de substituir o perfil.
- Limites de tamanho/quantidade de entradas e rejeição de nomes reservados do Windows em ZIPs.
- Instalador transacional: valida os scripts antes da troca e tenta rollback se a instalação/configuração falhar.
- Painel diferencia evidência de login no log de autenticação em tempo real e mostra processo como não verificado se o Windows não fornecer dados suficientes.

- Ação para abrir todos os perfis cadastrados, evitando duplicar os que já estão abertos e confirmando cada processo.

`powershell -NoProfile -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\ClaudeContas\claude-contas.ps1" -AbrirTodas` abre todos os perfis que ainda não estão em execução.


## DZ23 2.4.2 RC4
See `RC4-NOTES.md`.
