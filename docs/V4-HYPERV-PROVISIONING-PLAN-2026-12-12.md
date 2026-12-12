# V4 — provisionamento Hyper-V autorizado — 12/12/2026

## Escopo aprovado

O adendo executivo do proprietário autoriza a criação da VM dedicada `DZ23-V4-EV`, seus discos, checkpoints e dependências, sem reiniciar o host físico, alterar VMs de outros projetos, copiar credenciais reais ou modificar a instalação real do Claude Desktop.

Fase atual: `V4-G0` / preparação do ambiente isolado.

## Estado verificado

- A sessão normal não é administrativa (`IsAdmin=False`).
- O preflight elevado anterior confirmou Hyper-V no host `THINK-M920Q`, 6 processadores lógicos e aproximadamente 68,5 GB de memória.
- Não existe VM `DZ23-V4-EV`.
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
4. valida existência e extensão `.iso` da mídia;
5. reutiliza somente uma VM autorizada na raiz esperada;
6. usa o `Default Switch` existente por padrão, sem criar ou alterar switch compartilhado;
7. cria VM Generation 2 com 4 vCPU, 16 GiB de RAM e VHDX dedicado de 100 GiB;
8. habilita Secure Boot e anexa a ISO;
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

Executar o provisionador em PowerShell elevado, apontando para a mídia real já validada. O script aplica o índice 4 (Windows 11 Pro) diretamente dos arquivos SWM em um VHDX dedicado, sem modificar `D:\`:

```powershell
Set-Location 'C:\Users\lmpra\projetos\Claude Account Manager DZ23\DZ23-V2'
& .\tools\Invoke-V4HyperVProvision.ps1 -MediaRoot 'D:\' -VMRoot 'E:\DZ23-V4-EV' -ImageIndex 4 -Apply
```

Essa é a etapa administrativa que cria o VHDX e a VM. O host não é reiniciado, a mídia é somente leitura, a VM permanece desligada ao final e a instalação real do Claude Desktop não é tocada. Depois que a VM existir, a homologação EV1–EV12 poderá prosseguir isoladamente.

## Não verificado

- VM criada e inicializada.
- Windows instalado na VM.
- Claude Desktop instalado dentro da VM.
- EV1–EV12.

Esses itens continuam `NOT_TESTED`/`BLOCKED_EXTERNAL` até haver evidência real dentro da VM; nenhum foi promovido.
