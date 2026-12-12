# Auditoria de ambiente para homologação V4.2.1 — 2026-12-12

## Escopo e limites

Auditoria somente leitura para preparar EV1–EV12. Não houve alteração na instalação do Claude Desktop, na pasta real `Claude-3p`, em binários, sessões, credenciais ou políticas do Windows. Nenhum custo foi gerado e nenhum processo real foi interrompido.

## Resultado verificável

| Item | Resultado | Consequência |
|---|---|---|
| Host | Lenovo `10RRS5C000`; Windows 11 Pro 64-bit, build `26300` | Compatível com a preparação local, sujeito ao roteiro externo |
| RAM/CPU | `68,5 GB` RAM; `6` processadores lógicos | Há recursos para uma VM leve, se o hypervisor puder ser administrado |
| Virtualização | `HypervisorPresent=True` | Existe um hypervisor ativo no host |
| Disco | C: `376,0 GB` livres; D: `380,4 GB`; P: `1802,4 GB` | Espaço suficiente para uma raiz descartável; escolher volume conforme política do proprietário |
| Hyper-V/VM | `Get-VM` encontrou cmdlet, mas retornou falta de permissão; features opcionais exigem elevação | Não é seguro declarar VM disponível nem criá-la sem intervenção administrativa |
| Token/grupos | `think-m920q\lmpra` não aparece em `Hyper-V Administrators`; grupo Administrators está filtrado/negado no token atual | A sessão atual não consegue consultar Hyper-V; requer UAC elevado ou mudança administrativa autorizada |
| Claude Desktop | Instalação legada em `AppData\Local\AnthropicClaude`, versões `18.35363.2`, `18.57950.2`, `19.9903.0` e `19.9903.1` | Instalação original existe e deve permanecer intocada |
| Claude-3p | Diretório existe | Não foi lido, alterado ou usado como raiz de prova |
| Ollama | Cliente `0.40.16` instalado; daemon `127.0.0.1:11434` recusou conexão | Pode ser usado em EV1/EV2 somente após inicialização controlada na raiz isolada |
| Ollama cache | Manifestos locais encontrados para `llama3.2:1b`, `llama3.2:3b`, `phi4-mini:latest`, `qwen2.5-coder:3b`, `qwen2.5-coder:7b` e `qwen3:4b` | Há candidatos locais para EV1/EV2 sem novo download; devem ser validados dentro da VM |
| Docker | CLI instalada; daemon Linux indisponível | Não usar Docker como premissa da primeira prova |
| Hyper-V services | `vmms` e `vmcompute` em execução; `hns` em execução; Docker service parado | O host tem serviços de virtualização ativos, mas a enumeração/criação ainda exige elevação |
| Windows Sandbox/WSL | `WindowsSandbox.exe` não encontrado; `wsl.exe` presente, distribuição padrão Docker Desktop | WSL não substitui a VM Windows necessária para a prova do Claude Desktop |
| Processos | Nenhum processo Claude/Ollama observado na consulta | Não há sessão detectada para preservar nessa checagem; isso não prova ausência histórica |

## Comandos e evidências

EVIDENCE: `Get-CimInstance Win32_ComputerSystem | Select Manufacturer,Model,TotalPhysicalMemory,NumberOfLogicalProcessors,HypervisorPresent` -> Lenovo `10RRS5C000`, 68,5 GB, 6 CPUs lógicas, `HypervisorPresent=True`.

EVIDENCE: `Get-CimInstance Win32_OperatingSystem | Select Caption,Version,BuildNumber,OSArchitecture` -> Windows 11 Pro, build `26300`, 64-bit.

EVIDENCE: `Get-PSDrive -PSProvider FileSystem` -> C: 376,0 GB livres; D: 380,4 GB; P: 1802,4 GB.

EVIDENCE: `Get-VM` -> cmdlet disponível, mas consulta recusada por falta de permissão administrativa.

EVIDENCE: `whoami /user; whoami /groups` -> usuário `think-m920q\lmpra`; nenhum grupo `Hyper-V Administrators`; Administrators aparece apenas como grupo negado/filtrado.

EVIDENCE: `ollama --version; ollama list` -> cliente `0.40.16`; instância não acessível em `127.0.0.1:11434`.

EVIDENCE: listagem somente de nomes em `C:\Users\lmpra\.ollama\models\manifests` -> seis manifestos locais identificados; nenhum blob, prompt, sessão ou credencial foi lido.

EVIDENCE: `docker info` -> daemon Docker indisponível; nenhum container ou imagem foi iniciado.

EVIDENCE: `Get-Service vmms,vmcompute,hns,com.docker.service; Test-Path C:\Windows\System32\WindowsSandbox.exe; Test-Path C:\Windows\System32\wsl.exe` -> serviços Hyper-V/HNS ativos, Windows Sandbox ausente e WSL presente.

EVIDENCE: busca somente por nomes/tamanho em `AppData\Local\AnthropicClaude` e `AppData\Local\Claude-3p` -> binários encontrados; nenhum conteúdo de sessão ou credencial foi lido.

## Próxima ação segura

1. Obter, em uma única intervenção, elevação administrativa para confirmar Hyper-V/Windows Sandbox ou escolher uma VM existente; não reiniciar nem alterar recursos sem confirmação do proprietário.
2. Criar uma VM ou ambiente descartável com snapshot e rede controlada.
3. Instalar somente o necessário no ambiente descartável e registrar versões/hashes.
4. Iniciar Ollama no ambiente descartável, obter um modelo gratuito já disponível ou aguardar o proprietário fornecer uma fonte sem custo; não fazer download pago.
5. Executar EV1/EV2 com uma tarefa real de streaming/tool-calling e registrar evidência sanitizada.

## Preflight elevado preparado

Foi preparado `tools/Invoke-V4HyperVPreflight.ps1`. O proprietário pode executar, em uma janela de PowerShell elevada, somente:

```powershell
Set-Location 'C:\Users\lmpra\projetos\Claude Account Manager DZ23\DZ23-V2'
pwsh -NoProfile -File .\tools\Invoke-V4HyperVPreflight.ps1
```

O script apenas consulta `Get-VMHost`, `Get-VM` e `Get-VMSwitch` e grava `artifacts/external-proof/evidence/hyperv-preflight.json`. Ele falha fechado sem elevação e declara explicitamente que não lê credenciais, não toca Claude, não inicia Ollama e não executa ações destrutivas.

Até a etapa 1, EV1–EV12 permanecem `BLOCKED_EXTERNAL`/`NOT_TESTED`. A existência do binário Claude e do cliente Ollama não é prova de viabilidade da inferência externa na interface original.
