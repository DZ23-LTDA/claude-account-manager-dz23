# Gate obrigatório V4 — paridade entre login oficial e inferência externa

## Regra

Este gate é obrigatório antes de qualquer declaração de paridade V4. A baseline é o Claude
Desktop oficial autenticado em sua interface original. O DZ23 não altera binários, injeta UI,
falsifica permissões, contorna autenticação nem obriga o usuário a abandonar a interface
oficial. O gerenciador continua restrito a administração, configuração, diagnóstico e
monitoramento.

## Inventário e recuperação

O inventário deve cobrir, sem limitar-se aos itens inicialmente listados: Chat, Cowork, Claude
Code, Computer Use, mouse/teclado, navegador, Chrome DevTools, Playwright, Skills, MCPs,
plugins, conectores, subagentes, memória, projetos, contexto persistente, terminal,
PowerShell, arquivos, Git/GitHub, automações, tarefas prolongadas, paralelismo, imagens,
documentos, artefatos e recuperação de tarefas.

Para cada perda: registrar causa raiz, mecanismo oficial investigado, adaptação de protocolo,
MCP/Skill/componente avaliado, alternativa implementada, teste comparativo, diferença restante
e evidência. Uma limitação só pode ser final quando a alternativa autorizada tiver sido
investigada; dependência exclusiva de servidor proprietário deve ficar documentada como tal.

## Independência de perfis

O desenho deve permitir, quando autorizado e suportado, contas oficiais 1/2/3 e perfis
DeepSeek/Qwen/Gemini simultâneos. Inferência é configuração por perfil; não pode sobrescrever
autenticação, sessão ou configuração de outro perfil e não pode depender de uma alteração
global no Claude Desktop.

## Matriz obrigatória

Cada célula registra funcionalidade original, provider, model, versão do Claude Desktop,
disponibilidade nativa/adaptada/MCP/DZ23, limitações, evidência, resultado e percentual.
Ferramenta que só funciona fora do Claude Desktop não é paridade integral. Classificações:
`NATIVE`, `ADAPTED`, `DZ23_EQUIVALENT`, `PARTIAL`, `UNSUPPORTED`, `NOT_TESTED` e
`BLOCKED_BY_EXTERNAL_DEPENDENCY`. O denominador não pode ser reduzido.

## Testes reais e aceite

Os mesmos cenários devem ser executados com login oficial e inferência externa, comparando
resultado, qualidade, segurança, estabilidade e experiência. Mocks são úteis para contratos,
mas não comprovam paridade real. O gate só fecha quando todas as funcionalidades recuperáveis
forem tratadas, as limitações proprietárias estiverem comprovadas, a revisão independente e o
CI estiverem verdes e não houver alternativa autorizada não investigada.

EVIDENCE: `Get-Content planning/GATE-V4-PARITY-OFFICIAL-VS-EXTERNAL.md` -> gate registrado;
nenhuma célula foi promovida sem execução autorizada.
