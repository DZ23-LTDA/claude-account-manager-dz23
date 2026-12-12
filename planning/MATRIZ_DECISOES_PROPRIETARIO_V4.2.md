# MATRIZ DE DECISÕES DO PROPRIETÁRIO — V4.2

Data: 12/12/2026. Acompanha o Plano Master V4.2 e o Goal Master V4.2.
As decisões D1 a D6 são do V3 e estão em `planning/DECISIONS.md`; não são repetidas aqui.

## Como ler

- **Default permitido**: decisão rotineira e reversível. Sem resposta, o executor aplica o default e registra.
- **Aprovação expressa**: reduz escopo, aceita risco relevante, altera o objetivo ou limita a arquitetura. Sem resposta, nada é assumido: o requisito afetado fica aberto e o gate não fecha.
- **Estado**: `PENDENTE`, `AGUARDA EVIDÊNCIA` (só pode ser respondida depois de um experimento), `RESPONDIDA` (com data e texto do proprietário).

As decisões abaixo foram respondidas pelo proprietário no Goal de Retomada de 12/12/2026. As escolhas que dependem de evidência continuam condicionadas ao experimento indicado; nenhuma limitação foi aceita antecipadamente.

## Decisões de aprovação expressa

### D7 — Arquitetura de instâncias de inferência
- **Pergunta:** uma instância com um gateway e vários modelos, ou várias instâncias simultâneas?
- **Opções:** (a) várias instâncias por diretório de dados independente; (b) várias instâncias por usuário do Windows separado; (c) várias instâncias em máquina virtual; (d) instância única com gateway compartilhado e vários modelos; (e) combinação.
- **Evidência necessária antes:** EV4 e EV11.
- **Recomendação do executor:** nenhuma antes da evidência. Um gateway único é aceitável e pode ser preferível; não é limitação definitiva sem esta decisão.
- **Afeta:** V4-PRE-03, V4-PRF-08, V4-PRF-09, gate V4-G2.
- **Se não decidir:** V4-G2 não fecha; segue o trabalho que não depende da arquitetura.
- **Resposta do proprietário:** priorizar múltiplas instâncias simultâneas de contas autenticadas e inferência; escolher a arquitetura definitiva após EV4 e EV11.
- **Estado:** RESPONDIDA — condicionada à evidência EV4/EV11.

### D8 — Mecanismos autorizados
- **Pergunta:** confirma a lista de permitido e proibido, e autoriza ou não o uso de comportamento não documentado do app?
- **Permitido proposto:** configuração documentada pela Anthropic; diretórios de dados separados; MCP, Skills e plugins pelos caminhos oficiais; gateway local acessado por configuração oficial.
- **Proibido, sem exceção:** os nove invariantes de preservação absoluta (seção 2 do plano).
- **A decidir:** chaves de configuração e opções de linha de comando existentes e não documentadas. Opções: (a) nunca; (b) caso a caso, com ADR e aviso de que pode quebrar; (c) liberado para provas, proibido em produção.
- **Recomendação do executor:** (b).
- **Afeta:** EV4, V4-VIA-04, V4-PRF-01.
- **Se não decidir:** vale só o permitido; nada não documentado é usado.
- **Resposta do proprietário:** autorizar mecanismos oficiais e investigar alternativas não documentadas em ambiente isolado, sem violar preservação, autenticação, segurança e conformidade.
- **Estado:** RESPONDIDA.

### D9 — Limiares de equivalência para tarefas que dependem do modelo
- **Pergunta:** que resultado promove uma capacidade a equivalente?
- **Proposta:** ao menos 20 execuções; taxa a no máximo 5 pontos percentuais da linha de base Claude; nunca abaixo de 90%; entre 50% e esse critério é `PARTIAL`; resultado a menos de 10 pontos do limiar dobra a amostra. Infraestrutura e segurança não entram aqui: exigem 100%.
- **Alternativas:** limiar mais rígido (mais execuções e mais custo) ou limiar por funcionalidade.
- **Aviso:** os números são julgamento do executor, não medida.
- **Afeta:** V4-PAR-10, 11, toda linha de classe M.
- **Se não decidir:** as execuções são registradas, e nenhuma linha de classe M é promovida a equivalente.
- **Resposta do proprietário:** infraestrutura e segurança exigem 100%; qualidade dos modelos será medida contra a linha de base Claude conforme o Plano V4.2.1.
- **Estado:** RESPONDIDA — limiar operacional continua o protocolo do plano até medição.

### D11 — Nível de isolamento
- **Pergunta:** separação de pastas basta, ou é exigido isolamento real?
- **Fato:** no mesmo usuário do Windows, um MCP malicioso em um perfil alcança os dados dos outros.
- **Opções:** (a) separação para tudo; (b) separação para chat e arquivos, e usuário do Windows separado ou máquina virtual para automação de navegador e de desktop com modelo externo; (c) isolamento real para todo perfil de inferência.
- **Recomendação do executor:** (b). Nas provas, automação já roda só em ambiente isolado, independentemente desta decisão.
- **Afeta:** V4-SEG-03, V4-SEG-06, V4-TOOL-06, D7.
- **Se não decidir:** vale o mais restritivo para automação (ambiente isolado); V4-SEG-03 fica aberto.
- **Resposta do proprietário:** exigir isolamento real para perfis de inferência com ferramentas sensíveis; separação de pastas não é isolamento de segurança.
- **Estado:** RESPONDIDA.

### D13 — Conformidade
- **Pergunta:** aceita prosseguir, e em que âmbito, sabendo que a Anthropic não suporta modelos não Claude por gateway e que os termos não trazem posição clara para uso individual?
- **Opções:** (a) uso próprio com aviso, sem distribuição até haver posição dos termos; (b) uso próprio e distribuição com aviso; (c) não prosseguir sem posição dos termos.
- **Evidência necessária antes:** V4-PRE-02.
- **Recomendação do executor:** (a).
- **Afeta:** V4-PRE-02, V4-DOC-02, gates V4-G2 e V4-G9.
- **Se não decidir:** provas em ambiente de teste continuam; nenhum uso com conta ou dado real e nenhuma publicação.
- **Resposta do proprietário:** autorizar provas para uso próprio, condicionadas à conformidade; distribuição pública depende de avaliação correspondente.
- **Estado:** RESPONDIDA — condicionada à evidência de conformidade.

### D16 — Orçamento de custo
- **Pergunta:** há autorização para gerar custo com provedores, e com que teto?
- **Default sem resposta:** zero. Só modelos locais e camadas gratuitas.
- **Informar, se autorizar:** teto por provedor e por mês; quem insere as chaves no cofre.
- **Afeta:** V4-GW-23, seção 1.5 do plano, tamanho das amostras de D9.
- **Resposta do proprietário:** orçamento inicial R$ 0; não gerar custos sem nova autorização.
- **Estado:** RESPONDIDA.

### D18 — Reuso de projetos
- **Pergunta:** o que reutilizar dos repositórios DZ23 e de terceiros?
- **Candidatos:** dz23-subagents-universal-mcp, dz23-arsenal, LiteLLM, OmniRoute e outros que a ADR identificar.
- **Evidência necessária antes:** V4-PRE-07 (compatibilidade, licença, segurança, manutenção, custo).
- **Afeta:** V4-GW-01, V4-G3.
- **Se não decidir:** nenhuma dependência é incorporada.
- **Resposta do proprietário:** autorizar decisões técnicas rotineiras de reuso de código open source após auditoria de licença, segurança, manutenção e compatibilidade.
- **Estado:** RESPONDIDA — sem incorporar dependência antes da auditoria.

### D19 — Aceite de limitações comprovadas
- **Pergunta:** para cada limitação que sobreviver ao protocolo de diagnóstico, o proprietário aceita, pede mais investigação ou muda o objetivo?
- **Regra:** uma decisão por limitação, nunca em bloco. Cada aceite cita o requisito que deixa de ser exigido e a linha da matriz.
- **Já conhecidas por documentação, aguardando aceite:** acesso ao histórico sincronizado; acesso a projetos e memória da conta; conectores da conta; itens distribuídos pela organização; ambientes de nuvem do Code; Remote Control.
- **Afeta:** qualquer requisito que se torne impossível; uso de `NOT_APPLICABLE`.
- **Se não decidir:** o requisito continua aberto e o gate não fecha.
- **Resposta do proprietário:** não aceitar antecipadamente nenhuma perda funcional; investigar cada limitação e apresentar evidências para decisão individual.
- **Estado:** RESPONDIDA — nenhum item promovido a `NOT_APPLICABLE`.

## Decisões com default permitido

| ID | Decisão | Default | Alternativas | Afeta | Estado |
|---|---|---|---|---|---|
| D10 | Peso de `PARTIAL` na pontuação ponderada | 0,5 | Outro valor entre 0 e 1 | Seção 8 do plano. Não altera a paridade estrita | RESPONDIDA |
| D12 | Ambiente para Cowork com MSIX | Máquina virtual; a instalação legada do M920q não é trocada | Outra máquina física | V4-PRE-08, EV7 | RESPONDIDA |
| D14 | Modelos iniciais, com ID exato | Priorizar DeepSeek, Qwen, Gemini, Ollama Local, Ollama Cloud e OpenRouter; registrar ID exato | Lista do proprietário | Toda evidência de classe M | RESPONDIDA |
| D15 | Onde rodar provas com instância real | Ambiente separado das contas reais; a pasta `Claude-3p` real nunca é escrita pelo agente | — | EV1 a EV12 | RESPONDIDA |
| D17 | Tipo de ambiente isolado | Preparar máquina virtual Windows quando tecnicamente disponível, sem custos ou mudanças perigosas | Usuário do Windows separado na mesma máquina | V4-PRE-08, V4-SEG-06 | RESPONDIDA — disponibilidade ainda precisa ser verificada |

Mesmo com default, estas decisões são apresentadas ao proprietário e o default aplicado é registrado com data.

## O que o proprietário precisa fornecer, além das decisões

| Item | Para quê |
|---|---|
| Lista dos conectores, Skills, MCPs e automações que usa hoje nas contas | Inventário (V4-PRE-04) e equivalentes de B-função (V4-TOOL-09 a 11) |
| Execução dos roteiros manuais: E1 do V3 e EV1 a EV12 | Gate V4-G1 |
| Ambiente isolado ou autorização para criá-lo | V4-PRE-08 |
| Chaves de provedor inseridas por ele no cofre do Windows, se D16 autorizar | Provas com modelo externo |
| Revisor independente (outra IA ou pessoa) | Revisões exigidas pelos gates |

## Registro

Cada resposta é copiada para `planning/DECISIONS.md` com data, texto do proprietário e os requisitos afetados, e o estado nesta matriz muda para `RESPONDIDA`. Uma resposta pode ser revista; a revisão cita a anterior.

## Registro de retomada — 12/12/2026

Fonte: `GOAL DE RETOMADA — CLAUDE ACCOUNT MANAGER DZ23 V4.2.1`, fornecido pelo proprietário nesta sessão.

- D7: prioridade para múltiplas instâncias simultâneas; arquitetura definitiva após EV4/EV11.
- D8: mecanismos oficiais e alternativas não documentadas somente em ambiente isolado, preservando os invariantes.
- D9: infraestrutura/segurança a 100%; qualidade comparada à linha de base Claude.
- D10: peso 0,5 para `PARTIAL` somente na métrica ponderada.
- D11: isolamento real obrigatório para ferramentas sensíveis.
- D12: investigar Cowork com MSIX em VM isolada.
- D13: uso próprio condicionado à conformidade; distribuição pública depende de avaliação.
- D14: priorizar DeepSeek, Qwen, Gemini, Ollama Local, Ollama Cloud e OpenRouter.
- D15: provas separadas das contas reais.
- D16: orçamento inicial R$ 0; nenhum custo sem autorização.
- D17: autorizar preparação de ambiente isolado/VM sem custos ou mudanças perigosas.
- D18: reuso open source autorizado somente após auditoria completa.
- D19: nenhuma perda funcional aceita antecipadamente; decisão individual após evidência.
