# Política de suporte

O projeto é experimental até atingir `USO_PROPRIO_VALIDADO` no Gate G4. A compatibilidade depende da versão do Claude Desktop, Windows e do método de autenticação efetivamente testados.

Ao reportar um problema, inclua versão do projeto, Windows, PowerShell, versão do Claude, comando reproduzível e resultado sanitizado. Não envie tokens, cookies, backups ou logs brutos.

Problemas de segurança devem seguir `SECURITY.md`. Não há promessa de suporte para bypass de políticas do Claude, múltiplas contas não autorizadas, builds sem homologação, Windows não testado ou distribuição pública antes do Gate G7.

## Política de vulnerabilidades e compatibilidade (SUP-04)

- Vulnerabilidade crítica: triagem inicial em até **24 h** após recebimento de um relatório suficiente; manter o canal de contato e o impacto sanitizados.
- Mitigação alvo: publicar contenção, orientação ou correção em até **72 h**, quando tecnicamente possível; se não for possível, registrar a exceção e a próxima revisão.
- Não enviar tokens, cookies, credenciais, backups ou logs brutos. O relatório deve conter apenas reprodução mínima e dados sanitizados.
- A compatibilidade deve ser reavaliada a cada release do Claude Desktop e antes de liberar uma nova release do DZ23. Mudança de versão sem smoke/VIA-05 aprovado mantém o estado bloqueado.
- Estes são prazos-alvo de processo, não promessa de disponibilidade nem prova de suporte a versões não testadas.
