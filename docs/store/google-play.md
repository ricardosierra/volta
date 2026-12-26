# Google Play: ficha e respostas do console

Textos e imagens ficam em `fastlane/metadata/android/` (`pt-BR` e `en-US`), que é a fonte. Aqui
está só o que se preenche à mão no Play Console, conferido contra o código da v0.5.0.

## Aplicativo

| Campo | Valor |
|---|---|
| Pacote | `com.sierratecnologia.volta` (não muda depois do primeiro envio) |
| Tipo | Jogo, gratuito |
| Categoria | Arcade |
| Idioma padrão | pt-BR; tradução en-US |
| Política de privacidade | <https://github.com/ricagames-studio/volta/blob/master/docs/legal/privacy-policy.md> |
| Anúncios | Não |
| Compras no app | Não |
| Acesso restrito | Não: tudo abre sem login |

## Segurança dos dados

- Coleta ou compartilha dados do usuário: **Não**.
- Base: o manifesto não tem `INTERNET` (conferido por `tools/ci/check_release_build.sh`) e nenhum
  serviço de telemetria é ligado. A cópia de segurança do Android é do usuário.
- **Se uma versão futura pedir `INTERNET`, esta resposta e a política mudam antes do envio.**

## Classificação indicativa (questionário IARC)

| Pergunta | Resposta |
|---|---|
| Violência | Não há pessoas nem sangue: formas geométricas se desfazem em estilhaços |
| Medo, sexo, linguagem, drogas, apostas | Não |
| Interação entre usuários, conteúdo de usuário, localização | Não |
| Compras digitais | Não |

## Público-alvo

Sugestão: 13 anos ou mais. Incluir faixas menores aciona a política para Famílias, com exigências
extras. A decisão é de quem publica.

## Imagens

| Item | Onde | Exigência |
|---|---|---|
| Ícone 512 × 512 | `images/icon.png` | PNG |
| Destaque 1024 × 500 | `images/featureGraphic.png` | sem transparência |
| Telefone 1080 × 1920 | `images/phoneScreenshots/` | 2 a 8, proporção até 2:1 |
| Tablet | não há | opcional; ver fase 43 |

As capturas saem do jogo com `apps/mobile/tools/dev/playtest.gd`, e o destaque com
`apps/mobile/tools/dev/feature_graphic.gd`. Nenhuma imagem mostra algo que o jogo não tem.

## O que a ficha não pode prometer

Existe código parado no repositório para estes itens, mas o jogador não chega a nenhum deles:
multijogador, ranking online, salvamento na nuvem, conquistas, desafios, aparências, loja e
temporadas.

## Ordem de envio

1. `./tools/ci/build_android.sh release` e `./tools/ci/check_release_build.sh`.
2. Publicar o commit em `master`, para o link da política mostrar o texto novo.
3. Teste interno com o AAB, em pelo menos 3 aparelhos (ANDR-009).
4. Teste fechado, se a conta exigir: contas pessoais novas precisam de 12 testadores por 14 dias
   seguidos antes da produção. O console mostra se a exigência vale para a conta.
5. Produção em etapas: 5 %, 20 %, 50 %, 100 %, com 24 h entre elas
   ([processo de release](../deployment/release-process.md)).
