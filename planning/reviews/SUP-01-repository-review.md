# SUP-01 — revisão de repositório, licença, versão e histórico

- Data: 2026-12-11
- Revisor: Codex (self-verified por teste estático e revisão do estado Git)
- Critério: histórico Git presente, licença identificável, versão SemVer coerente com o núcleo e changelog verdadeiro; notas antigas precisam estar explicitamente marcadas como históricas.

## Resultado

**DOCUMENTO_RECONCILIADO_COM_LIMITACOES**

O núcleo declara `2.5.0`, o changelog agora começa pela distribuição 2.5.0, e as notas 2.4.1/2.4.2 dos READMEs foram marcadas como históricas. A licença MIT permanece publicada. O projeto mantém histórico Git e não trata o changelog como evidência de testes de runtime.

## Limitações

- O changelog histórico contém relatos antigos de testes que não são reutilizados como evidência V3; os gates V3 exigem comandos e artefatos próprios.
- A existência de histórico, licença e changelog não prova prontidão de release, instalação em máquina limpa ou isolamento real de contas.
- O artefato público ainda precisa passar pelo CI após esta reconciliação documental.
