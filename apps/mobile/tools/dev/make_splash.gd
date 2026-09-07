extends SceneTree

## Gera a tela de abertura a partir do icone do jogo, para o logo do Godot nao
## aparecer quando o jogo abre.
##
## O logo vem de dois lugares diferentes, e os dois precisam ser tapados:
##
## 1. A engine desenha o proprio logo quando `application/boot_splash/image`
##    esta vazio. Vale em toda plataforma, inclusive rodando pelo editor.
## 2. No Android 12+ a abertura e do sistema, montada com tres recursos que vem
##    dentro do modelo de exportacao: `res/drawable/splash_icon.webp` (o robo),
##    `@mipmap/icon_background` (o azul do Godot, #32516B) e
##    `res/drawable/splash_branding_image.webp` (vazia). O exportador troca o
##    primeiro sozinho, deduzindo do icone do projeto, mas o fundo **nao tem
##    deducao**: sem `launcher_icons/adaptive_background_432x432` no preset, a
##    abertura do jogo e o fundo do icone adaptativo ficam azul-Godot.
##
## Roda no proprio Godot em vez de num script Python porque o icone pode ser
## SVG, e quem rasteriza SVG aqui e a engine. Sem venv, sem PIL.
##
## Uso: godot --headless --path apps/mobile -s tools/dev/make_splash.gd

# ---------------------------------------------------------------- configuracao

## Preenchido por projeto, em caminhos res://.
const CFG := {
	"icone": "res://assets/brand/volta_app_icon.png",
	"marca": "res://android_splash/rica_solucoes.png",
	"saida_android": "res://android_splash",
	"saida_boot": "res://assets/brand/volta_boot_splash.png",
}

## O Android mostra so os 2/3 centrais do icone da abertura, mascarados num
## circulo (192 dp de 288 dp).
const FRACAO_VISIVEL := 2.0 / 3.0
## O canvas do icone adaptativo em xxxhdpi, que e o que o exportador espera.
const LADO_ICONE := 432
## Quanto do raio do circulo a arte ocupa. O que sobra e a faixa em que tudo
## desmancha no fundo.
const OCUPACAO := 0.88
## Onde comeca a desmanchar, em fracao do raio do circulo.
const DESMANCHE_DE := 0.90
## Um pixel conta como arte quando o contraste dele com o fundo passa desta
## fracao do MAIOR contraste do icone. Fracao, e nao numero absoluto, porque
## cada icone tem a sua faixa: um limiar fixo que serve para ouro sobre
## azul-marinho conta a grade de fundo de um icone escuro como arte, e a conta
## acaba dimensionando o quadrado inteiro em vez do simbolo.
const LIMIAR_RELATIVO := 0.18
## Piso, para icone quase sem contraste nao virar ruido.
const LIMIAR_MINIMO := 0.10
## 200x80 dp em xxxhdpi. A vista da marca tem tamanho fixo e a imagem e
## esticada nela: fora do 2,5:1 o logo sai deformado no aparelho.
const MARCA_CANVAS := Vector2i(800, 320)
const MARCA_OCUPA := 0.80
## Num telefone de 1080 px de largura: 192 dp de circulo, 200 dp de marca.
const BOOT_TAMANHO := Vector2i(1080, 1920)
const BOOT_CIRCULO := 576
const BOOT_MARCA := 600
const BOOT_MARGEM := 150


func _init() -> void:
	quit(_gerar())


func _gerar() -> int:
	var exigidos: Array[String] = ["icone", "marca", "saida_android", "saida_boot"]
	for chave: String in exigidos:
		if String(CFG[chave]).is_empty():
			printerr("CFG[%s] vazio: copie este arquivo e preencha os caminhos" % chave)
			return 1
	var icone := _carrega(CFG["icone"])
	var marca_fonte := _carrega(CFG["marca"])
	if icone == null or marca_fonte == null:
		return 1

	icone = _sem_cantos(icone)
	var fundo := _cor_de_fundo(icone)
	var camada := _camada_do_circulo(icone, fundo)
	if camada == null:
		return 1
	var marca := _marca(marca_fonte)

	var dir: String = CFG["saida_android"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_grava_webp(camada, dir.path_join("splash_icon.webp"))
	_grava_webp(marca, dir.path_join("splash_branding_image.webp"))
	var chapa := Image.create(LADO_ICONE, LADO_ICONE, false, Image.FORMAT_RGBA8)
	chapa.fill(fundo)
	_grava_png(chapa, dir.path_join("icon_background.png"))
	_grava_png(_boot(camada, marca, fundo), CFG["saida_boot"])

	print("fundo do icone: #%s -- ponha em application/boot_splash/bg_color" % fundo.to_html(false))
	return 0


# ------------------------------------------------------------------- carregar

func _carrega(caminho: String) -> Image:
	if not FileAccess.file_exists(caminho):
		printerr("%s nao existe" % caminho)
		return null
	if caminho.get_extension().to_lower() == "svg":
		# Rasteriza grande, para a reducao depois ser reamostragem e nao um
		# recorte de poucos pixels.
		var img := Image.new()
		if img.load_svg_from_string(FileAccess.get_file_as_string(caminho), 2.0) != OK:
			printerr("%s nao rasteriza" % caminho)
			return null
		img.convert(Image.FORMAT_RGBA8)
		return img
	var carregada := Image.load_from_file(caminho)
	if carregada == null:
		printerr("%s nao abre como imagem" % caminho)
		return null
	carregada.convert(Image.FORMAT_RGBA8)
	return carregada


# ------------------------------------------------- moldura arredondada do tile

## Alguns icones vem com os cantos BRANCOS em vez de transparentes: a moldura
## arredondada esta desenhada, nao recortada. Sobre o fundo escuro da abertura
## isso viraria quatro cunhas brancas. Aqui os cantos viram transparencia.
func _sem_cantos(img: Image) -> Image:
	var canto := img.get_pixel(0, 0)
	if not (canto.a > 0.9 and canto.r > 0.92 and canto.g > 0.92 and canto.b > 0.92):
		return img
	var lado := img.get_width()
	var altura := img.get_height()
	var d := 0
	for i: int in lado / 2:
		var p := img.get_pixel(i, i)
		if not (p.r > 0.92 and p.g > 0.92 and p.b > 0.92):
			d = i
			break
	# Na diagonal, o arco de raio R comeca a R * (1 - 1/raiz(2)) do canto.
	var raio := int(round(float(d) / (1.0 - 0.70710678))) if d > 0 else 0
	var saida := Image.create(lado, altura, false, Image.FORMAT_RGBA8)
	for y: int in altura:
		for x: int in lado:
			var p := img.get_pixel(x, y)
			p.a *= _dentro_do_arredondado(x, y, lado, altura, raio)
			saida.set_pixel(x, y, p)
	return saida


## 1 dentro do retangulo arredondado, 0 fora, meio-termo na borda.
func _dentro_do_arredondado(x: int, y: int, largura: int, altura: int, raio: int) -> float:
	if raio <= 0:
		return 1.0
	var cx: float = clampf(float(x) + 0.5, float(raio), float(largura - raio))
	var cy: float = clampf(float(y) + 0.5, float(raio), float(altura - raio))
	var dist := Vector2(float(x) + 0.5 - cx, float(y) + 0.5 - cy).length()
	return clampf(float(raio) - dist + 0.5, 0.0, 1.0)


# ----------------------------------------------------------------- medir a arte

## A cor do fundo, medida no anel em que o desmanche comeca.
##
## Nao e media de pontos quaisquer: fundo de icone costuma ter vinheta e
## textura, entao a cor perto da moldura nao e a cor do miolo. O que precisa
## casar e o anel de onde a imagem passa a encostar no fundo chapado da tela.
## Casar com outro anel deixa o icone aparecendo como um quadrado mais escuro
## dentro do circulo.
##
## Mediana, nao media: risco de grade e linha de vinheta puxam a media e nao
## mexem na mediana.
func _cor_de_fundo(img: Image) -> Color:
	var meio := Vector2(img.get_width(), img.get_height()) / 2.0
	var raio: float = meio.x * DESMANCHE_DE
	var vermelhos := PackedFloat32Array()
	var verdes := PackedFloat32Array()
	var azuis := PackedFloat32Array()
	for i: int in 64:
		var ang: float = TAU * float(i) / 64.0
		var ponto := meio + Vector2(cos(ang), sin(ang)) * raio
		var x: int = clampi(int(ponto.x), 0, img.get_width() - 1)
		var y: int = clampi(int(ponto.y), 0, img.get_height() - 1)
		var c := img.get_pixel(x, y)
		if c.a < 0.9:
			continue  # canto arredondado: ali nao ha icone para casar
		vermelhos.append(c.r)
		verdes.append(c.g)
		azuis.append(c.b)
	if vermelhos.is_empty():
		return Color.BLACK
	vermelhos.sort()
	verdes.sort()
	azuis.sort()
	var m := vermelhos.size() / 2
	return Color(vermelhos[m], verdes[m], azuis[m], 1.0)


## Centro e raio do que se destaca do fundo: e o que precisa sobreviver ao
## circulo. O fundo em volta pode ser cortado a vontade, porque a tela por tras
## e da mesma cor.
func _medida_da_arte(img: Image, fundo: Color) -> Dictionary:
	var largura := img.get_width()
	var altura := img.get_height()
	var dist := PackedFloat32Array()
	dist.resize(largura * altura)
	var maior := 0.0
	for y: int in altura:
		for x: int in largura:
			var p := img.get_pixel(x, y)
			var d := 0.0
			if p.a >= 0.8:
				d = absf(p.r - fundo.r) + absf(p.g - fundo.g) + absf(p.b - fundo.b)
			dist[y * largura + x] = d
			maior = maxf(maior, d)
	var limiar: float = maxf(LIMIAR_MINIMO, maior * LIMIAR_RELATIVO)

	var esq := largura
	var dir := -1
	var topo := altura
	var base := -1
	for y: int in altura:
		for x: int in largura:
			if dist[y * largura + x] <= limiar:
				continue
			esq = mini(esq, x)
			dir = maxi(dir, x)
			topo = mini(topo, y)
			base = maxi(base, y)
	if dir < 0:
		return {}
	var centro := Vector2(esq + dir, topo + base) / 2.0
	var raio := 0.0
	for y: int in range(topo, base + 1):
		for x: int in range(esq, dir + 1):
			if dist[y * largura + x] <= limiar:
				continue
			raio = maxf(raio, centro.distance_to(Vector2(x, y)))
	return {"centro": centro, "raio": raio, "limiar": limiar, "maior": maior}


# ------------------------------------------------------- a camada da abertura

func _camada_do_circulo(icone: Image, fundo: Color) -> Image:
	var medida := _medida_da_arte(icone, fundo)
	if medida.is_empty():
		printerr("o icone nao tem arte que se destaque do proprio fundo")
		return null
	var raio_circulo := LADO_ICONE * FRACAO_VISIVEL / 2.0
	var escala: float = (raio_circulo * OCUPACAO) / float(medida["raio"])
	var alvo := maxi(1, int(round(icone.get_width() * escala)))
	var menor := icone.duplicate() as Image
	menor.resize(alvo, alvo, Image.INTERPOLATE_LANCZOS)

	var canvas := Image.create(LADO_ICONE, LADO_ICONE, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	# Centra pelo centro da ARTE, nao pelo do icone: simbolo que mora na metade
	# de baixo sairia pela borda do circulo se fosse centrado pelo canvas.
	var centro: Vector2 = medida["centro"]
	var canto := Vector2i(
		int(round(LADO_ICONE / 2.0 - centro.x * escala)),
		int(round(LADO_ICONE / 2.0 - centro.y * escala)))
	canvas.blit_rect(menor, Rect2i(Vector2i.ZERO, menor.get_size()), canto)
	print("arte: raio %d px de %d (contraste acima de %.2f, o maior e %.2f) -> %d px, circulo de %d px"
		% [int(medida["raio"]), icone.get_width(), medida["limiar"], medida["maior"],
			alvo, int(raio_circulo * 2)])
	return _desmanchada(canvas, raio_circulo)


## Tudo dissolvendo na borda do circulo que o sistema mostra.
##
## Desmanchar a borda do tile nao bastaria: dimensionada pelo simbolo, a
## moldura do icone passa do circulo, e ai quem corta e a mascara do sistema --
## num arco duro, que aparece porque a textura de fundo do icone (grade,
## vinheta, cantoneira) nao e igual a cor chapada da tela.
func _desmanchada(img: Image, raio_circulo: float) -> Image:
	var largura := img.get_width()
	var altura := img.get_height()
	var centro := Vector2(largura, altura) / 2.0
	var de := raio_circulo * DESMANCHE_DE
	var saida := Image.create(largura, altura, false, Image.FORMAT_RGBA8)
	for y: int in altura:
		for x: int in largura:
			var p := img.get_pixel(x, y)
			if p.a <= 0.0:
				continue
			var d := centro.distance_to(Vector2(float(x) + 0.5, float(y) + 0.5))
			p.a *= 1.0 - smoothstep(de, raio_circulo, d)
			saida.set_pixel(x, y, p)
	return saida


# -------------------------------------------------------------------- a marca

func _marca(logo: Image) -> Image:
	var usado := logo.get_used_rect()
	var recorte: Image = logo.get_region(usado) if usado.size != Vector2i.ZERO else logo
	var escala: float = minf(MARCA_CANVAS.x * MARCA_OCUPA / float(recorte.get_width()),
		MARCA_CANVAS.y * 0.6 / float(recorte.get_height()))
	var menor := recorte.duplicate() as Image
	menor.resize(int(round(recorte.get_width() * escala)),
		int(round(recorte.get_height() * escala)), Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(MARCA_CANVAS.x, MARCA_CANVAS.y, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	canvas.blit_rect(menor, Rect2i(Vector2i.ZERO, menor.get_size()),
		Vector2i((MARCA_CANVAS.x - menor.get_width()) / 2,
			(MARCA_CANVAS.y - menor.get_height()) / 2))
	return canvas


# ------------------------------------------------------ boot splash da engine

## A mesma composicao da abertura do sistema, para a troca de uma tela para a
## outra nao dar salto: mesmo fundo, a arte no mesmo circulo, a marca embaixo.
func _boot(camada: Image, marca: Image, fundo: Color) -> Image:
	var boot := Image.create(BOOT_TAMANHO.x, BOOT_TAMANHO.y, false, Image.FORMAT_RGBA8)
	boot.fill(fundo)
	var circulo := _como_o_sistema_mostra(camada, BOOT_CIRCULO)
	boot.blend_rect(circulo, Rect2i(Vector2i.ZERO, circulo.get_size()),
		Vector2i((BOOT_TAMANHO.x - BOOT_CIRCULO) / 2, (BOOT_TAMANHO.y - BOOT_CIRCULO) / 2))
	var altura_marca := BOOT_MARCA * MARCA_CANVAS.y / MARCA_CANVAS.x
	var m := marca.duplicate() as Image
	m.resize(BOOT_MARCA, altura_marca, Image.INTERPOLATE_LANCZOS)
	boot.blend_rect(m, Rect2i(Vector2i.ZERO, m.get_size()),
		Vector2i((BOOT_TAMANHO.x - BOOT_MARCA) / 2, BOOT_TAMANHO.y - BOOT_MARGEM - altura_marca))
	return boot


## Os 2/3 centrais recortados no circulo: a mascara que o Android aplica.
func _como_o_sistema_mostra(camada: Image, diametro: int) -> Image:
	var lado := camada.get_width()
	var d := int(round(lado * FRACAO_VISIVEL))
	var x0 := (lado - d) / 2
	var recorte := camada.get_region(Rect2i(x0, x0, d, d))
	recorte.resize(diametro, diametro, Image.INTERPOLATE_LANCZOS)
	return recorte


# ------------------------------------------------------------------- escrever

func _grava_png(img: Image, caminho: String) -> void:
	if img.save_png(caminho) != OK:
		printerr("nao gravou %s" % caminho)
		return
	print("%s  %dx%d" % [caminho, img.get_width(), img.get_height()])


func _grava_webp(img: Image, caminho: String) -> void:
	var dados := img.save_webp_to_buffer(true)
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		printerr("nao gravou %s" % caminho)
		return
	f.store_buffer(dados)
	f.close()
	print("%s  %dx%d  %d bytes" % [caminho, img.get_width(), img.get_height(), dados.size()])
