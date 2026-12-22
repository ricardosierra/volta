# Auditoria de gameplay (linha de base, v0.4.1)

Regra escrita (`docs/gameplay/rules.md`) contra o que o código faz.

| # | Regra | Estado encontrado | Efeito para quem joga |
|---|---|---|---|
| G01 | R6.3 Backwash: −40 % por 1,2 s, zera Surge | só apagava o Arc; `BackwashBalance` nunca lido | errar não custa nada |
| G02 | R6.2 borda: Backwash e deflexão | dispara a cada tick enquanto encosta na parede | o Arc some sem parar junto à borda; E03 (cercar contra a parede) fica impossível |
| G03 | R2.4 invulnerabilidade de spawn | não existe | — |
| G04 | R5.3 repulsão entre Runners | não existe | corpos se atravessam |
| G05 | E07 Overload (Arc acima de 1.200 células) | não existe | sem teto nem aviso |
| G06 | balance.md §6 bônus nomeados | `BonusDetector` nunca instanciado e com outros números | nada comemora a boa jogada |
| G07 | scoring.md §1.4 pontos de fim de partida | não somados | placar final incompleto |
| G08 | R7.2 classificação | só o fim por tempo ordenava as linhas | vitória por domínio sairia em ordem de id |
| G09 | Bots após renascer | `_home_position` ficava no ponto antigo | bot foge para uma casa que não existe mais |
| G10 | Relógio do bot | `delta` de 1 tick por avaliação, mas avaliado em 2 de cada 3 | reação mais lenta que o perfil diz, e pior com mais bots |
| G11 | Percepção | refeita a cada avaliação, mesmo sem decisão a tomar | custo de CPU sem uso |
| G12 | core-loop: "Restart em 1 toque" | "Jogar novamente" volta ao menu | quebra o ciclo de repetição |
| G13 | game-modes.md: 5 modos | só o Classic abre; regras dos outros são funções vazias | jogo com um modo só |
| G14 | controls.md | esquema escolhido não persiste | refaz a escolha a cada partida |
