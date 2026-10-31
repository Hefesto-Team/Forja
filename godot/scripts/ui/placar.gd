class_name Placar
extends Control

signal virou(l: int, onde: Vector2)

var partida: Partida = null
var no_podio := false
var nomes: Array = ["", "", "", ""]
var _t := 0.0

const ORDINAL := ["", "1º", "2º", "3º", "4º"]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


const T_CONTA := 0.5
const T_CONTA_FIM := 1.6
const T_TROCA := 1.8
const T_TROCA_FIM := 2.3
const T_LIDER := 2.4
const T_PRONTO := 2.6

var _antes: Array = []
var _depois: Array = []
var _virada := false
var _soou := {}


func abrir(p: Partida, podio: bool) -> void:
	partida = p
	no_podio = podio
	_t = 0.0
	_soou = {}
	_depois = p.podio(p.presentes())
	_antes = _podio_antes(p)
	_virada = false
	if p.historico.size() > 1 and _antes.size() > 1 and _depois.size() > 1:
		_virada = int(_depois[1].degrau) > 1 and int(_antes[0].lugar) != int(_depois[0].lugar)


static func _podio_antes(p: Partida) -> Array:
	var ult: Dictionary = p.historico[p.historico.size() - 1]
	var tot := []
	var vit := []
	for l in 4:
		tot.append(int(p.total[l]) - int(ult.ganhos[l]))
		vit.append(int(p.vitorias[l]) - (1 if int(ult.colocacao[l]) == 1 else 0))
	var lista: Array = []
	var pres := p.presentes()
	for l in pres:
		var acima := 0
		for o in pres:
			if tot[o] > tot[l] or (tot[o] == tot[l] and vit[o] > vit[l]):
				acima += 1
		lista.append({"lugar": l, "total": tot[l], "degrau": acima + 1})
	lista.sort_custom(func(a, b): return a.degrau < b.degrau or (a.degrau == b.degrau and a.lugar < b.lugar))
	return lista


func pronto() -> bool:
	return _t > (0.8 if no_podio else T_PRONTO)


func pular() -> void:
	if not no_podio and _t < T_PRONTO:
		_t = T_PRONTO
		_soou = {"conta": true, "troca": true, "lider": true}


func _process(dt: float) -> void:
	_t += dt
	if visible and not no_podio:
		_sons()
	if visible:
		queue_redraw()


func _sons() -> void:
	if _t >= T_CONTA and not _soou.has("conta"):
		_soou["conta"] = true
		Som.tocar("ponto")
	if _t >= T_TROCA and not _soou.has("troca"):
		_soou["troca"] = true
		Som.tocar("sobe")
	if _t >= T_LIDER and not _soou.has("lider"):
		_soou["lider"] = true
		if _virada:
			virou.emit(int(_depois[0].lugar), ponto_da_virada())
		else:
			Som.tocar("confirma")


static func frase_do_vencedor(lista: Array) -> String:
	if lista.is_empty():
		return ""
	var pontos := int(lista[0].get("total", 0))
	var frase := "%d ponto%s na noite" % [pontos, "" if pontos == 1 else "s"]
	var criterio := str(lista[0].get("criterio", ""))
	if criterio != "":
		frase += " · desempate: " + criterio
	return frase


static func _suave(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func _draw() -> void:
	if partida == null or partida.historico.is_empty():
		return
	var r := _retangulo()
	if no_podio:
		var fim_do_veu := r.end.x
		var veu := Color(Tema.FITA, 0.35)
		draw_rect(Rect2(Vector2.ZERO, Vector2(fim_do_veu, size.y)), veu)
		draw_polygon(PackedVector2Array([Vector2(fim_do_veu, 0), Vector2(fim_do_veu + Tema.MARGEM_X, 0),
			Vector2(fim_do_veu + Tema.MARGEM_X, size.y), Vector2(fim_do_veu, size.y)]),
			PackedColorArray([veu, Color(veu, 0.0), Color(veu, 0.0), veu]))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Tema.CASCO, 0.86 * _suave(_t / 0.3)))
	var lista: Array = _depois if not _depois.is_empty() else partida.podio(partida.presentes())
	var ultima: Dictionary = partida.historico[partida.historico.size() - 1]
	var linha := LINHA
	var larg := r.size.x
	Desenho.moldura(self, r, Color(Tema.CASCO, 0.97), Tema.GRAFITE, 2, Tema.RAIO_QUADRO)
	var x := r.position.x + 48
	if no_podio:
		Desenho.texto(self, Vector2(x, r.position.y + 84), "O pódio", Tema.bungee(), Tema.T_TITULO, Tema.ETIQUETA)
		Desenho.texto(self, Vector2(x, r.position.y + 140), frase_do_vencedor(lista), Tema.archivo(600), Tema.T_CORPO, Tema.ETIQUETA)
	else:
		Desenho.texto(self, Vector2(x, r.position.y + 84), "O placar", Tema.bungee(), Tema.T_TITULO, Tema.ETIQUETA)
		var depois := "Depois d%s · sala %d de %d" % [_contracao(str(ultima.nome)), partida.historico.size(), partida.salas.size()]
		Desenho.texto(self, Vector2(x, r.position.y + 140), depois, Tema.archivo(500), Tema.T_ROTULO, Tema.ETIQUETA)
	if no_podio and not lista.is_empty():
		_manchete(int(lista[0].lugar))
	var y0 := r.position.y + 206
	var c_total := r.end.x - 48 - 150
	var c_sala := c_total - (130 if no_podio else 300)
	if no_podio:
		Desenho.texto(self, Vector2(c_sala, y0), "Salas", Tema.archivo(600), Tema.T_SELO, Tema.MUDO)
	else:
		Desenho.texto(self, Vector2(c_sala, y0), "Nesta sala", Tema.archivo(600), Tema.T_SELO, Tema.MUDO)
	Desenho.texto(self, Vector2(c_total, y0), "Da noite", Tema.archivo(600), Tema.T_SELO, Tema.MUDO)
	y0 += 22
	var pos_antes := {}
	for i in _antes.size():
		pos_antes[int(_antes[i].lugar)] = i
	var k_troca := 1.0 if no_podio else _suave((_t - T_TROCA) / (T_TROCA_FIM - T_TROCA))
	var k_conta := 1.0 if no_podio else _suave((_t - T_CONTA) / (T_CONTA_FIM - T_CONTA))
	for i in lista.size():
		var e: Dictionary = lista[i]
		var l := int(e.lugar)
		var i_antes: int = pos_antes.get(l, i)
		var y := y0 + linha * lerpf(float(i_antes), float(i), k_troca)
		var cor_id := Tema.tom_para_a_borda(Forja.cor_do_lugar(l))
		var b := Rect2(Vector2(x, y), Vector2(larg - 96, linha - 14))
		var mostra_lider := no_podio or _t >= T_LIDER
		var primeiro := int(e.degrau) == 1 and mostra_lider
		Desenho.moldura(self, b, Tema.CASCO_ALTO if primeiro else Tema.CASCO, cor_id, 4 if primeiro else 3, 12)
		var cy := b.position.y + b.size.y * 0.5 + 12
		var degrau := int(e.degrau) if k_troca >= 1.0 else i_antes + 1
		Desenho.texto(self, Vector2(b.position.x + 24, cy), ORDINAL[clampi(degrau, 0, 4)], Tema.bungee(), Tema.T_CORPO,
			Tema.ETIQUETA)
		var quem := str(nomes[l]) if str(nomes[l]) != "" else "P%d" % (l + 1)
		if no_podio:
			Desenho.nome(self, Vector2(b.position.x + 110, cy), Desenho.nome_que_cabe(quem, Tema.archivo(700), Tema.T_CORPO,
				c_sala - b.position.x - 134.0),
				Tema.archivo(700), Tema.T_CORPO, cor_id)
		else:
			Desenho.texto(self, Vector2(b.position.x + 110, cy), "P%d" % (l + 1), Tema.bungee(), Tema.T_CORPO, cor_id)
			Desenho.nome(self, Vector2(b.position.x + 200, cy), Desenho.nome_que_cabe(quem, Tema.archivo(600), Tema.T_CORPO, 230.0),
				Tema.archivo(600), Tema.T_CORPO, Tema.ETIQUETA)
		if primeiro and not no_podio:
			Desenho.selo(self, Vector2(b.position.x + 450, cy - 30), "Lidera", Tema.ETIQUETA)
		if no_podio:
			Desenho.texto(self, Vector2(c_sala, cy), "%d" % int(e.vitorias), Tema.vt(), Tema.T_MONO, Tema.ETIQUETA_SOMBRA)
		else:
			var col := int(ultima.colocacao[l])
			var ganho := int(ultima.ganhos[l])
			if col > 0:
				Desenho.texto(self, Vector2(c_sala, cy), ORDINAL[clampi(col, 0, 4)], Tema.archivo(600), Tema.T_CORPO, Tema.ETIQUETA)
				if _t >= T_CONTA:
					var estouro := 1.0 + 0.5 * maxf(0.0, 1.0 - (_t - T_CONTA) / 0.25)
					var tg := int(Tema.T_CORPO * estouro)
					Desenho.texto(self, Vector2(c_sala + 76, cy + (tg - Tema.T_CORPO) * 0.3), "+%d" % ganho, Tema.vt(), tg,
						Tema.ETIQUETA)
			else:
				Desenho.texto(self, Vector2(c_sala, cy), "—", Tema.archivo(600), Tema.T_CORPO, Tema.MUDO)
		var total := int(e.total)
		if not no_podio:
			total = int(round(lerpf(float(total - int(ultima.ganhos[l])), float(total), k_conta)))
		Desenho.texto(self, Vector2(c_total, cy + 8), "%d" % total, Tema.vt(), Tema.T_PONTOS, Tema.ETIQUETA)
	if not pronto():
		return
	if no_podio:
		Desenho.dicas_a_esquerda(self, Vector2(r.position.x + 48, r.end.y + 60),
			[["cruz", "Outra partida"], ["circulo", "Voltar ao salão"]], Tema.T_ROTULO)
	else:
		var seguinte := partida.sala_atual()
		var texto := "A seguir: %s" % Partida.nome(seguinte) if seguinte != "" else "O pódio"
		Desenho.dicas_a_direita(self, Vector2(r.end.x - 48, r.end.y + 60), [["cruz", texto]], Tema.T_ROTULO)


func _manchete(l: int) -> void:
	var quem := str(nomes[l]) if str(nomes[l]) != "" else "P%d" % (l + 1)
	var f := Tema.bungee()
	var k := _suave(_t / 0.6)
	var tam := int(Tema.T_DISPLAY * (0.8 + 0.2 * k))
	var cor := Tema.tom_para_a_borda(Forja.cor_do_lugar(l))
	var dito := Desenho.nome_que_cabe(quem.to_upper() + "!", f, tam, size.x - 2.0 * Tema.MARGEM_X)
	Desenho.nome(self, Vector2(0, 172), dito, f, tam, Color(cor, k), HORIZONTAL_ALIGNMENT_CENTER, size.x)


static func _contracao(nome: String) -> String:
	if nome.begins_with("Os "):
		return "os " + nome.substr(3)
	if nome.begins_with("As "):
		return "as " + nome.substr(3)
	return "'" + nome


const LINHA := 104.0


func _retangulo() -> Rect2:
	var n := 0
	if partida != null:
		n = _depois.size() if not _depois.is_empty() else partida.podio(partida.presentes()).size()
	var larg := 1180.0
	var alt := 300.0 + LINHA * n
	var r := Rect2(Vector2((size.x - larg) * 0.5, (size.y - alt) * 0.5), Vector2(larg, alt))
	if no_podio:
		r.position = Vector2(Tema.MARGEM_X, (size.y - alt) * 0.5)
		r.size.x = 700.0
	else:
		r.position.y += 60.0 * (1.0 - _suave(_t / 0.35))
	return r


func ponto_da_virada() -> Vector2:
	var r := _retangulo()
	return Vector2(r.end.x - 48.0 - 170.0, r.position.y + 70.0)
