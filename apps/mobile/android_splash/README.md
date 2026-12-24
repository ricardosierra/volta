# android_splash

Entradas da tela de abertura do Android, geradas por `../tools/dev/make_splash.gd`.
A pasta tem `.gdignore` de propósito: estes arquivos são lidos pelo **exportador**
pelo caminho cru, e não devem entrar no pacote do jogo como recursos.

| arquivo | para onde vai | preset |
|---|---|---|
| `splash_icon.webp` | `res/drawable/splash_icon.webp` | `splash_screen/icon` |
| `splash_branding_image.webp` | `res/drawable/splash_branding_image.webp` | `splash_screen/branding_image` |
| `splash_icon.webp` | `res/mipmap-*/icon_foreground.webp` | `launcher_icons/adaptive_foreground_432x432` |
| `icon_192.png` | `res/mipmap-*/icon.webp` (Android 7) | `launcher_icons/main_192x192` |
| `icon_background.png` | `res/mipmap-*/icon_background.webp` | `launcher_icons/adaptive_background_432x432` |

O `icon_background.png` não é decoração: o modelo de exportação do Godot traz
`icon_background` em azul-Godot (`#32516B`), o tema da abertura o usa como
`windowSplashScreenBackground`, e o exportador **só** o substitui quando o preset
aponta um. Sem essa linha a tela de abertura do jogo é azul do Godot.

`rica_solucoes.png` é a marca da empresa, copiada de
`ricasolucoes.com.br/brand/rica-logo@2x.png` (a variante de fundo escuro, com
"Rica" em branco; a `-light` some no escuro). Recortada no bbox do alpha.

A frente do ícone adaptativo é a mesma arte da abertura: as duas só mostram os 2/3 centrais. Com o
ícone inteiro como frente, que é o que o exportador faz sozinho, o anel era cortado pela máscara.
O `icon_192.png` é `volta_app_icon.png` reduzido.
