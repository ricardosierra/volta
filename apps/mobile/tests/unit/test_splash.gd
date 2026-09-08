extends GutTest

## A tela de abertura, que falha calada.
##
## Sem `application/boot_splash/image` a engine desenha o logo do Godot em toda
## plataforma, inclusive rodando pelo editor. E no Android 12+ a abertura e do
## sistema, montada com recursos que vem dentro do modelo de exportacao: o
## exportador troca o icone sozinho, mas **nao troca o fundo** -- sem
## `launcher_icons/adaptive_background_432x432` no preset ele fica no azul do
## Godot (#32516B), que e o que o modelo traz.
##
## Nada disto quebra teste de jogo nem aparece em log de build: por isso ficam
## aqui. Regenerar com `godot --headless --path client -s tools/make_splash.gd`.

const ICONE := "res://android_splash/splash_icon.webp"
const MARCA := "res://android_splash/splash_branding_image.webp"
const FUNDO := "res://android_splash/icon_background.png"
## O template canonico mora na RAIZ do repositorio, nao dentro do projeto
## Godot: `tools/ci/make_export_presets.sh` le esse e e ele que o
## `build_android.sh` chama antes de todo export. Existe uma copia velha em
## `apps/mobile/tools/ci/` que ninguem le e que ja esta desatualizada na versao
## e na arquitetura; apontar para ela faria este teste passar enquanto o APK
## saia sem a correcao, que e o pior tipo de teste verde.
const PRESET_RELATIVO := "tools/ci/export_presets.template.cfg"

## O Android mostra so os 2/3 centrais do icone, mascarados num circulo.
const FRACAO_VISIVEL := 2.0 / 3.0
## Pixel que conta como arte: a soma dos canais acima disto se destaca do fundo.
const LIMIAR_ARTE := 260.0 / 255.0


func _imagem(caminho: String) -> Image:
	assert_true(FileAccess.file_exists(caminho),
		"%s existe (rode tools/dev/make_splash.gd)" % caminho)
	if not FileAccess.file_exists(caminho):
		return null
	var img: Image = Image.load_from_file(caminho)
	assert_not_null(img, "%s abre como imagem" % caminho)
	return img


## Sobe do projeto Godot (apps/mobile) para a raiz do repositorio. `res://` nao
## atravessa para fora do projeto, entao a conta e feita no caminho do sistema.
static func _caminho_do_preset() -> String:
	var raiz: String = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	return raiz.path_join(PRESET_RELATIVO)


func _preset() -> String:
	var caminho: String = _caminho_do_preset()
	if not FileAccess.file_exists(caminho):
		return ""
	return FileAccess.get_file_as_string(caminho)


# ------------------------------------------------------- boot splash da engine

func test_a_engine_tem_a_propria_abertura() -> void:
	var caminho: String = ProjectSettings.get_setting("application/boot_splash/image", "")
	assert_ne(caminho, "", "project.godot aponta um boot splash, senao a engine desenha o logo dela")
	assert_true(FileAccess.file_exists(caminho), "%s existe" % caminho)


func test_os_dois_fundos_sao_a_mesma_cor() -> void:
	# A abertura do sistema pinta o icon_background e a da engine pinta
	# boot_splash/bg_color. Uma vem logo depois da outra na mesma tela: cores
	# diferentes viram um piscar de fundo antes do jogo.
	var fundo: Image = _imagem(FUNDO)
	if fundo == null:
		return
	var do_sistema: Color = fundo.get_pixel(fundo.get_width() / 2, fundo.get_height() / 2)
	var da_engine: Color = ProjectSettings.get_setting("application/boot_splash/bg_color", Color.BLACK)
	assert_almost_eq(da_engine.r, do_sistema.r, 0.004, "vermelho igual ao do icon_background")
	assert_almost_eq(da_engine.g, do_sistema.g, 0.004, "verde igual ao do icon_background")
	assert_almost_eq(da_engine.b, do_sistema.b, 0.004, "azul igual ao do icon_background")


# ------------------------------------------------------ abertura do Android 12+

func test_o_preset_troca_os_tres_recursos_do_modelo() -> void:
	# O modelo de exportacao traz o robo no splash_icon, o azul do Godot no
	# icon_background e uma imagem vazia na marca. O exportador so substitui o
	# que o preset apontar -- menos o icone, que ele deduz do icone do projeto.
	# O fundo NAO tem deducao: sem esta linha a abertura fica azul do Godot.
	# Confere o TEMPLATE: o export_presets.cfg gerado carrega credencial de
	# keystore e por isso nao e versionado, entao ele nao existe num clone
	# limpo nem na CI. O template e a fonte de verdade.
	var texto: String = _preset()
	assert_ne(texto, "", "o template canonico existe em %s" % _caminho_do_preset())
	assert_true(texto.contains("launcher_icons/adaptive_background_432x432="),
		"o preset aponta o fundo do icone, senao a abertura fica azul do Godot")
	assert_true(texto.contains("splash_screen/icon="), "o preset aponta o icone da abertura")
	assert_true(texto.contains("splash_screen/branding_image="), "o preset aponta a marca")


func test_o_icone_e_a_marca_da_abertura_existem() -> void:
	assert_true(FileAccess.file_exists(ICONE), "%s existe (rode tools/dev/make_splash.gd)" % ICONE)
	assert_true(FileAccess.file_exists(MARCA), "%s existe (rode tools/dev/make_splash.gd)" % MARCA)
	assert_true(FileAccess.file_exists(FUNDO), "%s existe (rode tools/dev/make_splash.gd)" % FUNDO)


func test_a_marca_cabe_na_vista_de_200x80_dp() -> void:
	# A vista da marca tem tamanho fixo e a imagem e esticada nela: fora do
	# 2,5:1 o logo sai deformado no aparelho.
	var marca: Image = _imagem(MARCA)
	if marca == null:
		return
	var proporcao: float = float(marca.get_width()) / float(marca.get_height())
	assert_almost_eq(proporcao, 2.5, 0.02, "a imagem de marca e 2,5:1 (200x80 dp)")


func test_a_arte_da_abertura_cabe_no_circulo_do_sistema() -> void:
	# A conta sai do centro do CANVAS, que e onde o circulo cai. Assim arte
	# grande demais e arte fora do lugar reprovam pelo mesmo assert, que e o
	# que o olho ve: sobrou pedaco de fora.
	var icone: Image = _imagem(ICONE)
	if icone == null:
		return
	var largura: int = icone.get_width()
	var altura: int = icone.get_height()
	var centro: Vector2 = Vector2(largura, altura) / 2.0
	var raio_da_arte: float = 0.0
	var pixels: int = 0
	for y: int in altura:
		for x: int in largura:
			var p: Color = icone.get_pixel(x, y)
			if p.a <= 0.78 or p.r + p.g + p.b <= LIMIAR_ARTE:
				continue
			pixels += 1
			raio_da_arte = maxf(raio_da_arte, centro.distance_to(Vector2(x, y)))
	assert_gt(pixels, 0, "o icone da abertura tem arte, nao so fundo")
	if pixels == 0:
		return
	var raio_do_circulo: float = largura * FRACAO_VISIVEL / 2.0
	assert_lt(raio_da_arte, raio_do_circulo,
		"a arte (raio %.0f px do centro do canvas) cabe no circulo do Android (raio %.0f px)"
		% [raio_da_arte, raio_do_circulo])
	assert_gt(raio_da_arte, raio_do_circulo * 0.7,
		"a arte preenche o circulo (raio %.0f px de %.0f px)" % [raio_da_arte, raio_do_circulo])

func test_o_boot_splash_nao_entra_duas_vezes_no_pacote() -> void:
	# O PNG chega ao pacote por dois caminhos: o walk de recursos, porque o
	# `.import` e "keep" e o `export_filter` e `all_resources`; e a exportacao
	# forcada, que o exportador faz SEMPRE com o boot splash, logo depois do
	# walk. Sao duas entradas com o mesmo nome, e o apksigner recusa o APK
	# inteiro: "Multiple ZIP entries with the same name". A forcada nao
	# consulta o exclude_filter, entao tirar o arquivo do walk deixa
	# exatamente uma -- e ela continua no pacote, que e o que a engine le.
	var texto: String = _preset()
	assert_ne(texto, "", "o preset existe")
	if texto == "":
		return
	var caminho: String = ProjectSettings.get_setting("application/boot_splash/image", "")
	var relativo: String = caminho.trim_prefix("res://")
	assert_ne(relativo, "", "o boot splash esta configurado")
	# TODO preset, nao um qualquer: a exportacao forcada e da classe base do
	# exportador, nao do backend Android, entao a duplicata acontece em
	# qualquer plataforma. No iOS nao ha apksigner para recusar, e o sintoma
	# seria um .ipa com entrada repetida em vez de um build quebrado.
	var presets: int = 0
	for linha: String in texto.split("\n"):
		if not linha.begins_with("exclude_filter="):
			continue
		presets += 1
		assert_true(linha.contains(relativo),
			"%s esta no exclude_filter deste preset, senao entra duas vezes no pacote" % relativo)
	assert_gt(presets, 0, "o preset declara exclude_filter")
