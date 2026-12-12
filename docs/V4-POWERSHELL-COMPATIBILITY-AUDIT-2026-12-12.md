# Auditoria de compatibilidade PowerShell V4 — 2026-12-12

## Resultado

Os scripts administrativos V4 foram auditados em Windows PowerShell 5.1 e PowerShell 7. O gate de mutação permanece administrativo e não foi contornado.

## Causas encontradas

1. `tools/Invoke-V4WindowsMediaValidation.ps1:56` usava `New-Item -LiteralPath`. O cmdlet `New-Item` expõe `-Path`, não `-LiteralPath`, causando `ParameterBindingException`/`NamedParameterNotFound`.
2. `tools/Invoke-V4WindowsMediaValidation.ps1:5` avaliava `$PSScriptRoot` na expressão default de parâmetro. No Windows PowerShell 5.1 isso falhou antes do corpo do script (`Split-Path` recebeu caminho vazio).
3. As mesmas duas classes de risco existiam no provisionador: `New-Item -LiteralPath` nas linhas de criação de diretório e `$PSScriptRoot` no default de `EvidencePath`.

## Correções seletivas

- `New-Item -LiteralPath` foi alterado para `New-Item -Path` somente nas chamadas de `New-Item`.
- `-LiteralPath` foi preservado em `Test-Path`, `Get-FileHash`, `Resolve-Path` e `Get-AuthenticodeSignature`, pois esses cmdlets expõem esse parâmetro nos dois runtimes auditados.
- O caminho padrão de evidência passou a ser calculado no corpo do script, depois de `$PSScriptRoot` estar disponível.
- `D:` é normalizado para `D:\` no validador.
- A consulta DISM usa `Get-ImageInfo /ImageFile:install.swm`; `/SWMFile` será reservado para aplicação de imagem dividida.

## Evidências

EVIDENCE: `pwsh -File tests\V4-WindowsMediaValidation.Tests.ps1` -> 5 passed, 0 failed.

EVIDENCE: `powershell.exe -File tests\V4-WindowsMediaValidation.Tests.ps1` -> 5 passed, 0 failed (Pester 3.4).

EVIDENCE: `pwsh -File tests\V4-PowerShellCompatibility.Tests.ps1` -> 4 passed, 0 failed.

EVIDENCE: `powershell.exe -File tests\V4-PowerShellCompatibility.Tests.ps1` -> 4 passed, 0 failed.

EVIDENCE: Pester 6.3.0 executado com os três arquivos V4 -> 13 passed, 0 failed, 0 skipped; os helpers de asserção usam escopo global de teste para permanecerem visíveis nos blocos `It` isolados do Pester 6.

EVIDENCE: `pwsh` e `powershell.exe` executaram o validador e pararam em `ADMIN_REQUIRED`, sem erro de binding; a execução elevada automática não criou JSON (`ELEVATED_EXIT=-196608`).

## Estado

`windows-media-validation.json` ainda não pode ser declarado válido porque o DISM exige elevação UAC real. Nenhuma VM, disco, rede, conta, sessão ou instalação do Claude foi alterada.
