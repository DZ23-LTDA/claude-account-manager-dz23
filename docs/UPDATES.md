# Política de atualizações / Update policy

**Data do registro desta política:** 2026-12-11
**Escopo:** Claude Desktop e Claude Contas DZ23 no Windows.
**Regra de evidência:** a data acima registra esta política; não é uma data de
publicação da fonte externa. Nenhuma disponibilidade, versão ou comportamento externo
foi presumido sem verificação específica.

## Política por canal

| Canal relevante | Fonte oficial de referência | Data da referência | Controle do DZ23 | Política observável |
|---|---|---|---|---|
| Microsoft Store / pacote MSIX do Claude Desktop, quando aplicável | [Microsoft Learn — MSIX](https://learn.microsoft.com/windows/msix/) | 2026-12-11 (referência registrada; conteúdo externo não consultado nesta mudança) | **Não controlável pelo DZ23** | O Windows/Store pode administrar o pacote. O DZ23 não chama a Store, não substitui o pacote e não promete impedir uma atualização externa. Após uma mudança observada, o fluxo deve executar o smoke/VIA-05 antes de liberar múltiplos perfis. |
| Download oficial do Claude Desktop | [Claude — download oficial](https://claude.ai/download) | 2026-12-11 (referência registrada; disponibilidade não verificada nesta mudança) | **Não controlável pelo DZ23** | A página oficial é apenas a referência do canal. O DZ23 não baixa nem instala por ela, não afirma qual mecanismo de atualização a instalação usa e não promete controlar ou reverter uma atualização do Claude. |
| Instalação legada ou outro pacote local do Claude Desktop | [Claude — download oficial](https://claude.ai/download) | 2026-12-11 (referência registrada; variante não verificada nesta mudança) | **Não controlável pelo DZ23** | A presença de um executável local não prova o canal nem a política de atualização. O DZ23 usa o launcher disponível, detecta mudança de versão quando possível e bloqueia o fluxo dependente de compatibilidade quando o smoke não pode ser validado. |
| Atualização do próprio Claude Contas DZ23 | [Política local `claude-contas.ps1`](../claude-contas.ps1) e [código-fonte do projeto](https://github.com/DZ23-LTDA/claude-account-manager-dz23) | 2026-12-11 (estado deste commit) | **Controlável somente quando um canal DZ23 assinado for provisionado** | Nesta distribuição o canal remoto DZ23 está **indisponível**. CLI e GUI falham de forma segura; nenhum script remoto é executado e o botão permanece desativado. |

### Aviso ao usuário

> **Atualização externa não controlável pelo DZ23:** o Claude Desktop pode ser
> atualizado pelo canal de instalação usado no Windows (por exemplo, Store/MSIX ou
> distribuição oficial). O DZ23 não controla esse atualizador, não altera o binário e
> não garante rollback. Se a versão mudar, execute o autoteste/VIA-05 antes de abrir
> múltiplos perfis. A atualização remota do próprio DZ23 está indisponível nesta
> distribuição.

The Claude Desktop updater is **external to and not controllable by DZ23**. DZ23 does
not replace the binary or promise rollback. If the observed version changes, run the
smoke/VIA-05 check before opening multiple profiles. The DZ23 remote update channel is
unavailable in this distribution.

## Limites e procedimento futuro

Não use `irm`, `iwr`, `curl` ou `iex` apontando para scripts remotos. Quando houver um
canal DZ23 provisionado, a atualização deverá aceitar somente um pacote de release
publicado, comparar tamanho e SHA-256 com o manifesto, validar metadados e assinatura,
e instalar transacionalmente com rollback. Falha de rede, hash divergente, assinatura
ausente ou versão inválida deve preservar a instalação atual.

Até esse canal existir, use um pacote local de release e confira
`SHA256SUMS`, `SBOM.cdx.json` e `PROVENANCE.json` antes de qualquer distribuição interna.

## Estado de implementação do canal DZ23

O núcleo offline de atualização já implementa e testa:

- manifesto `DZ23-UPDATE-1` com canal, versão monotônica, validade e `keyId`;
- rejeição de downgrade, expiração, chave revogada, caminhos inseguros e artefatos duplicados;
- validação de tamanho, SHA-256 e política Authenticode;
- staging, health check pré-troca, troca atômica e rollback pós-troca;
- bloqueio de marcadores de chave de teste no código de produção.

O canal remoto permanece desativado até existir um pacote de produção publicado pela
DZ23, uma chave pública confiável embutida no produto, assinatura verificável e
artefatos `SHA256SUMS`, `SBOM.cdx.json` e `PROVENANCE.json`. Os testes offline não
promovem automaticamente o canal nem provam a existência de uma release assinada.
