# CHANGELOG — V4.1 PARA V4.2

Data: 12/12/2026. Origem: revisão independente do Plano Master V4.1 (8,8/10) e do Goal Master V4.1 (9,0/10).
Documentos alterados: Plano Master e Goal Master. Documento novo: Matriz de Decisões do Proprietário.
Nada foi alterado no código, nas sessões, no V3, nos adendos, em `REQUIREMENTS*.json`, em `STATUS.md` ou nos checkpoints.

## 1. Correções da revisão e onde entraram

| # | Correção pedida | Plano V4.2 | Goal V4.2 |
|---|---|---|---|
| 1 | Objetivo: modelos externos com todas as funcionalidades recuperáveis; inventário completo no denominador; não confundir limitação com não investigado | 1.1, 1.3 (lista "ainda não investigado"), 8 | 1, 8 |
| 2 | Preservação absoluta como gate eliminatório | 2 (PA-1 a PA-9) | 2, 5 |
| 3 | Múltiplas instâncias: não aprovar D7 antes de investigar | EV4, EV11, V4-VIA-12, V4-PRE-03, V4-PRF-08 e 09 | 3, 10 |
| 4 | Cowork como prova inicial | EV7, V4-VIA-07, V4-PRE-08; V4-AGT-02 sobe para N1; V4-AGT-05 e 06 | 5, 10 |
| 5 | Computer Use e navegador antecipados | EV8, EV9, V4-VIA-08 e 09; V4-TOOL-03, 06 e 08; V4-SEG-06 | 5, 10 |
| 6 | Classe B revisada | 3.1 (B-função e B-acesso), EV12, V4-VIA-13, V4-TOOL-05, 09, 10, 11, V4-PAR-13 | 1 |
| 7 | Provedores iniciais e custo | 1.5, V4-GW-23, D14, D16 | 5 |
| 8 | Não encerrar a investigação cedo | 6.1 (doze passos), V4-VIA-14 | 8, 11 |
| 9 | Reuso dos projetos DZ23 e de terceiros | V4-PRE-07, D18 | 5 |
| 10 | Confiabilidade separada de qualidade | 7.1, 7.2, V4-PAR-10, 11, 12 | 7 |
| 11 | Matriz aprimorada | 8 (dez dimensões, duas pontuações), V4-PAR-08 e 09, V4-DOC-06 | 7, 12 |
| 12 | Segurança do gateway | V4-GW-03 e V4-GW-14 a 26 | 5 |
| 13 | Biblioteca | V4-RES-08 a 18 | — |
| 14 | Decisões do proprietário | 4 e matriz de decisões | 3 |
| 15 | Ordem de implementação | 10 (dez gates, com os quinze passos) | 10 |
| 16 | GitHub e qualidade contínua | 9.11 (V4-GH-01 a 04) | 13 |
| 17 | Reconciliação dos documentos | Seção 3 deste changelog | 8 |
| 18 | Definição final com duas métricas | 1.2, 8 | 14 |

## 2. Requisitos

- V4.1: 68 requisitos. V4.2: 123 requisitos. Nenhum removido; todos os IDs da V4.1 mantidos com o mesmo assunto.
- Área nova: GH (repositório e qualidade contínua).
- Nível novo nos requisitos: N0, para o que precisa estar conhecido no gate de viabilidade.

Novos por área:

| Área | Novos |
|---|---|
| PRE | 07 (ADR comparativa), 08 (ambiente isolado), 09 (pendências do V3) |
| VIA | 07 a 14 (Cowork, navegação, Computer Use, Code, MCP e Skill, múltiplas instâncias, B-função, protocolo de diagnóstico) |
| GW | 14 a 26 (rotação, processos locais, tamanho, concorrência e taxa, schema, SSRF, DNS rebinding, TLS, tempo limite e circuit breaker, custo, não repetição, isolamento de contexto, sem fallback silencioso) |
| PRF | 08 (perfis conforme a arquitetura aprovada), 09 (isolamento entre perfis de inferência) |
| RES | 09 a 18 (integridade, permissões, atualização seletiva, compatibilidade, validação de comando, quarentena, isolamento de credenciais, revogação, diagnóstico, distribuição real) |
| TOOL | 08 (linha por alternativa de navegação), 09 (conectores MCP), 10 (automações locais), 11 (projetos locais) |
| AGT | 05 (recuperação no Cowork), 06 (Cowork com Skill, MCP e navegação) |
| PAR | 08 a 13 (dimensões, duas pontuações, regra de equivalência, amostra, 100% de infraestrutura, divisão de B) |
| SEG | 06 (automação só em ambiente isolado), 07 (sessões reais intocadas) |
| DOC | 06 (matriz pública com as duas pontuações) |
| GH | 01 a 04 |

Mudanças de nível: V4-VIA-01 a 05 e V4-PAR-01 a 05 de N1 para N0; V4-RES-08, V4-TOOL-05 e 06, V4-AGT-02 e 03 de N2 para N1.

Mudança de texto: V4-GW-01 passa a exigir só a versão fixada; a decisão construir ou reutilizar foi para V4-PRE-07. V4-GW-03 passa a recusar também a chave de outro perfil. V4-PRE-03 passa a depender de EV4 e EV11.

## 3. Reconciliação entre Plano e Goal

| Inconsistência na V4.1 | Correção |
|---|---|
| `V4-N0 VIAVEL` definido no plano e ausente dos estados de projeto do goal | Incluído na seção 8 do goal, com condição |
| O plano dizia "58 requisitos" em um rascunho e a tabela tinha 68 | A contagem agora é conferida por script contra a seção 9 do plano e repetida no goal e neste changelog |
| D7, D9, D11 e D13 valiam por default em caso de silêncio | Passam a exigir aprovação expressa |
| EV1 e EV2 paravam o projeto na primeira falha | Abrem o protocolo de diagnóstico; `NOT_VIABLE` só ao fim dele |
| V4-AGT-02 (Cowork) dependia de recurso externo sem saída formal | Saída só por D19 registrada; enquanto isso, `BLOCKED_EXTERNAL` |
| O goal não dizia o que o CI faz com requisitos M e X | Seções 6 e 13 do goal; V4-GH-01 |
| O goal citava a auditoria em pasta ignorada pelo git sem avisar | O changelog registra: `planning/auditorias/` está no `.gitignore`; a referência é local |
| Gates V4-G0 a G7 não separavam "provar" de "decidir arquitetura" | V4-G1 prova, V4-G2 decide, V4-G3 em diante implementa |
| "Paridade" usada para dois conceitos | Paridade estrita, pontuação ponderada e qualidade do produto, sempre em separado |

Verificações feitas na escrita: todo ID citado nos gates existe na seção 9; todo requisito da seção 9 pertence a um gate; toda decisão D7 a D19 aparece no plano, no goal e na matriz de decisões com o mesmo tipo.

## 4. Pontos em que mantive posição, com justificativa

Não rejeitei nenhuma correção. Em três delas a redação final é mais restrita do que o pedido, pelos motivos abaixo.

**4.1 A paridade estrita não chega a 100% enquanto existir B-acesso.**
Pedido: manter a meta de paridade integral.
Evidência: a documentação do modo de terceiros diz que não há login na conta e que a identidade é um identificador aleatório do dispositivo (claude.com/docs/cowork/3p/overview). Dados que só existem nos servidores da Anthropic não são alcançados por nenhum mecanismo autorizado.
O que fiz: a meta integral vale para tudo o que é recuperável, incluída a reprodução funcional (B-função). Os itens de B-acesso ficam no denominador e aparecem como perda nomeada. Isso é coerente com o item 18 da revisão, que pede as duas métricas em separado e proíbe reduzir requisito para simular 100%.

**4.2 Se o app recusar o ID real de um modelo, o nome não é trocado.**
Pedido: não encerrar a investigação na primeira falha de EV2.
Evidência: a página de gateway diz que a descoberta automática mostra só IDs reconhecíveis como Claude; guias de terceiros contornam isso dando ao modelo um nome com aparência de Claude.
O que fiz: EV2 abre o protocolo de diagnóstico completo, inclusive listar o ID em `inferenceModels` e testar outro gateway. A troca de nome continua proibida (PA-9), porque faria o app e o usuário tratarem como Claude um modelo que não é. Se ao fim do protocolo esse for o único caminho, a decisão é do proprietário, com o risco descrito.

**4.3 Oito em dez deixa de aprovar, e o limiar novo é uma proposta.**
Pedido: separar infraestrutura de qualidade do modelo e não promover por 8 de 10.
O que fiz: infraestrutura a 100%. Para o modelo, propus ao menos 20 execuções, taxa a no máximo 5 pontos da linha de base e nunca abaixo de 90%, com amostra dobrada perto do limiar. Esses números são julgamento meu, não medida; estão em D9 como aprovação expressa. Um limiar mais alto custa mais execuções e, com provedor pago, mais dinheiro (D16).

## 5. O que não foi feito nesta revisão

- Nenhum experimento foi executado. Todas as linhas da matriz continuam `NOT_TESTED`.
- Os repositórios DZ23 (subagents-universal-mcp e arsenal), o LiteLLM e o OmniRoute não foram auditados; a auditoria é o requisito V4-PRE-07.
- `REQUIREMENTS-V4.json` não foi regenerado: pelo plano, isso é feito por script, na execução.
- Os documentos V4.0 e V4.1 foram preservados sem alteração.
