# Crash Recovery Validations

> **Status: NÃO EXECUTADO.** Revisado em 2026-12-24, na preparação da v0.5.0. A versão anterior
> deste arquivo afirmava três testes de encerramento forçado aprovados, um deles durante uma compra em loja que não existe. Nada no repositório sustenta isso, e o texto foi retirado.

O que há de verificado: escrita atômica e recuperação de arquivo corrompido em
`apps/mobile/tests/unit/test_save_service.gd`, e interrupções do sistema em
`apps/mobile/tests/integration/test_system_interruptions.gd`.

Falta, em aparelho: matar o processo durante a partida e na tela de resultado, e conferir se
nível, recordes e configurações continuam lá.
