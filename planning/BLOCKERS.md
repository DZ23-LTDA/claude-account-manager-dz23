# Bloqueios V3

| ID | Bloqueio reproduzível | Impacto | Responsável/desbloqueio | Estado |
|---|---|---|---|---|
| EXT-CLAUDE | `Get-AppxPackage` e `Get-Command claude-desktop.exe` não encontram Claude nesta sessão | Impede E1–E5, isolamento e login | Dono instala/autoriza Claude de teste; agente usa somente raiz isolada | ⚠️ aberto |
| EXT-MANUAL | VIA-03/VIA-04/E4 exigem contas autorizadas e confirmação do dono | Impede requisitos M N1 | Dono executa roteiro sem compartilhar credenciais | ⚠️ aberto |
| TOOL-P5 | Pester 5 e PSScriptAnalyzer não estão instalados localmente | QA-01 local incompleto; Pester 3 é apenas baseline compatível | Instalar versões fixadas ou obter artefato CI | ⚠️ aberto |
| NUC-ROOT | Caminhos do núcleo/GUI ainda são fixos em LocalAppData/UserProfile | Bloqueia NUC-01 e todo G1 | Implementar `-DataRoot`, teste de isolamento e reconciliação de docs | ⬜ próximo |
| SEC-HANDLE | Operações críticas ainda são baseadas em caminhos, sujeitas a TOCTOU | Bloqueia QUI/RST/SEG de alto risco | Implementar/restringir helper handle-safe e testes Windows; registrar risco residual | ⬜ aberto |
| N2-DIST | Sem VM limpa, certificado Authenticode e endpoint | Bloqueia INS-06/07, UPD-08 e G7 | Decisão/autorização externa do proprietário | ⚠️ N2 |
