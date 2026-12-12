# Resultado do preflight Hyper-V V4.2.1 — 2026-12-12

## Evidência validada

Arquivos recebidos/localizados:

- `evidence/hyperv-preflight-admin.txt`
- `artifacts/external-proof/evidence/hyperv-preflight.json`

O JSON tem `schemaVersion=1`, foi gerado em `2026-12-12T16:23:22.3930168Z` no computador `THINK-M920Q` e tem SHA-256 `27dcec06e4fa7c1986d249b1e4160627ce1901c0e1380fcb9b14c658b8c56188`.

## Resultado

| Verificação | Resultado | Interpretação |
|---|---|---|
| Host Hyper-V | `THINK-M920Q`, 6 processadores lógicos, 68,5 GB | Hyper-V está disponível para preparação |
| Caminhos do host | VHD: `C:\ProgramData\Microsoft\Windows\Virtual Hard Disks`; VM: `C:\ProgramData\Microsoft\Windows\Hyper-V` | O host respondeu ao inventário elevado |
| VM candidata `DZ23-V4-EV` | lista vazia | Nenhuma VM foi criada pelo preflight |
| Switches | `Default Switch` e `WSL (Hyper-V firewall)` | Inventário apenas; nenhum switch foi criado/alterado |
| Ações destrutivas | lista vazia | Nenhuma ação destrutiva registrada |
| Credenciais | `false` | Nenhuma credencial lida |
| Claude | `claudeInstallationTouched=false` | Instalação original preservada |
| Ollama | `ollamaStarted=false` | Nenhum daemon iniciado pelo preflight |

EVIDENCE: `Get-Content artifacts/external-proof/evidence/hyperv-preflight.json | ConvertFrom-Json` -> schema válido; host Hyper-V identificado; VM candidata inexistente; dois switches existentes; flags de segurança todas preservadas.

## Alternativas verificadas sem instalação

- Windows Sandbox: `C:\Windows\System32\WindowsSandbox.exe` ausente.
- VirtualBox: `VBoxManage` e `C:\Program Files\Oracle\VirtualBox\VBoxManage.exe` ausentes.
- VMware Workstation: `vmrun`, `vmware` e caminho padrão ausentes.
- WSL e Docker CLI existem, mas não substituem uma VM Windows para homologar o Claude Desktop original; Docker não foi usado.

EVIDENCE: inventário somente leitura de `Get-Command VBoxManage,vmrun,vmware,docker,wsl` e dos caminhos padrão -> somente Docker CLI/WSL presentes entre as alternativas; nenhum componente foi instalado.

## Estado e limite de autorização

O Hyper-V está disponível, portanto a rota técnica escolhida para EV1–EV12 é uma VM Hyper-V descartável. Porém, a instrução do proprietário determina que não se crie/altere VM, rede, componente Windows nem reinicie o computador sem autorização específica. Assim, esta etapa prepara a homologação, mas não cria a VM nem inicia o Claude/Ollama.

### Ação mínima pendente

Autorizar explicitamente a criação da VM `DZ23-V4-EV` usando um ISO Windows fornecido pelo proprietário, ou criar a VM manualmente e informar o caminho/estado. Depois disso, a execução seguirá com snapshot, dados descartáveis, Claude original intocado e modelo Ollama local já disponível.

Até a autorização pontual, EV1–EV12 continuam `NOT_TESTED`; o projeto permanece `NOT_RELEASE_READY`.
