# UI-09 — navegação, pesquisa e onboarding

Data: 2026-12-12  
Estado: implementação local self-verified; requisito ainda não promovido.

## Evidência executada

`Invoke-Pester -Path .\tests\UI-09.Tests.ps1` executa 4 testes: valida os seis destinos de navegação, executa `Set-NavigationView` com controles fixture, filtra linhas de perfil comportamentalmente, verifica limpeza/pesquisa, atualização da fonte de dados e onboarding protegido por `TestMode`.

`git diff --check` e o parser PowerShell validam a integridade sintática da alteração.

## Limites

Esta fatia não prova inspeção visual em DPI alto, Narrator, alto contraste, temas, nem navegação real em uma sessão gráfica com conta do proprietário. UI-09 permanece pendente até a checagem manual de fluxo e acessibilidade prevista no plano.
