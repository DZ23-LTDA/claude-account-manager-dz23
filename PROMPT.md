# Instalação assistida — Claude Contas DZ23 2.3.0

Este pacote é uma distribuição local baseada no projeto comunitário original, com alterações DZ23. **Não use comandos `irm | iex`, URLs raw do repositório original ou scripts baixados fora deste ZIP.** A atualização remota está desabilitada até existir um repositório DZ23 próprio com releases revisadas.

## Prompt para agente local (Codex / Claude Code / Cursor)

```text
Quero instalar o Claude Contas DZ23 2.3.0 usando EXCLUSIVAMENTE os arquivos deste ZIP já extraído.

1. Leia README.pt-BR.md, SECURITY.md e docs/WINDOWS-VALIDATION.md.
2. Inspecione install.ps1, claude-contas.ps1 e claude-contas-gui.ps1 antes de executar.
3. Confirme Windows 10/11, PowerShell 5.1 e Claude Desktop instalado.
4. Não baixe scripts do repositório upstream, não execute irm/iex, não altere políticas de execução, não apague perfis e não encerre instâncias Claude sem autorização.
5. Execute os testes estáticos locais disponíveis. Se não houver Windows, WPF ou PowerShell, declare BLOCKED_BY_EXTERNAL_DEPENDENCY.
6. Oriente o usuário a clicar com o botão direito em install.ps1 e escolher Executar com o PowerShell.
7. Após instalar, valide o atalho Claude Contas - Painel, execute Diagnóstico e Autoteste com o usuário acompanhando.
8. Não declare pronto para produção sem completar a matriz docs/WINDOWS-VALIDATION.md e registrar as evidências.
9. Preserve sessões, históricos e diretórios existentes. Operações destrutivas exigem confirmação explícita.
```

## Instalação manual

1. Extraia o ZIP inteiro para uma pasta local.
2. Tenha o Claude Desktop instalado e aberto ao menos uma vez.
3. Clique com o botão direito em `install.ps1` e selecione **Executar com o PowerShell**. Não precisa executar como administrador.
4. Siga as perguntas no terminal.
5. Abra **Claude Contas - Painel** no menu Iniciar.
6. Execute **Diagnóstico** e **Autoteste**.
7. Faça login em cada perfil extra individualmente.

## Limites conhecidos

- A separação depende do comportamento interno do Claude Desktop com `--user-data-dir`, que pode mudar sem aviso.
- O painel WPF e o núcleo 2.3.0 precisam de validação em Windows real; veja `docs/WINDOWS-VALIDATION.md`.
- Login Google, magic link e SSO precisam de testes separados.
- Atualização remota está desabilitada; use somente um novo ZIP DZ23 verificado.
