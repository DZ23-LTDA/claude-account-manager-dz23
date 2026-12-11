# Contributing

Obrigado por contribuir com o Claude Account Manager DZ23.

## Antes de abrir uma alteração

- Leia o `README.md`, `SECURITY.md` e o Plano Master V3.
- Não inclua credenciais, cookies, sessões Claude, caminhos pessoais, backups, logs reais ou arquivos `.env`.
- Use uma branch de desenvolvimento e commits convencionais (`feat:`, `fix:`, `security:`, `test:`, `docs:`, `ci:`).
- Execute o parser, os testes Pester e o PSScriptAnalyzer nas versões fixadas do workflow.

## Pull requests

Descreva o comportamento alterado, riscos, testes executados e limitações. Alterações que possam tocar processos Claude, perfis reais, credenciais, instaladores ou atualizadores exigem evidência específica e revisão de segurança.

O CI deve concluir sem falhas, skips obrigatórios ou verificações canceladas. Não use `continue-on-error` para esconder problemas.

## Segurança e privacidade

Use apenas raízes temporárias isoladas nos testes. Nunca encerre processos do proprietário, leia credenciais ou publique dados de autenticação. Vulnerabilidades devem seguir [SECURITY.md](SECURITY.md), não uma issue pública.
