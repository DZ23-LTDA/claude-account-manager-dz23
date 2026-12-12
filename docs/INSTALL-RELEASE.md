# Instalação e release — limites verificáveis

## INS-05

O instalador de origem é per-user (`PrivilegesRequired=lowest`) e usa uma árvore
única com manifesto local, atalhos, tarefa de manutenção, reparo, desinstalador e
modo `-Simulation` para fixtures. A aceitação determinística cobre a correspondência
entre a árvore instalada e `install-manifest.json`, preservação de dados e códigos de
falha do motor PowerShell.

O EXE compilado e a licença da ferramenta de empacotamento ainda não foram produzidos
nesta fatia. Portanto, este documento não declara um instalador binário pronto.

## INS-06 — não verificado

VM limpa, conta padrão, upgrade da RC5 e migração a partir do upstream exigem uma VM
descartável, versões reais e roteiro executado. Permanecem **não verificados**.

## INS-07 — não verificado

EXE/componentes com certificado autorizado, timestamp e comportamento em SmartScreen
exigem máquina limpa e infraestrutura de assinatura. Um certificado de fixture ou
teste estático não é equivalente; permanecem **não verificados**. A documentação não
promete ausência de SmartScreen.
