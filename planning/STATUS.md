# NOT_RELEASE_READY

Projeto: Claude Account Manager DZ23 — plano V3. Nível alvo atual: N1 `USO_PROPRIO_VALIDADO`; N2 público não está autorizado nem desbloqueado.

## G0 — baseline

Estado: 🌗 em fechamento, com commit inicial pendente.

EVIDENCE: ambiente read-only -> Windows 11 Pro build 26300, PowerShell 7.7.0, Git 2.56.0, Pester 3.4.0, sem Claude Desktop e sem dotnet SDK (`planning/ENVIRONMENT-G0.json`).

EVIDENCE: geração V3 -> 104 requisitos extraídos do plano, todos `NOT_STARTED` (`planning/REQUIREMENTS.json`).

EVIDENCE: `powershell.exe -File tools/Test-Gate.ps1 -Synthetic` -> aprovação positiva e rejeição negativa verificadas, exit 0.

Decisões D1–D6 seguem os defaults do plano V3 e estão registradas em `planning/DECISIONS.md`. Nenhum requisito foi promovido a `VERIFIED`.

## Próxima fatia

➡️ NUC-01: adicionar raiz única configurável (`-DataRoot` ou equivalente), fazer todos os caminhos operacionais derivarem dela e criar teste comportamental em raiz temporária. A raiz real deve permanecer byte-a-byte inalterada.

## Riscos e limites

⚠️ Não há Claude Desktop instalado nesta máquina; E1–E5, isolamento, login e roteiros manuais não podem ser executados agora.

⚠️ O núcleo ainda usa caminhos fixos, operações path-based e teto legado de perfis; não é seguro alegar N1.

⚠️ Pester 5/PSScriptAnalyzer não estão instalados localmente; o CI existente ainda não gera artefatos de evidência nem fixa dependências completamente.

⚠️ Não existe EXE assinado, VM limpa, certificado ou endpoint; isso bloqueia N2, não o trabalho independente de N1.
