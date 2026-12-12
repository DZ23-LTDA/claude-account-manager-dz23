# V4 — auditoria inicial de mecanismos oficiais

Data da consulta: 2026-12-12. Este documento é uma investigação de viabilidade, não um
resultado de homologação nem autorização para alterar o Claude Desktop.

## Constatações

1. Claude Desktop suporta servidores MCP locais por extensões desktop (`.mcpb`) e conectores
   remotos. A documentação oficial descreve instalação, configuração sensível em armazenamento
   seguro do sistema e diagnóstico de logs. Fonte: [Getting Started with Local MCP Servers on
   Claude Desktop](https://support.claude.com/en/articles/10949351-getting-started-with-local-mcp-servers-on-claude-desktop).
2. Conectores remotos são mediados pela infraestrutura da Anthropic, exigem URL pública HTTPS e
   possuem autenticação/permissões próprias; isso não é um canal para trocar o modelo de
   inferência do Claude Desktop. Fonte: [custom connectors using remote MCP](https://support.claude.com/en/articles/11175166-get-started-with-custom-connectors-using-remote-mcp).
3. A documentação do Claude Code distingue superfícies que aceitam provedores de terceiros,
   como terminal/IDE, das demais superfícies. Também informa que Chrome não está disponível
   pelo Claude Code configurado exclusivamente com provedores de terceiros. Fonte: [Claude Code
   overview](https://code.claude.com/docs/en/overview) e [Claude Code with Chrome](https://code.claude.com/docs/en/chrome).
4. A documentação de conformidade exige que o binário do Claude Code seja instalado e executado
   como publicado, sem remover ou restringir métodos de autenticação. Isso reforça a restrição
   V4 de não modificar binários nem intermediar credenciais de assinatura. Fonte: [Legal and
   compliance](https://code.claude.com/docs/en/legal-and-compliance).
5. Anthropic documenta Claude em Amazon Bedrock com várias ferramentas, mas também enumera
   diferenças: agent infrastructure/MCP connector e browser/computer-use toolsets não devem ser
   assumidos como equivalentes. Fonte: [Claude on Amazon Bedrock](https://docs.anthropic.com/en/api/claude-on-amazon-bedrock).
6. A documentação atual da Anthropic também descreve o **Claude Desktop on third-party (3P)**:
   a aplicação pode rotear a inferência para um provedor configurado, incluindo um gateway LLM
   próprio, e pode coexistir com a experiência Enterprise durante uma migração. Isso confirma
   a existência de um mecanismo oficial de terceiros, mas não confirma suporte para a instalação
   legada deste computador, nem que qualquer modelo arbitrário seja aceito. Fontes: [Move from
   Claude Enterprise to Claude Desktop on a cloud provider](https://support.claude.com/en/articles/18426225-move-from-claude-enterprise-to-claude-desktop-on-a-cloud-provider),
   [Compare cloud providers](https://support.claude.com/en/articles/18466110-compare-cloud-providers)
   e [Built-in browser now available on third-party](https://claude.com/changelog/desktop-3p-built-in-browser).

## Decisão provisória

Há viabilidade oficial documentada para o Claude Desktop on 3P com provedor/gateway configurado,
além das extensões/conectores MCP. Isso corrige a conclusão anterior de que não havia mecanismo
oficial. Ainda não há prova local de que a instalação legada e a versão em execução deste
computador exponham o modo 3P, nem de que DeepSeek, Qwen, Gemini ou Ollama cumpram o contrato
exigido pelo gateway. As células de uso real permanecem `BLOCKED_BY_EXTERNAL_DEPENDENCY`/
`NOT_TESTED`, não `ADAPTED`, até EV1–EV6 autorizados e reproduzidos.

O próximo experimento autorizado é inventariar uma instalação real e comparar, por perfil, as
superfícies oficiais disponíveis. Nenhuma configuração real, credencial ou processo do usuário
foi tocado nesta auditoria.

EVIDENCE: fontes oficiais acima -> Claude Desktop on 3P/gateway e limites documentados; prova de
viabilidade/paridade nesta instalação e com os modelos-alvo ainda ausente.
