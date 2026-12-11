# Backup e restauração de perfis

## Criar backup
1. Feche a instância do perfil pelo menu do Claude na bandeja do Windows.
2. Não abra o perfil novamente até a operação terminar.
3. Abra `Claude Contas - Painel`, selecione o perfil e escolha `Criar backup ZIP`.
4. O arquivo será salvo em `%LOCALAPPDATA%\ClaudeContas\backups`.

O backup é criado em arquivo temporário, verifica se o perfil continua fechado, registra tamanho e SHA-256 por arquivo, reabre o ZIP gerado e verifica o conteúdo descompactado contra o manifesto antes de publicar o arquivo final. O formato v3 inclui manifesto por arquivo e ID GUID estável do perfil. O limite atual é 50.000 entradas, 10 GB descompactados e 5 GB compactados.

## Restaurar
1. Feche completamente o Claude do perfil e não o abra até a operação terminar.
2. Selecione o perfil no painel e escolha `Restaurar backup ZIP`.
3. Selecione um ZIP dentro da pasta gerenciada de backups.
4. Confirme a operação.
5. O ZIP é validado e extraído em uma pasta de estágio. O conteúdo v3 é verificado por tamanho e SHA-256 antes da troca.
6. A pasta atual será preservada ao lado do perfil como `.pre-restore-<timestamp>-<id>`.

## Compatibilidade
O restaurador aceita backups v1, v2 e v3. Backups v1 antigos não contêm hashes por arquivo; backups v2 contêm hashes mas não ID estável; ambos passam pelas verificações estruturais e de caminho. Backups v2/v3 permitem verificação de integridade por arquivo.

## Segurança
Os arquivos de backup contêm dados locais de autenticação, cookies, histórico e configurações. O ZIP não é criptografado. Guarde-o em armazenamento criptografado e com ACLs restritas; nunca envie por e-mail, chat, issue ou armazenamento público. SHA-256 detecta corrupção acidental, mas não autentica o autor do backup.

### Limite de exclusão mútua
O lock do gerenciador coordena as operações iniciadas por esta distribuição. **Não há garantia de exclusão mútua contra o Claude ou qualquer aplicativo externo** que escreva no perfil ao mesmo tempo. Por isso, feche o Claude e outros aplicativos que possam usar o perfil antes de criar ou restaurar um backup; se uma alteração externa for detectada durante a operação, ela será bloqueada ou a operação abortará sem publicar o resultado parcial.

A restauração rejeita caminhos absolutos, `..`, caminhos com unidade, nomes reservados do Windows, caracteres inválidos, colisões de maiúsculas/minúsculas e links simbólicos.

## Recuperação
A pasta anterior é preservada após a restauração. Não apague a pasta `.pre-restore-*` até confirmar que o Claude abriu corretamente e que as conversas/configurações esperadas estão presentes. Se a troca falhar, o sistema tenta restaurar automaticamente a pasta original; se não conseguir, informa o local em que os dados foram preservados.
