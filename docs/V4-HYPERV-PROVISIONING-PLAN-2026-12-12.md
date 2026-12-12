# V4 — provisionamento Hyper-V autorizado — 12/12/2026

## Escopo aprovado

O adendo executivo do proprietário autoriza a criação da VM dedicada `DZ23-V4-EV`, seus discos, checkpoints e dependências, sem reiniciar o host físico, alterar VMs de outros projetos, copiar credenciais reais ou modificar a instalação real do Claude Desktop.

Fase atual: `V4-G0` / preparação do ambiente isolado.

## Estado verificado

- A sessão normal não é administrativa (`IsAdmin=False`).
- O preflight elevado anterior confirmou Hyper-V no host `THINK-M920Q`, 6 processadores lógicos e aproximadamente 68,5 GB de memória.
- A VM `DZ23-V4-EV` foi criada em `E:\DZ23-V4-EV`, Generation 2, com checkpoint baseline; o guest ainda não está homologado.
- Não foi localizada ISO Windows local adequada; as ISOs encontradas eram de Office.
- O site oficial da Microsoft informou Windows 11 2026 Update / versão 26H2, mas o endpoint de geração do link ISO retornou erro temporário.
- O Media Creation Tool foi obtido pelo redirecionamento oficial `https://go.microsoft.com/fwlink/?linkid=2156295`, assinado por Microsoft Corporation, SHA-256 `E887DFFF70BAF09A8C1DEBFE8C304DD9F2D9652FAE8B7C83B3C24554A79BBD7F`.
- Uma execução com parâmetros não documentados iniciou o `SetupHost` do host; ela foi interrompida antes de inserir chave, avançar a instalação ou reiniciar o computador. Os PIDs iniciados foram encerrados.

EVIDENCE: `Get-AuthenticodeSignature C:\Users\lmpra\Downloads\DZ23-V4\MediaCreationTool.exe; Get-FileHash ... -Algorithm SHA256` → assinatura `Valid`, signatário Microsoft Corporation, hash registrado.

## Provisionador

`tools/Invoke-V4HyperVProvision.ps1` é um script administrativo único e idempotente. Antes de qualquer mutação ele:

1. exige privilégio administrativo legítimo;
2. aceita apenas a VM `DZ23-V4-EV`;
3. rejeita raiz que possa coincidir com dados/instalação real do Claude;
4. aceita uma ISO validada ou mídia Windows montada com `install.swm`/`install2.swm`;
5. reutiliza somente uma VM autorizada na raiz esperada;
6. usa o `Default Switch` existente por padrão, sem criar ou alterar switch compartilhado;
7. cria VM Generation 2 com 4 vCPU, 16 GiB de RAM e VHDX dedicado de 100 GiB;
8. habilita Secure Boot e, conforme a entrada, anexa a ISO ou aplica a imagem SWM offline;
9. grava JSON de evidência e remove somente recursos parciais criados pela própria execução em caso de falha.

O script não inicia o host, não reinicia o computador, não lê credenciais, não toca `%LOCALAPPDATA%\Claude-3p`, não altera binários e não instala nada no host.

## Evidência nova — mídia real validada

- A mídia real em `D:\` é um volume fixo FAT32 `ESD-USB`, não um arquivo ISO.
- O JSON elevado registra índices 1–4, assinatura válida da Microsoft para `setup.exe`, hashes de `boot.wim`, `install.swm` e `install2.swm`, e `mutationPerformed=false`.
- Verificação independente confirmou os hashes, os quatro índices, assinatura válida, `setup.exe` PE machine `0x8664` (x64), ausência de mutação e 26,9 GB livres.
- `D:\` não comporta o VHDX de 100 GB mais margem de segurança. O provisionador usa `E:\DZ23-V4-EV` por padrão; a checagem encontrou aproximadamente 169,7 GB livres em `E:\`.

EVIDENCE: `Get-Content artifacts\external-proof\evidence\windows-media-validation.json | ConvertFrom-Json` → índices 1–4, assinatura `Valid`, `mutationPerformed=false` (`artifacts\external-proof\evidence\windows-media-validation.json`).
EVIDENCE: verificador independente de mídia → `root/setupSig/indexes/noMutation/bootHash/installHash/install2Hash/setupPEMachine/freeDisk=True` (sessão de validação 2026-12-12).

## Ação mínima pendente

O provisionamento administrativo já foi executado com a mídia real. O próximo passo é concluir a correção do OOBE no disco ativo do checkpoint; não repetir o provisionamento nem declarar a VM homologada antes de obter boot completo.

```powershell
Set-Location 'C:\Users\lmpra\projetos\Claude Account Manager DZ23\DZ23-V2'
& .\tools\Invoke-V4HyperVProvision.ps1 -MediaRoot 'D:\' -VMRoot 'E:\DZ23-V4-EV' -ImageIndex 4 -Apply
```

O host não foi reiniciado, a mídia permaneceu somente leitura e a instalação real do Claude Desktop não foi tocada. O checkpoint baseline não deve ser removido/mesclado sem aprovação pontual; depois que o OOBE concluir, a homologação EV1–EV12 poderá prosseguir isoladamente.

## Resultado da primeira inicialização isolada

- A VM foi criada e o primeiro boot alcançou o guest; os serviços Hyper-V de pulsação, troca de chave-valor, desligamento e sincronização de data/hora ficaram `OK`.
- A console exibiu o erro real `O Windows não pôde concluir a instalação`; portanto, Windows/OOBE ainda não está homologado.
- A inspeção offline confirmou `winload.efi`, OOBE e BCD na partição EFI. A causa operacional adicional é que o checkpoint baseline mantém o `.avhdx` ativo bloqueado, impedindo carregar o hive do disco ativo enquanto ele permanece conectado à cadeia de snapshots.
- O disco ativo foi restaurado no controlador SCSI 0:0. Nenhum checkpoint foi removido ou mesclado.

EVIDENCE: `hyperv-boot-verification.json` → heartbeat e serviços de integração `OK` (`artifacts\external-proof\evidence\hyperv-boot-verification.json`).
EVIDENCE: console VMConnect → erro de conclusão do Windows Setup/OOBE (sessão 2026-12-12).
EVIDENCE: `guest-offline-diagnostic.json` → `winloadEfiPresent=true`, `efiBcdPresent=true`, `oobePresent=true`, `mutationPerformed=false` (`artifacts\external-proof\evidence\guest-offline-diagnostic.json`).
EVIDENCE: `hyperv-disk-restored.json` → `.avhdx` em SCSI 0:0 (`artifacts\external-proof\evidence\hyperv-disk-restored.json`).

## Não verificado

- OOBE do Windows concluído sem erro.
- Windows guest pronto para uso na VM.
- Claude Desktop instalado dentro da VM.
- EV1–EV12.

Esses itens continuam `NOT_TESTED`/`BLOCKED_EXTERNAL` até haver evidência real dentro da VM; nenhum foi promovido.
