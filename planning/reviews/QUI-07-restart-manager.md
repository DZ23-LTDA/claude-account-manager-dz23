# QUI-07 — Restart Manager como sinal adicional

Data: 2026-12-12  
Estado: `NOT_TESTED`.

O requisito pede integração com o Restart Manager e teste de arquivo em uso. O código
atual não recebe, nesta fatia, uma prova de Restart Manager que possa ser exercitada
com segurança em TestMode. Não foi feita chamada a API nativa nem encerramento de
processo real.

Um fixture de arquivo aberto só prova que o filesystem mantém um handle; não prova
que o Restart Manager foi consultado ou que seu resultado seria suficiente para uma
decisão de mutação. Portanto não há promoção por inferência. Para fechar, implementar
um adapter explícito com fallback conservador e executar integração em Windows com
arquivo de teste aberto, sem tocar em processos de terceiros.
