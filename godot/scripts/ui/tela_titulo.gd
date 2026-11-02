class_name TelaTitulo
extends Control

var pulso := 0.0
var batidas := 0.0
var play_desde := -1.0
var contador_s := 0.0

const FRASE := "Não grava por cima!"
const INCLINACAO := -1.2
const GIRO_DO_ADESIVO := -4.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_dt: float) -> void:
	queue_redraw()


func _texto(topo: Vector2, s: String, f: Font, tam: int, cor: Color, alinha := HORIZONTAL_ALIGNMENT_LEFT, largura := -1.0) -> void:
	Desenho.texto(self, topo + Vector2(0, f.get_ascent(Tema.t(tam))), s, f, tam, cor, alinha, largura)


func _descida() -> float:
	if play_desde < 0.0:
		return 0.0
	return 720.0 * pow(clampf((batidas - play_desde) / 4.0, 0.0, 1.0), 3.0)


func _brasa(centro: Vector2) -> void:
	for i in 24:
		var k := float(i) / 23.0
		draw_set_transform(centro, 0.0, Vector2(1.0, 0.34))
		draw_circle(Vector2.ZERO, lerpf(760.0, 220.0, k), Color(Tema.OXIDO_BRILHO, (0.022 + 0.016 * pulso) * (0.4 + k)))
	draw_set_transform_matrix(Transform2D.IDENTITY)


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


func _draw() -> void:
	var osd := Color(Tema.ETIQUETA, 0.9)
	var u := 0.0 if play_desde < 0.0 else clampf((batidas - play_desde) / 4.0, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Tema.FITA.darkened(0.55), 1.0 - u))
	_brasa(Vector2(960, 930) + Vector2(0, _descida()))
	draw_colored_polygon(PackedVector2Array([Vector2(100, 70), Vector2(100, 116), Vector2(138, 93)]), osd)
	_texto(Vector2(156, 62), "PLAY", Tema.vt(), 60, osd)
	var s := int(contador_s)
	_texto(Vector2(0, 62), "SP  %d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60], Tema.vt(), 60, osd, HORIZONTAL_ALIGNMENT_RIGHT, 1820)

	var dy := Vector2(0, _descida())
	var r := Rect2(Vector2(400, 170) + dy, Vector2(1120, 690))
	Desenho.caixa(self, Rect2(r.position + Vector2(10, 16), r.size), Tema.SOMBRA, 34)
	Desenho.caixa(self, r, Tema.CASCO, 34, Tema.CASCO_ALTO, 4)
	for p in [Vector2(30, 30), Vector2(r.size.x - 30, 30), Vector2(30, r.size.y - 30), Vector2(r.size.x - 30, r.size.y - 30)]:
		draw_circle(r.position + p, 11, Tema.GRAFITE)
		draw_line(r.position + p - Vector2(6, 6), r.position + p + Vector2(6, 6), Tema.CASCO, 3.0)
	var et := Rect2(r.position + Vector2(56, 48), Vector2(r.size.x - 112, 360))
	_etiqueta(et)
	var jan := Rect2(Vector2(r.get_center().x - 300, et.end.y + 34), Vector2(600, 170))
	Desenho.caixa(self, jan, Tema.JANELA, 22, Tema.GRAFITE, 3)
	var c1 := jan.position + Vector2(140, jan.size.y * 0.5)
	var c2 := jan.position + Vector2(jan.size.x - 140, jan.size.y * 0.5)
	draw_line(c1 + Vector2(0, 66), c2 + Vector2(0, 40), Tema.OXIDO, 4.0, true)
	var giro := batidas * PI * 0.5
	Desenho.carretel(self, c1, 70, 0.95, Tema.ETIQUETA, giro)
	Desenho.carretel(self, c2, 70, 0.30, Tema.ETIQUETA, giro)
	var pe := PackedVector2Array([Vector2(r.position.x + 230, r.end.y), Vector2(r.position.x + 290, r.end.y - 80),
		Vector2(r.end.x - 290, r.end.y - 80), Vector2(r.end.x - 230, r.end.y)])
	draw_colored_polygon(pe, Tema.CASCO_ALTO)
	for x in [-180.0, -60.0, 60.0, 180.0]:
		draw_circle(Vector2(r.get_center().x + x, r.end.y - 36), 14, Tema.JANELA)

	var sem_controle := Forja.modulo and Forja.conectados() == 0
	var dica_do_botao := "Jogar no teclado" if sem_controle else "Começar"
	var largura := Glifo.largura_dica("cruz", dica_do_botao, 44, not sem_controle)
	var bt := Rect2(Vector2(760, 920) + dy, Vector2(maxf(400.0, largura + 60.0), 82))
	bt.position.x = 960.0 - bt.size.x * 0.5
	Desenho.caixa(self, bt.grow(10), Color(Tema.ETIQUETA, 0.12 + 0.18 * pulso), 18)
	Desenho.caixa(self, bt, Tema.ETIQUETA, 14)
	Glifo.dica(self, Vector2(bt.get_center().x - largura * 0.5, bt.position.y + 57), "cruz", dica_do_botao, 44,
		Tema.TINTA, Tema.TINTA, not sem_controle)
	if sem_controle:
		_texto(Vector2(0, 860) + dy, "Nenhum controle encontrado", Tema.archivo(600), 34, Tema.ETIQUETA,
			HORIZONTAL_ALIGNMENT_CENTER, size.x)
	elif play_desde < 0.0:
		Desenho.dicas_a_direita(self, Vector2(size.x - Tema.MARGEM_X, size.y - Tema.MARGEM_Y), [["triangulo", "Créditos"]], Tema.T_SELO)
