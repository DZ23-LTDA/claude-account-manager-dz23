# Backup e restauração de perfis

Este procedimento cobre os backups protegidos criados pelo Claude Contas. O artefato atual usa a extensão `.dzbackup`; ele não é um ZIP legível diretamente por outro programa.

## Criar backup
1. Feche a instância do perfil pelo menu do Claude na bandeja do Windows.
2. Não abra o perfil novamente até a operação terminar.
3. Abra `Claude Contas - Painel`, selecione o perfil e escolha `Criar backup protegido`.
4. O arquivo será salvo em `%LOCALAPPDATA%\ClaudeContas\backups`.

O backup é montado em memória, verifica se o perfil continua fechado, registra tamanho e SHA-256 por arquivo, reabre o ZIP interno e verifica o conteúdo contra o manifesto antes de publicar o arquivo final. Antes da publicação, o conteúdo é protegido com DPAPI no escopo `CurrentUser`; o arquivo parcial é removido se a publicação falhar. O formato v3 inclui manifesto por arquivo e ID GUID estável do perfil. O limite de criação é 50.000 entradas, 10 GB descompactados, 64 MiB compactados e profundidade máxima de 64 níveis.

Por padrão, caches e logs dispensáveis não entram no backup: `Cache`, `Code Cache`, `GPUCache`, `DawnCache`, `Crashpad`, `logs`, `blob_storage` e `CacheStorage`. Esses diretórios são recriados pelo aplicativo quando necessário; dados de autenticação, conversas e configurações fora dessa lista continuam incluídos.

Na restauração, o arquivo inteiro é autenticado antes do staging. O fluxo limita 50.000 entradas, 10 GB expandidos, profundidade de 64 níveis e razão de expansão de 1.000:1; verifica espaço livre antes e durante a extração e aborta se o espaço reservado para o staging deixar de estar disponível.

O backup protegido só pode ser aberto pelo mesmo usuário Windows que o criou, no ambiente em que a proteção DPAPI estiver disponível. Não envie o arquivo para outro usuário esperando que ele consiga restaurá-lo. O conteúdo inclui dados locais de autenticação, cookies, histórico e configurações.

## Restaurar
1. Feche completamente o Claude do perfil e não o abra até a operação terminar.
2. Selecione o perfil no painel e escolha `Restaurar backup protegido`.
3. Selecione um arquivo `.dzbackup` dentro da pasta gerenciada de backups.
4. Confirme a operação.
5. O arquivo é desbloqueado pelo DPAPI do usuário atual, validado e extraído em uma pasta de estágio. O conteúdo v3 é verificado por tamanho e SHA-256 antes da troca.
6. A pasta atual será preservada ao lado do perfil como `.pre-restore-<timestamp>-<id>`.

## Compatibilidade
O restaurador aceita formatos internos v1, v2 e v3 dentro de um `.dzbackup` protegido. Backups v1 antigos não contêm hashes por arquivo; backups v2 contêm hashes mas não ID estável; ambos passam pelas verificações estruturais e de caminho. Backups v2/v3 permitem verificação de integridade por arquivo. Um ZIP legado sem a proteção atual não é aceito por este fluxo; use uma versão anterior em ambiente isolado, se essa recuperação for necessária.

## Segurança
Os arquivos de backup contêm dados locais de autenticação, cookies, histórico e configurações. A proteção DPAPI vincula o artefato ao usuário Windows atual e faz o fluxo falhar se o arquivo for alterado ou não puder ser desbloqueado. Ainda assim, guarde-o em armazenamento com ACLs restritas; nunca envie por e-mail, chat, issue ou armazenamento público.

### Limite de exclusão mútua
O lock do gerenciador coordena as operações iniciadas por esta distribuição. **Não há garantia de exclusão mútua contra o Claude ou qualquer aplicativo externo** que escreva no perfil ao mesmo tempo. Por isso, feche o Claude e outros aplicativos que possam usar o perfil antes de criar ou restaurar um backup; se uma alteração externa for detectada durante a operação, ela será bloqueada ou a operação abortará sem publicar o resultado parcial.

A restauração rejeita caminhos absolutos, `..`, caminhos com unidade, ADS, nomes reservados do Windows, caracteres inválidos, colisões de maiúsculas/minúsculas ou Unicode normalizado, links simbólicos e atributos reparse.

## Recuperação
A pasta anterior é preservada após a restauração. Não apague a pasta `.pre-restore-*` até confirmar que o Claude abriu corretamente e que as conversas/configurações esperadas estão presentes. Se a troca falhar, o sistema tenta restaurar automaticamente a pasta original; se não conseguir, informa o local em que os dados foram preservados para recuperação manual. O journal em `%LOCALAPPDATA%\ClaudeContas\restore-journals` permite a recuperação de uma interrupção entre a troca das pastas e o próximo início do gerenciador.
