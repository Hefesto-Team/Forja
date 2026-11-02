class_name ChecagensVisuais
extends RefCounted

const AREA_SEGURA := 0.05
const SEGURA_FOLGA := 4.0
const FONTE_MIN := 30
const PARADA_DIFERENCA := 0.005
const PARADA_SEGUNDOS := 5.0
const VAZIA_FRACAO := 0.97
const VAZIA_NIVEIS := 8
const CONTRASTE_MIN := 3.0
const SOBREPOSICAO_MIN := 0.10
const PQ_L := 96
const PQ_A := 54


static func pequeno(img: Image) -> PackedByteArray:
	var m := img.duplicate() as Image
	m.convert(Image.FORMAT_RGB8)
	m.resize(PQ_L, PQ_A, Image.INTERPOLATE_BILINEAR)
	return m.get_data()


static func diferenca(a: PackedByteArray, b: PackedByteArray) -> float:
	var n := mini(a.size(), b.size())
	if n == 0:
		return 0.0
	var soma := 0
	for i in n:
		soma += absi(int(a[i]) - int(b[i]))
	return float(soma) / (float(n) * 255.0)


static func tela_parada(quadros: Array) -> Array:
	var achados: Array = []
	var inicio := -1.0
	var avisado := false
	for i in range(1, quadros.size()):
		var a: Dictionary = quadros[i - 1]
		var b: Dictionary = quadros[i]
		if bool(a.pausa) or bool(b.pausa) or diferenca(a.pq, b.pq) >= PARADA_DIFERENCA:
			inicio = -1.0
			avisado = false
			continue
		if inicio < 0.0:
			inicio = float(a.t)
		if float(b.t) - inicio > PARADA_SEGUNDOS and not avisado:
			avisado = true
			achados.append("tela parada de %s a %s (%s)" % [hora(inicio), hora(float(b.t)), _onde(b)])
	return achados


static func tela_vazia(quadro: Dictionary) -> bool:
	var d: PackedByteArray = quadro.pq
	var n := d.size() / 3
	if n == 0:
		return false
	var canais: Array = [[], [], []]
	for i in n:
		for c in 3:
			canais[c].append(int(d[i * 3 + c]))
	var medio: Array = []
	for c in 3:
		canais[c].sort()
		medio.append(canais[c][n / 2])
	var perto := 0
	for i in n:
		if absi(int(d[i * 3]) - medio[0]) <= VAZIA_NIVEIS and absi(int(d[i * 3 + 1]) - medio[1]) <= VAZIA_NIVEIS \
				and absi(int(d[i * 3 + 2]) - medio[2]) <= VAZIA_NIVEIS:
			perto += 1
	return float(perto) / float(n) > VAZIA_FRACAO


static func telas_vazias(quadros: Array) -> Array:
	var achados: Array = []
	for q in quadros:
		if not bool(q.get("trocando", false)) and tela_vazia(q):
			achados.append("tela vazia em %s (%s)" % [hora(float(q.t)), _onde(q)])
	return achados


static func texto(t: float, frases: Array, tela: Vector2) -> Array:
	var achados: Array = []
	var seguro := Rect2(tela * AREA_SEGURA, tela * (1.0 - 2.0 * AREA_SEGURA)).grow(SEGURA_FOLGA)
	for i in frases.size():
		var f: Dictionary = frases[i]
		var r: Rect2 = f.rect
		if not seguro.encloses(r):
			achados.append("%s: «%s» fora da área segura (%s)" % [hora(t), _curta(f.frase), _ret(r)])
		if int(f.tam) < FONTE_MIN:
			achados.append("%s: «%s» com letra de %d px (o mínimo é %d)" % [hora(t), _curta(f.frase), int(f.tam), FONTE_MIN])
		var c := float(f.get("contraste", -1.0))
		if c >= 0.0 and c < CONTRASTE_MIN:
			achados.append("%s: «%s» com contraste %.1f:1 (o mínimo é %.1f)" % [hora(t), _curta(f.frase), c, CONTRASTE_MIN])
		for j in range(i + 1, frases.size()):
			var g: Dictionary = frases[j]
			if _sem_numeros(g.frase) == _sem_numeros(f.frase) and _mesmo_lugar(r, g.rect, int(f.tam)):
				continue
			var inter := r.intersection(g.rect)
			if inter.get_area() <= 0.0:
				continue
			var menor := minf(r.get_area(), g.rect.get_area())
			if menor > 0.0 and inter.get_area() / menor >= SOBREPOSICAO_MIN:
				achados.append("%s: «%s» encavalada com «%s» (%s e %s)" % [hora(t), _curta(f.frase), _curta(g.frase), _ret(r), _ret(g.rect)])
	return achados


static func _mesmo_lugar(a: Rect2, b: Rect2, tam: int) -> bool:
	var d := (a.get_center() - b.get_center()).abs()
	return d.x <= 0.4 * float(tam) and d.y <= 0.15 * float(tam)


static func relogios_na_tela(t: float, chave: String, frases: Array) -> Array:
	var obs: Array = []
	var so_s := RegEx.create_from_string("^(\\d+) s$")
	var mm_ss := RegEx.create_from_string("(\\d+):(\\d\\d)$")
	for f in frases:
		var frase := str(f.frase)
		var resta := -1.0
		var m := so_s.search(frase)
		if m != null:
			resta = float(m.get_string(1))
		else:
			m = mm_ss.search(frase)
			if m != null:
				resta = float(int(m.get_string(1)) * 60 + int(m.get_string(2)))
		if resta >= 0.0:
			var r: Rect2 = f.rect
			obs.append({"t": t, "slot": "%s · relógio na tela em %d,%d" % [chave, int(r.position.x), int(r.position.y)],
				"fase": "jogo", "resta": resta})
	return obs


static func resumir(achados: Array) -> Dictionary:
	var re_hora := RegEx.create_from_string("^\\d\\d:\\d\\d: ")
	var re_num := RegEx.create_from_string("\\d+")
	var grupos := {}
	var ordem: Array = []
	for a in achados:
		var cru := re_hora.sub(str(a), "")
		var chave := re_num.sub(cru, "#", true)
		if not grupos.has(chave):
			grupos[chave] = {"primeiro": str(a), "n": 0}
			ordem.append(chave)
		grupos[chave].n += 1
	var linhas: Array = []
	var primeiros: Array = []
	for chave in ordem:
		var g: Dictionary = grupos[chave]
		linhas.append(g.primeiro if int(g.n) == 1 else "%s (e mais %d iguais)" % [g.primeiro, int(g.n) - 1])
		primeiros.append(g.primeiro)
	return {"linhas": linhas, "primeiros": primeiros}


static func relogio_sobe(observacoes: Array) -> Array:
	var achados: Array = []
	var antes := {}
	for o in observacoes:
		if str(o.fase) != "jogo" or float(o.resta) < 0.0:
			antes.erase(o.slot)
			continue
		var slot := str(o.slot)
		if antes.has(slot) and float(o.resta) > float(antes[slot]) + 0.01:
			achados.append("o relógio de %s subiu de %.1f para %.1f s em %s" % [slot, antes[slot], float(o.resta), hora(float(o.t))])
		antes[slot] = float(o.resta)
	return achados


static func fim_sem_vencedor(eventos: Array) -> Array:
	var achados: Array = []
	for e in eventos:
		if str(e.get("evento", "")) == "terminou" and str(e.get("tipo", "minigame")) == "minigame" and e.has("slot") \
				and (not e.has("vencedor") or (int(e.vencedor) < 0 and not (int(e.vencedor) == -1 and str(e.get("genero", "")) == "coop"))):
			achados.append("o minigame %s terminou sem vencedor" % e.slot)
	return achados


static func minuscula(frases: Array) -> Array:
	var achados: Array = []
	for s in frases:
		if not comeca_com_maiuscula(str(s)):
			achados.append("frase começa com minúscula: «%s»" % _curta(str(s)))
	return achados


static func comeca_com_maiuscula(s: String) -> bool:
	for i in s.length():
		var c := s.substr(i, 1)
		if c >= "0" and c <= "9":
			return true
		if c.to_upper() != c.to_lower():
			return c == c.to_upper()
	return true


static func desempenho(eventos: Array) -> Array:
	var avisos: Array = []
	for e in eventos:
		if str(e.get("tipo", "")) == "desempenho" and float(e.get("pior_ms", 0.0)) > float(e.get("teto_ms", Quadros.TETO_MS)):
			avisos.append("%s: o pior quadro levou %.0f ms (o teto é %.0f), p99 de %.0f ms" % [Quadros.rotulo(e), float(e.pior_ms),
				float(e.get("teto_ms", Quadros.TETO_MS)), float(e.get("p99_ms", 0.0))])
	return avisos


static func razao(luz_a: float, luz_b: float) -> float:
	return (maxf(luz_a, luz_b) + 0.05) / (minf(luz_a, luz_b) + 0.05)


static func luminancia(c: Color) -> float:
	return 0.2126 * pow(c.r, 2.2) + 0.7152 * pow(c.g, 2.2) + 0.0722 * pow(c.b, 2.2)


static func hora(s: float) -> String:
	return "%02d:%02d" % [int(s) / 60, int(s) % 60]


static func _onde(q: Dictionary) -> String:
	return "%s%s" % [q.estado, " · " + str(q.sala) if str(q.sala) != "" else ""]


static func _sem_numeros(s: String) -> String:
	return RegEx.create_from_string("\\d+").sub(s, "#", true)


static func _curta(s: String) -> String:
	return s if s.length() <= 40 else s.substr(0, 39) + "…"


static func _ret(r: Rect2) -> String:
	return "%d,%d %dx%d" % [r.position.x, r.position.y, r.size.x, r.size.y]
