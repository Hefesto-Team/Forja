class_name TelaTitulo
extends Control

var pulso := 0.0
var batidas := 0.0
var play_desde := -1.0

const FRASE := "Não grava por cima!"
const INCLINACAO := -1.2
const GIRO_DO_ADESIVO := -4.0
const GIRO_DA_FITA_CREPE := -1.8
const TECLAS := ["rec", "play", "volta", "avanca", "para", "pausa"]
const AFUNDA := 18.0
const LARGA := 206.0
const ESTREITA := 150.0
const VAO := 12.0
const SOBRA_DA_FITA := 16.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_dt: float) -> void:
	queue_redraw()


func _texto(topo: Vector2, s: String, f: Font, tam: int, cor: Color, alinha := HORIZONTAL_ALIGNMENT_LEFT, largura := -1.0) -> void:
	Desenho.texto(self, topo + Vector2(0, f.get_ascent(Tema.t(tam))), s, f, tam, cor, alinha, largura)


func _girado(centro: Vector2, graus: float, pos: Vector2, s: String, f: Font, tam: int, cor: Color) -> float:
	var dito := Desenho.t(s)
	draw_set_transform(centro, deg_to_rad(graus), Vector2.ONE)
	draw_string(f, pos, dito, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.t(tam), cor)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if Desenho.coletar_retangulos:
		Desenho.anotar(self, centro + pos, dito, f, Tema.t(tam), cor)
	return f.get_string_size(dito, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.t(tam)).x


func _etiqueta(et: Rect2) -> void:
	var c := et.get_center()
	var rr := Rect2(-et.size * 0.5, et.size)
	draw_set_transform(c, deg_to_rad(INCLINACAO), Vector2.ONE)
	Desenho.caixa(self, Rect2(rr.position + Tema.SOMBRA_ETIQUETA, rr.size), Tema.SOMBRA, 12)
	Desenho.caixa(self, rr, Tema.ETIQUETA, 12)
	draw_rect(Rect2(rr.position + Vector2(0, 26), Vector2(rr.size.x, 18)), Tema.SECAO[0])
	draw_rect(Rect2(rr.position + Vector2(0, 50), Vector2(rr.size.x, 6)), Tema.SECAO[3])
	draw_line(Vector2(rr.position.x + 330, rr.position.y + 206), Vector2(rr.end.x - 36, rr.position.y + 206), Tema.ETIQUETA_SOMBRA, 2.0)
	var dobra := 44.0
	var q := rr.end
	draw_colored_polygon(PackedVector2Array([q - Vector2(dobra, 0), q, q - Vector2(0, dobra)]), Tema.CASCO)
	draw_colored_polygon(PackedVector2Array([q - Vector2(dobra, 0), q - Vector2(0, dobra), q - Vector2(dobra, dobra) + Vector2(6, 6)]), Tema.ETIQUETA_SOMBRA)
	var logo := Rect2(rr.position + Vector2(36, 76), Vector2(260, 260))
	draw_set_transform_matrix(Transform2D(deg_to_rad(INCLINACAO), c) * Transform2D(deg_to_rad(GIRO_DO_ADESIVO), logo.get_center()))
	draw_texture_rect(Desenho.LOGO, Rect2(-logo.size * 0.5, logo.size), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var lado := Desenho.t("LADO A")
	var fv := Tema.vt()
	_girado(c, INCLINACAO, Vector2(rr.end.x - 36 - fv.get_string_size(lado, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.t(34)).x, rr.position.y + 96),
		"LADO A", fv, 34, Tema.TINTA_SUAVE)
	var fm := Tema.marcador()
	_girado(c, INCLINACAO, rr.position + Vector2(330, 192), "A Forja", fm, 120, Tema.TINTA)
	var inicio := rr.position + Vector2(338, 296)
	var w := _girado(c, INCLINACAO, inicio, FRASE, fm, 52, Tema.SECAO[0])
	draw_set_transform(c, deg_to_rad(INCLINACAO), Vector2.ONE)
	sublinhado(self, inicio, w)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func sublinhado(ci: CanvasItem, inicio: Vector2, w: float) -> void:
	var falha := 0.63
	for trecho in [[0.0, falha], [falha + 0.035, 1.0]]:
		var pts := PackedVector2Array()
		for i in 9:
			var k := lerpf(trecho[0], trecho[1], float(i) / 8.0)
			pts.append(inicio + Vector2(-6.0 + k * (w + 14.0), 16.0 - 5.0 * k + 2.0 * sin(k * PI)))
		ci.draw_polyline(pts, Tema.SECAO[0], 4.0, true)


func gravando() -> bool:
	return play_desde >= 0.0


func _corpo() -> Rect2:
	return Rect2(150, 120, 1860, 1040)


func _tecla(i: int) -> Rect2:
	var x := 210.0 + mini(i, 2) * (LARGA + VAO) + maxi(i - 2, 0) * (ESTREITA + VAO)
	return Rect2(x, 872, LARGA if i < 2 else ESTREITA, 130)


func _simbolo(nome: String, c: Vector2, cor: Color) -> void:
	match nome:
		"rec":
			draw_circle(c, 17, Tema.SECAO[0])
		"play":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -18), c + Vector2(19, 0), c + Vector2(-13, 18)]), cor)
		"volta", "avanca":
			var d := 1.0 if nome == "avanca" else -1.0
			for k in [-1.0, 1.0]:
				var o := c + Vector2(k * 13.0, 0)
				draw_colored_polygon(PackedVector2Array([o + Vector2(-13 * d, -15), o + Vector2(13 * d, 0), o + Vector2(-13 * d, 15)]), cor)
		"para":
			draw_rect(Rect2(c - Vector2(15, 15), Vector2(30, 30)), cor)
		"pausa":
			draw_rect(Rect2(c + Vector2(-15, -17), Vector2(10, 34)), cor)
			draw_rect(Rect2(c + Vector2(5, -17), Vector2(10, 34)), cor)


func _teclas(desce: bool) -> void:
	var fenda := Rect2(_tecla(0).position - Vector2(14, 12), Vector2(_tecla(5).end.x - _tecla(0).position.x + 28, 172))
	Desenho.caixa(self, fenda, Tema.JANELA, 16)
	for i in TECLAS.size():
		var afundou := desce and i < 2
		var r := _tecla(i)
		var aba := 8.0 if afundou else 22.0
		if afundou:
			r.position.y += AFUNDA
		Desenho.caixa(self, Rect2(r.position, r.size + Vector2(0, aba)), Tema.CASCO_ALTO, 12)
		Desenho.caixa(self, r, Tema.GRAFITE.darkened(0.15) if afundou else Tema.GRAFITE, 12)
		_simbolo(TECLAS[i], r.position + Vector2(r.size.x * 0.5, 36), Tema.ETIQUETA)


func _a_mao(centro: Vector2, pos: Vector2, dica: String, com_botao: bool, desenhar: bool, tam: int) -> float:
	var f := Tema.marcador()
	var lado := tam * 1.1
	var x := 0.0
	var trechos := []
	if com_botao:
		trechos.append(["Botão", false])
	trechos.append(["cruz", true])
	trechos.append([dica, false])
	for trecho in trechos:
		if trecho[1]:
			if desenhar:
				Glifo.desenhar(self, "cruz", Rect2(pos + Vector2(x, -lado * 0.86), Vector2(lado, lado)), Tema.TINTA, 1.6)
			x += lado + 12.0
			continue
		var dito := Traducoes.traduzir(trecho[0])
		if trecho[0] == dica:
			dito = "(%s)" % dito
		if desenhar:
			dito = Desenho.t(trecho[0]) if trecho[0] != dica else "(%s)" % Desenho.t(dica)
			draw_string(f, pos + Vector2(x, 0), dito, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Tema.TINTA)
			if Desenho.coletar_retangulos:
				Desenho.anotar(self, centro + pos + Vector2(x, 0), dito, f, tam, Tema.TINTA)
		x += f.get_string_size(dito, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 12.0
	return x - 12.0


func _fita_crepe(desce: bool, sem_controle: bool) -> void:
	var dica := "Jogar no teclado" if sem_controle else "Gravar"
	var w := _tecla(1).end.x - _tecla(0).position.x + SOBRA_DA_FITA + VAO * 0.5
	var tam := Tema.t(44)
	var largura := _a_mao(Vector2.ZERO, Vector2.ZERO, dica, not sem_controle, false, tam)
	while largura > w - 40.0 and tam > Tema.t(34):
		tam -= 1
		largura = _a_mao(Vector2.ZERO, Vector2.ZERO, dica, not sem_controle, false, tam)
	w = maxf(w, largura + 40.0)
	var c := Vector2(_tecla(0).position.x - SOBRA_DA_FITA + w * 0.5, _tecla(0).position.y + 96.0 + (AFUNDA if desce else 0.0))
	var h := 66.0
	var borda := PackedVector2Array()
	for k in 7:
		borda.append(Vector2(-w * 0.5 + (6.0 if k % 2 == 0 else -4.0), -h * 0.5 + h * k / 6.0))
	var pts := PackedVector2Array()
	for p in borda:
		pts.append(p)
	for k in range(borda.size() - 1, -1, -1):
		pts.append(Vector2(-borda[k].x + (3.0 if k % 2 == 0 else -5.0), borda[k].y))
	var sombra := PackedVector2Array()
	for p in pts:
		sombra.append(p + Vector2(4, 6))
	draw_set_transform(c, deg_to_rad(GIRO_DA_FITA_CREPE), Vector2.ONE)
	draw_colored_polygon(sombra, Color(Tema.SOMBRA, 0.6))
	draw_colored_polygon(pts, Tema.ETIQUETA)
	draw_line(Vector2(-w * 0.5, h * 0.5 - 8), Vector2(w * 0.5, h * 0.5 - 8), Tema.ETIQUETA_SOMBRA, 2.0)
	_a_mao(c, Vector2(-largura * 0.5, tam * 0.36), dica, not sem_controle, true, tam)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _cassete(r: Rect2, giro: float) -> void:
	Desenho.caixa(self, Rect2(r.position + Vector2(6, 10), r.size), Tema.SOMBRA, 30)
	Desenho.caixa(self, r, Tema.CASCO, 30, Tema.CASCO_ALTO, 3)
	for p in [Vector2(26, 26), Vector2(r.size.x - 26, 26), Vector2(26, r.size.y - 26), Vector2(r.size.x - 26, r.size.y - 26)]:
		draw_circle(r.position + p, 10, Tema.GRAFITE)
		draw_line(r.position + p - Vector2(5, 5), r.position + p + Vector2(5, 5), Tema.CASCO, 3.0)
	var et := Rect2(r.position + Vector2(46, 40), Vector2(r.size.x - 92, 340))
	_etiqueta(et)
	var jan := Rect2(Vector2(r.get_center().x - 270, et.end.y + 28), Vector2(540, 146))
	Desenho.caixa(self, jan, Tema.JANELA, 20, Tema.GRAFITE, 3)
	var c1 := jan.position + Vector2(125, jan.size.y * 0.5)
	var c2 := jan.position + Vector2(jan.size.x - 125, jan.size.y * 0.5)
	draw_line(c1 + Vector2(0, 60), c2 + Vector2(0, 36), Tema.OXIDO, 4.0, true)
	Desenho.carretel(self, c1, 64, 0.95, Tema.ETIQUETA, giro)
	Desenho.carretel(self, c2, 64, 0.30, Tema.ETIQUETA, giro)
	var pe := PackedVector2Array([Vector2(r.position.x + 210, r.end.y), Vector2(r.position.x + 262, r.end.y - 56),
		Vector2(r.end.x - 262, r.end.y - 56), Vector2(r.end.x - 210, r.end.y)])
	draw_colored_polygon(pe, Tema.CASCO_ALTO)
	for x in [-160.0, -54.0, 54.0, 160.0]:
		draw_circle(Vector2(r.get_center().x + x, r.end.y - 26), 12, Tema.JANELA)


func _tampa(r: Rect2) -> void:
	Desenho.caixa(self, r, Color(Tema.FITA, 0.0), 26, Tema.CASCO_ALTO, 6)


func _grade(r: Rect2) -> void:
	Desenho.caixa(self, r, Tema.CASCO_ALTO, 22)
	var passo := 30.0
	var linhas := int((r.size.y - 30.0) / (passo * 0.87))
	for j in linhas:
		var y := r.position.y + 26.0 + j * passo * 0.87
		var x := r.position.x + 26.0 + (passo * 0.5 if j % 2 == 1 else 0.0)
		while x < r.end.x - 22.0:
			draw_circle(Vector2(x, y), 8.5, Tema.JANELA)
			x += passo


func _vu(r: Rect2, nivel: float) -> void:
	Desenho.caixa(self, r.grow(8), Tema.JANELA, 14)
	Desenho.caixa(self, r, Tema.ETIQUETA, 10)
	var piv := Vector2(r.get_center().x, r.end.y + 40)
	var raio := r.size.y + 10.0
	var de := deg_to_rad(-140.0)
	var ate := deg_to_rad(-40.0)
	draw_arc(piv, raio - 50, de, ate, 48, Tema.TINTA, 3.0, true)
	draw_arc(piv, raio - 44, lerpf(de, ate, 0.72), ate, 24, Tema.SECAO[0], 12.0, true)
	for k in 11:
		var a := lerpf(de, ate, k / 10.0)
		var d := Vector2(cos(a), sin(a))
		draw_line(piv + d * (raio - 50), piv + d * (raio - (34 if k % 5 == 0 else 42)), Tema.TINTA if k < 8 else Tema.SECAO[0], 3.0, true)
	var a := lerpf(de, ate, clampf(nivel, 0.0, 1.0))
	var d := Vector2(cos(a), sin(a))
	draw_line(piv + d * ((piv.y - r.end.y + 30.0) / -d.y), piv + d * (raio - 22), Tema.TINTA, 4.0, true)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - 30), Vector2(r.size.x, 30)), Tema.CASCO_ALTO)


func _rec(c: Vector2, aceso: bool) -> void:
	draw_circle(c, 36, Tema.JANELA)
	draw_circle(c, 30, Tema.GRAFITE)
	if aceso:
		for k in 6:
			draw_circle(c, 96.0 - k * 12.0, Color(Tema.SECAO[0], 0.06 + 0.02 * k))
		draw_circle(c, 24, Tema.SECAO[0].lightened(0.15))
		draw_circle(c + Vector2(-7, -8), 7, Color(Tema.ETIQUETA, 0.55))
	else:
		draw_circle(c, 24, Color(Tema.SECAO[0], 0.22))


func _draw() -> void:
	var desce := gravando()
	var desde := maxf(0.0, batidas - play_desde) if desce else 0.0
	draw_rect(Rect2(Vector2.ZERO, size), Tema.FITA.darkened(0.55))
	var r := _corpo()
	Desenho.caixa(self, Rect2(r.position + Vector2(16, 22), r.size), Tema.SOMBRA, 48)
	Desenho.caixa(self, r, Tema.CASCO, 48, Tema.CASCO_ALTO, 4)
	Desenho.caixa(self, Rect2(560, 58, 780, 84), Tema.GRAFITE, 42)
	Desenho.caixa(self, Rect2(604, 82, 692, 36), Tema.CASCO, 18)

	var poco := Rect2(210, 176, 1084, 660)
	Desenho.caixa(self, poco, Tema.JANELA, 26)
	_cassete(poco.grow(-24), desde * PI * 0.75)
	_tampa(poco)

	_grade(Rect2(1344, 176, 560, 392))
	_vu(Rect2(1344, 618, 320, 196), (0.42 + 0.5 * pulso) if desce else 0.08 + 0.16 * pulso)
	_rec(Vector2(1782, 664), desce)
	Desenho.contador(self, Vector2(1718, 730), "%03d" % int(desde), 54)

	var sem_controle := Forja.modulo and Forja.conectados() == 0
	_teclas(desce)
	_fita_crepe(desce, sem_controle)
	if sem_controle:
		_texto(Vector2(1344, 890), "Nenhum controle encontrado", Tema.archivo(600), 34, Tema.ETIQUETA)
	elif not desce:
		Desenho.dicas_a_direita(self, Vector2(size.x - Tema.MARGEM_X, size.y - Tema.MARGEM_Y), [["triangulo", "Créditos"]], Tema.T_SELO)
