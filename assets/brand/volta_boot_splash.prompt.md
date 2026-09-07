---
model: nenhum (composição determinística por apps/mobile/tools/dev/make_splash.gd, sem modelo generativo)
date: 2026-09-07
sources: assets/brand/volta_app_icon.png, android_splash/rica_solucoes.png
post: cantos brancos do ícone virados em transparência, arte medida contra o fundo e encolhida até caber no círculo de 2/3 do Android, borda desmanchada, marca a 200 dp
---

# brand / volta_boot_splash

A tela que a engine desenha entre a abertura do sistema e a primeira cena. Não
é arte nova e não sai de modelo generativo: é o próprio `volta_app_icon.png`
sobre a cor do fundo dele, com a marca da Rica Soluções embaixo.

Existe porque sem `application/boot_splash/image` a engine desenha o logo do
Godot, em toda plataforma, inclusive rodando pelo editor.

Regenerar: `godot --headless --path apps/mobile -s tools/dev/make_splash.gd`. O
`.import` ao lado é `importer="keep"`: o PNG vai cru para o pacote, porque a
engine o lê com o `ImageLoader` antes de existir recurso importado, e assim não
ganha uma cópia `.ctex` que ninguém usaria.
