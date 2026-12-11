# Contrato de saída da CLI e da GUI

O núcleo `claude-contas.ps1` é a única implementação dos casos de uso. A GUI (`claude-contas-gui.ps1`) inicia esse núcleo, aguarda o processo e só apresenta sucesso quando o `ExitCode` é zero. A GUI não duplica as regras de perfil.

## Códigos

| Código | Significado | Uso pelo chamador |
|---:|---|---|
| `0` | Operação concluída ou diagnóstico sem problemas | Pode atualizar a tela e continuar o fluxo |
| `1` | Falha, validação recusada, operação não confirmada ou bloqueio seguro | Deve preservar o estado e apresentar a mensagem/log ao usuário |

O contrato N1 é deliberadamente binário: o código não identifica a causa. A mensagem localizada e o log sanitizado explicam o motivo. Códigos adicionais só podem ser introduzidos com alteração deste documento, teste de compatibilidade e atualização da GUI.

## Regras de chamada

- Argumentos recebidos pela GUI são mantidos em arrays (`string[]`) até a fronteira de processo; nomes e caminhos não são concatenados em comandos de shell.
- O nome de perfil é validado antes de qualquer mutação; aspas, controles e separadores de comando não são aceitos pela GUI.
- A CLI pode ser chamada diretamente por `powershell.exe -File`; o chamador deve tratar qualquer código diferente de zero como falha.
- `-TestMode -DataRoot <raiz>` é o modo de teste isolado e não representa uma abertura real do Claude.

## Exemplos verificáveis

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\claude-contas.ps1 `
  -TestMode -DataRoot $root -Adicionar 'Cliente-01'
# ExitCode 0

powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\claude-contas.ps1 `
  -TestMode -DataRoot $root -Abrir 'Perfil inexistente'
# ExitCode 1
```

O uso de `-ExecutionPolicy Bypass` acima é somente o comando de teste documentado para uma cópia local; não é uma política de instalação nem uma elevação de privilégio.
