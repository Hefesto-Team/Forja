extends Node

var jogo: Node
var q := 0
var pasta := ""
var roteiro: Array = []
var _passo := 0
var _espera := 0
var _rodando := false
var _rapido := false


func _ready() -> void:
	pasta = OS.get_environment("SAIDA")
	if pasta == "":
		pasta = OS.get_user_data_dir()
	jogo = load("res://scenes/main.tscn").instantiate()
	add_child(jogo)
	var pedidas := OS.get_environment("FOTOS")
	_rapido = OS.get_environment("RAPIDO") == "1"
	if OS.get_environment("SEM_TREMOR") == "1":
		Opcoes.movimento = 1
	if _rapido:
		_janela(false)
	match OS.get_environment("ROTEIRO"):
		"salas":
			roteiro = _roteiro_das_salas()
		"bancada":
			roteiro = _roteiro_da_bancada()
		"partida":
			roteiro = _roteiro_da_partida()
		"extras":
			roteiro = _roteiro_dos_extras()
		"cavaleiro":
			roteiro = _roteiro_do_cavaleiro()
		"elenco":
			roteiro = _roteiro_do_elenco()
		"trailer":
			roteiro = _roteiro_do_trailer()
		"camera_luz":
			roteiro = _roteiro_da_camera_e_da_luz()
		"fim_coop":
			roteiro = _roteiro_do_fim_coop()
		_:
			roteiro = _roteiro_das_telas()
	if pedidas != "":
		var so := pedidas.split(",")
		for i in roteiro.size():
			if roteiro[i][0] == "foto" and not (roteiro[i][1] in so):
				roteiro[i] = ["espera", 1]


func _roteiro_das_telas() -> Array:
	return [
		["espera", 70], ["foto", "titulo"],
		["aperta", 0, Forja.CRUZ], ["espera", 60], ["foto", "play"],
		["ate", func() -> bool: return jogo.estado == "intro" and jogo.intro.t >= 9.5], ["foto", "introducao"],
		["ate", func() -> bool: return jogo.estado == "intro" and jogo.intro.t >= 18.0], ["foto", "introducao_armaduras"],
		["aperta", 0, Forja.CRUZ], ["espera", 40],
		["aperta", 1, Forja.CRUZ], ["aperta", 2, Forja.CRUZ], ["espera", 40],
		["aperta", 1, Forja.DIREITA], ["aperta", 2, Forja.BAIXO],
		["espera", 30], ["foto", "construcao"],
		["aperta", 0, Forja.CRUZ], ["espera", 30], ["aperta", 0, Forja.CRUZ], ["espera", 30], ["aperta", 0, Forja.CRUZ], ["espera", 30],
		["foto", "construcao_forjar"],
		["ate_pronto", 0], ["ate_pronto", 1], ["ate_pronto", 2],
		["espera", 150], ["foto", "salao"],
		["posiciona", 0, Vector3(2.0, 0.05, -6.0), PI], ["posiciona", 1, Vector3(-2.6, 0.05, 2.4), PI * 0.8],
		["posiciona", 2, Vector3(4.8, 0.05, 1.0), PI * 1.2],
		["anda", 0, Vector2(0.0, -0.5), 12], ["espera", 40], ["foto", "salao_portao"],
		["aviso", "P2 saiu do cabo: ligue de novo para voltar ao mesmo lugar"], ["aviso", "P2 voltou"],
		["espera", 12], ["foto", "aviso"],
		["segura", 0, Forja.CRUZ, true], ["eixo", 1, Forja.R2, 0.8], ["eixo", 0, Forja.LX, -0.9],
		["dedo", 2, 0, true, 0.3, 0.4], ["dedo", 2, 1, true, 0.72, 0.62],
		["aperta", 0, Forja.CREATE], ["espera", 30], ["foto", "diagnostico"] if Forja.bancada else ["espera", 1],
		["segura", 0, Forja.CRUZ, false], ["eixo", 1, Forja.R2, 0.0], ["eixo", 0, Forja.LX, 0.0],
		["dedo", 2, 0, false, 0.0, 0.0], ["dedo", 2, 1, false, 0.0, 0.0],
		["aperta", 0, Forja.CIRCULO], ["espera", 20],
		["vereditos"], ["aperta", 0, Forja.OPTIONS], ["espera", 20], ["foto", "pausa"],
		["aperta", 0, Forja.BAIXO] if Forja.bancada else ["espera", 1], ["espera", 6],
		["aperta", 0, Forja.BAIXO] if Forja.bancada else ["espera", 1], ["espera", 6],
		["aperta", 0, Forja.CRUZ] if Forja.bancada else ["espera", 1], ["espera", 40],
		["foto", "livro"] if Forja.bancada else ["espera", 1],
		["aperta", 0, Forja.CIRCULO], ["espera", 20],
		["sala", "galeria"], ["espera", 70], ["eixo", 0, Forja.R2, 1.0], ["eixo", 2, Forja.R2, 1.0], ["espera", 14], ["foto", "sala_galeria"],
		["eixo", 0, Forja.R2, 0.0], ["eixo", 2, Forja.R2, 0.0],
		["sala", "impacto"], ["espera", 150], ["foto", "sala_impacto"],
		["sala", "voz"], ["espera", 70], ["foto", "sala_voz"],
		["sala", "prova"], ["espera", 90], ["foto", "sala_prova"],
		["fim"],
	]


func _roteiro_da_camera_e_da_luz() -> Array:
	var no_podio := func() -> bool:
		return jogo.estado == "podio" and not jogo._trocando and jogo.placar._t > 2.0
	return [
		["sentar"], ["ao_salao"], ["espera", 150], ["foto", "luz_salao"],
		["podio_de_mentira"], ["ate", no_podio], ["espera", 90], ["foto", "luz_podio"],
		["fim"],
	]


func _roteiro_do_fim_coop() -> Array:
	var fase := func(f: String, t: float) -> Callable:
		return func() -> bool:
			return jogo.sala is SalaJogo and jogo.sala.fase == f and jogo.sala.t_fase >= t
	var r: Array = [["sentar"], ["ao_salao"], ["espera", 30]]
	var salas: Array = Array(OS.get_environment("SALAS").split(",")) if OS.get_environment("SALAS") != "" else ["voz"]
	var espalhados: Array = [
		["posiciona", 0, Vector3(-6.0, 0.05, 2.0), 0.0], ["posiciona", 1, Vector3(-2.0, 0.05, -2.0), 0.0],
		["posiciona", 2, Vector3(2.0, 0.05, 2.0), 0.0], ["posiciona", 3, Vector3(6.0, 0.05, -2.0), 0.0],
	]
	for id in salas:
		for aberto in [false, true]:
			r.append_array([["sala", id], ["ate", fase.call("jogo", 3.0)], ["termina"], ["ate", fase.call("fim", 0.1)]])
			if aberto:
				r.append_array(espalhados)
			r.append_array([["ate", fase.call("fim", 1.3)], ["foto", "fim_%s%s" % [id, "_aberto" if aberto else ""]],
				["ate", fase.call("fim", 2.6)], ["ao_salao"], ["espera", 30]])
	r.append(["fim"])
	return r


func _roteiro_do_cavaleiro() -> Array:
	return [
		["espera", 70],
		["aperta", 0, Forja.CRUZ], ["espera", 60],
		["ate", func() -> bool: return jogo.estado == "intro" and jogo.intro.t >= 3.0],
		["aperta", 0, Forja.CRUZ], ["espera", 40],
		["aperta", 1, Forja.CRUZ], ["aperta", 2, Forja.CRUZ], ["espera", 40],
		["aperta", 0, Forja.CIRCULO], ["aperta", 1, Forja.CIRCULO], ["aperta", 2, Forja.CIRCULO], ["espera", 10],
		["aperta", 1, Forja.BAIXO], ["espera", 6], ["aperta", 1, Forja.DIREITA], ["espera", 6],
		["aperta", 2, Forja.BAIXO], ["espera", 6], ["aperta", 2, Forja.BAIXO], ["espera", 30],
		["foto", "cav_montagem"],
		["aperta", 0, Forja.QUADRADO], ["aperta", 2, Forja.QUADRADO], ["espera", 10],
		["aperta", 0, Forja.TRIANGULO], ["aperta", 2, Forja.TRIANGULO], ["espera", 45], ["foto", "cav_trava"],
		["aperta", 0, Forja.QUADRADO], ["espera", 6],
		["aperta", 0, Forja.CRUZ], ["espera", 30], ["aperta", 0, Forja.CRUZ], ["espera", 30], ["aperta", 0, Forja.CRUZ], ["espera", 30],
		["foto", "cav_forjar"],
		["ate_pronto", 0], ["ate_pronto", 1], ["ate_pronto", 2],
		["espera", 150], ["foto", "cav_salao"],
		["fim"],
	]


func _roteiro_do_elenco() -> Array:
	var b := "willow-bruxa"
	var m := "willow-mumia"
	var e := "willow-esqueleto"
	var z := "willow-zumbi"
	return [
		["espera", 70],
		["aperta", 0, Forja.CRUZ], ["espera", 60],
		["ate", func() -> bool: return jogo.estado == "intro" and jogo.intro.t >= 3.0],
		["aperta", 0, Forja.CRUZ], ["espera", 40],
		["aperta", 1, Forja.CRUZ], ["aperta", 2, Forja.CRUZ], ["aperta", 3, Forja.CRUZ], ["espera", 40],
		["vestir", 0, [b, b, b]], ["vestir", 1, [m, m, m]], ["vestir", 2, [e, e, e]], ["vestir", 3, [z, z, z]],
		["espera", 45], ["foto", "elenco_inteiro"],
		["vestir", 0, [b, "female-c", e]], ["vestir", 1, ["male-a", z, m]], ["vestir", 2, [z, "male-d", b]],
		["vestir", 3, [m, e, "female-f"]],
		["espera", 45], ["foto", "elenco_misturado"],
		["ate_pronto", 0], ["ate_pronto", 1], ["ate_pronto", 2], ["ate_pronto", 3],
		["espera", 150], ["foto", "elenco_salao"],
		["fim"],
	]


func _roteiro_das_salas() -> Array:
	var no_salao := func() -> bool:
		return jogo.estado == "salao" and not jogo._trocando
	var fase := func(f: String, t: float) -> Callable:
		return func() -> bool:
			return jogo.sala is SalaJogo and jogo.sala.fase == f and jogo.sala.t_fase >= t
	var p1 := func(cond: Callable) -> Callable:
		return func() -> bool:
			return jogo.sala is SalaJogo and jogo.sala.fase == "jogo" and cond.call(jogo.sala, jogo.sala.j[0])
	var na_sala := func(cond: Callable) -> Callable:
		return func() -> bool:
			return jogo.sala is SalaJogo and jogo.sala.fase == "jogo" and cond.call(jogo.sala)
	var momentos := {
		"centelha": [
			["centelha_jogo", fase.call("jogo", 7.0)],
			["centelha_analogico", p1.call(func(sala, e) -> bool:
				var r = sala._runa_atual(0)
				return r != null and r.tipo == "analogico" and sala._contar(int(e.setores)) >= 4)],
			["centelha_fole", p1.call(func(sala, e) -> bool:
				var r = sala._runa_atual(0)
				return r != null and r.tipo == "gatilho" and e.estagio == 1)],
		],
		"viga": [
			["viga_travessia", fase.call("jogo", 6.0)],
			["viga_sinos", p1.call(func(_sala, e) -> bool: return e.trecho == 1 and e.t > 1.2)],
			["viga_pedra", p1.call(func(_sala, e) -> bool: return e.trecho == 2 and e.golpes >= 1)],
		],
		"molde": [
			["molde_tracar", p1.call(func(_sala, e) -> bool: return e.passo == 0 and e.ponto >= 2)],
			["molde_abrir", p1.call(func(_sala, e) -> bool: return e.passo == 1 and e.abertura > 0.3)],
			["molde_carimbar", p1.call(func(sala, e) -> bool: return e.passo == 2 and sala._no_ponto(e))],
		],
		"impacto": [
			["impacto_golpe", na_sala.call(func(sala) -> bool: return sala.estado == SalaImpacto.GOLPE and sala.t_estado > 0.25)],
			["impacto_escudo", na_sala.call(func(sala) -> bool:
				return sala.estado == SalaImpacto.VOANDO and sala.t_estado > 0.22 and sala.resposta == sala.atual.y)],
			["impacto_pergunta", na_sala.call(func(sala) -> bool: return sala.estado == SalaImpacto.PERGUNTA and sala.t_estado > 1.2)],
			["impacto_resposta", na_sala.call(func(sala) -> bool: return sala.estado == SalaImpacto.RESPOSTA and sala.t_estado > 0.3)],
		],
		"galeria": [
			["galeria_escuro", p1.call(func(_sala, e) -> bool: return e.passo == SalaGaleria.IDENTIFICAR and e.puxou)],
			["galeria_revela", p1.call(func(_sala, e) -> bool:
				return e.passo == SalaGaleria.REVELANDO and e.arma != SalaGaleria.NENHUMA and e.t > 0.5)],
			["galeria_tiro", p1.call(func(_sala, e) -> bool: return e.passo == SalaGaleria.ATIRAR and e.t > 2.0)],
			["galeria_municao", p1.call(func(_sala, e) -> bool: return e.passo == SalaGaleria.MUNICAO and e.t > 0.4)],
		],
		"canto": [
			["canto_canto", na_sala.call(func(sala) -> bool: return sala.estado == SalaCanto.CANTO and sala.notas_tocadas >= 2)],
			["canto_revela", na_sala.call(func(sala) -> bool:
				return sala.estado == SalaCanto.REVELA and sala.fonte != SalaCanto.TV and sala.t_estado > 0.5)],
			["canto_aposta", na_sala.call(func(sala) -> bool:
				if sala.estado != SalaCanto.REPETE or sala.fonte == SalaCanto.TV or sala.j[sala.fonte].toques.size() < 1:
					return false
				for l in sala.j:
					if l != sala.fonte and int(sala.j[l].aposta) >= 0:
						return true
				return false)],
			["canto_repete", na_sala.call(func(sala) -> bool:
				return sala.estado == SalaCanto.REPETE and sala.fonte != SalaCanto.TV and sala.j[sala.fonte].toques.size() >= 3)],
			["canto_coro", na_sala.call(func(sala) -> bool:
				return sala.estado == SalaCanto.REPETE and sala.fonte == SalaCanto.TV and sala.j[0].toques.size() >= 1 and sala.j[1].toques.size() >= 1)],
		],
		"caminhos": [
			["caminhos_treino", p1.call(func(_sala, e) -> bool: return e.estado == SalaCaminhos.TREINO and e.treino == 1 and e.t > 0.9)],
			["caminhos_anda", p1.call(func(_sala, e) -> bool: return e.estado == SalaCaminhos.ANDA and e.rodada >= 1 and e.passos >= 2)],
			["caminhos_revela", p1.call(func(_sala, e) -> bool: return e.estado == SalaCaminhos.REVELA and e.rodada >= 3 and e.t > 0.3)],
			["caminhos_fim_cedo", fase.call("fim", 0.15)],
		],
		"prova": [
			["prova_contagem", na_sala.call(func(sala) -> bool: return sala.etapa == SalaProva.CONTAGEM and sala.t_etapa > 1.3)],
			["prova_ja", na_sala.call(func(sala) -> bool: return sala.etapa == SalaProva.PARTIDA and sala.t_etapa > 0.2)],
			["prova_partida", na_sala.call(func(sala) -> bool: return sala.etapa == SalaProva.PARTIDA and sala.t_etapa > 24.0)],
			["prova_tiroteio", na_sala.call(func(sala) -> bool:
				return sala.etapa == SalaProva.PARTIDA and sala.t_etapa > 55.0 and sala.tiros.size() >= 3)],
			["prova_placar", na_sala.call(func(sala) -> bool: return sala.etapa == SalaProva.PLACAR and sala.t_etapa > 0.8)],
		],
		"voz": [
			["voz_chamado", na_sala.call(func(sala) -> bool:
				return sala.estado == SalaVoz.CHAMADO and sala.vez >= 0 and sala.j[sala.vez].chama > 0.45)],
			["voz_mudo", na_sala.call(func(sala) -> bool:
				var n := 0
				for l in sala.j:
					if sala.j[l].apertou_mudo:
						n += 1
				return sala.estado == SalaVoz.MUDO and n >= 2)],
			["voz_antes_do_susto", na_sala.call(func(sala) -> bool:
				return sala.estado == SalaVoz.ESPERA and sala.t_estado > SalaVoz.ESPERA_S - 0.5)],
			["voz_clarao", na_sala.call(func(sala) -> bool: return sala.estado == SalaVoz.SUSTO and sala.t_estado > 0.02)],
			["voz_susto", na_sala.call(func(sala) -> bool: return sala.estado == SalaVoz.SUSTO and sala.t_estado > 0.3)],
		],
	}
	var roteiro_salas: Array = [
		["ate", no_salao] if OS.get_environment("DIRETO") != "1" else ["sentar"],
	]
	var pedidas := OS.get_environment("SALAS")
	var salas: Array = Array(pedidas.split(",")) if pedidas != "" else ["centelha", "viga", "molde"]
	for id in salas:
		roteiro_salas.append_array([["sala", id], ["ate", fase.call("aviso", 1.7)], ["foto", id + "_aviso"]])
		for m in momentos.get(id, []):
			roteiro_salas.append_array([["ate", m[1]], ["foto", m[0]]])
		if OS.get_environment("PARAR") == "1":
			continue
		roteiro_salas.append_array([["ate", fase.call("fim", 1.4)], ["foto", id + "_fim"], ["ate", no_salao]])
	if OS.get_environment("PARAR") != "1":
		roteiro_salas.append_array([["foto", "salao_depois"]])
	if "prova" in salas:
		roteiro_salas.append_array([["posiciona", 0, Vector3(0.0, 0.05, 2.1), PI], ["espera", 40], ["foto", "salao_bigorna"]])
	roteiro_salas.append_array([["fim"]])
	return roteiro_salas


func _roteiro_da_partida() -> Array:
	var no_salao := func() -> bool:
		return jogo.estado == "salao" and not jogo._trocando
	var jogo_andou := func() -> bool:
		return jogo.sala is SalaJogo and jogo.sala.fase == "jogo" and not jogo.sala.treinando and jogo.sala.t_fase >= 9.0 and not jogo._trocando
	var no_treino := func() -> bool:
		return jogo.sala is SalaJogo and jogo.sala.fase == "jogo" and jogo.sala.t_fase > 0.4
	var no_placar := func() -> bool:
		return jogo.overlay == "placar" and jogo.placar._t > Placar.T_PRONTO + 0.2
	var no_podio := func() -> bool:
		return jogo.estado == "podio" and not jogo._trocando and jogo.placar._t > 2.0
	var no_intervalo := func() -> bool:
		return jogo.estado == "intervalo" and jogo._intervalo_ms > 700.0
	var r: Array = [
		["ate", no_salao],
		["posiciona", 0, Vector3(0.0, 0.05, 2.1), PI], ["espera", 40], ["foto", "partida_bigorna"],
		["aperta", 0, Forja.QUADRADO], ["espera", 20], ["foto", "partida_escolha"],
		["aperta", 0, Forja.DIREITA], ["espera", 10], ["aperta", 0, Forja.BAIXO], ["espera", 6], ["aperta", 0, Forja.DIREITA], ["espera", 6],
		["aperta", 0, Forja.BAIXO], ["espera", 6], ["aperta", 0, Forja.ESQUERDA], ["espera", 20], ["foto", "partida_escolha_sorteada"],
		["aperta", 0, Forja.DIREITA], ["espera", 6], ["aperta", 0, Forja.CIMA], ["espera", 6], ["aperta", 0, Forja.ESQUERDA], ["espera", 6],
		["aperta", 0, Forja.CIMA], ["espera", 6], ["aperta", 0, Forja.ESQUERDA], ["aperta", 0, Forja.ESQUERDA], ["espera", 10],
		["aperta", 0, Forja.CRUZ],
	]
	for i in 3:
		if i == 0:
			r.append_array([["ate", no_treino], ["foto", "partida_treino"]])
		r.append_array([["ate", jogo_andou]])
		if i == 0:
			r.append_array([["foto", "partida_sala"]])
		r.append_array([["termina"], ["ate", func() -> bool: return jogo.overlay == "placar" and jogo.placar._t > 0.9],
			["foto", "partida_placar_%d_contando" % (i + 1)], ["ate", no_placar], ["foto", "partida_placar_%d" % (i + 1)]])
		if i == 1:
			r.append_array([["ate", no_intervalo], ["foto", "partida_intervalo"]])
	r.append_array([["ate", no_podio], ["foto", "partida_podio"], ["fim"]])
	return r


func _roteiro_do_trailer() -> Array:
	var r: Array = [
		["espera", 200],
		["ate", func() -> bool: return jogo.estado == "intro"], ["espera", 240], ["aperta", 0, Forja.CRUZ],
		["ate", func() -> bool: return jogo.estado == "lobby" and not jogo._trocando],
		["espera", 60], ["aperta", 1, Forja.DIREITA], ["aperta", 2, Forja.BAIXO], ["espera", 50],
		["ate", func() -> bool: return jogo.estado == "salao" and not jogo._trocando],
		["espera", 150],
	]
	for s in [["galeria", 520], ["impacto", 520], ["viga", 460], ["molde", 400], ["prova", 700]]:
		r.append_array([["sala_cortina", s[0]], ["espera", 110 + int(s[1])]])
	r.append_array([["podio_de_mentira"], ["espera", 300], ["creditos"], ["espera", 200], ["fim"]])
	return r


func _roteiro_dos_extras() -> Array:
	return [
		["espera", 70], ["foto", "titulo"],
		["aperta", 0, Forja.TRIANGULO], ["espera", 70], ["foto", "creditos"],
		["aperta", 0, Forja.CIRCULO], ["espera", 20],
		["aperta", 0, Forja.CRUZ], ["ate", func() -> bool: return jogo.estado == "intro" and jogo.intro.t > 1.0], ["aperta", 0, Forja.CRUZ], ["espera", 40],
		["aperta", 1, Forja.CRUZ], ["espera", 30],
		["foto", "lobby"],
		["aperta", 1, Forja.OPTIONS], ["espera", 10], ["aperta", 1, Forja.BAIXO], ["espera", 6], ["aperta", 1, Forja.CRUZ], ["espera", 10],
		["aperta", 1, Forja.BAIXO], ["espera", 6],
		["aperta", 1, Forja.ESQUERDA], ["espera", 20], ["foto", "opcoes"], ["fim"],
	]


func _roteiro_da_bancada() -> Array:
	var na_bancada := func(cond: Callable) -> Callable:
		return func() -> bool:
			return jogo.sala is SalaBancada and cond.call(jogo.sala)
	return [
		["ate", na_bancada.call(func(b) -> bool: return b.linhas.size() == 0 and b.agora.contains("fale agora"))],
		["espera", 30], ["foto", "bancada_medindo"],
		["ate", na_bancada.call(func(b) -> bool: return b.acabou)], ["foto", "bancada_fim"], ["fim"],
	]


func _janela(cheia: bool) -> void:
	get_window().size = Vector2i(1920, 1080) if cheia else Vector2i(480, 270)
	get_viewport().scaling_3d_scale = 1.0 if cheia else 0.5


func _process(_dt: float) -> void:
	q += 1
	if q % 300 == 0:
		print("quadro %d em %.0f s (janela %s) estado %s" % [q, Time.get_ticks_msec() / 1000.0, get_window().size, jogo.estado])
	if _rodando:
		return
	if _espera > 0:
		_espera -= 1
		return
	_rodando = true
	await _rodar()
	_rodando = false


func _rodar() -> void:
	while _passo < roteiro.size():
		var p: Array = roteiro[_passo]
		_passo += 1
		match p[0]:
			"espera":
				_espera = p[1]
				return
			"foto":
				if _rapido:
					_janela(true)
					for i in 6:
						await get_tree().process_frame
				var img := get_viewport().get_texture().get_image()
				img.save_png(pasta.path_join(p[1] + ".png"))
				print("foto: ", p[1], " (quadro ", q, ")")
				if _rapido:
					_janela(false)
			"ate_pronto":
				var n := 0
				while not jogo.lobby.prontos[p[1]] and n < 40:
					Forja.ctl.simulador_botao(p[1], Forja.CRUZ, true)
					for i in 3:
						await get_tree().process_frame
					Forja.ctl.simulador_botao(p[1], Forja.CRUZ, false)
					for i in 17:
						await get_tree().process_frame
					n += 1
			"ate":
				var cond: Callable = p[1]
				var n := 0
				while not cond.call() and n < 20000:
					await get_tree().process_frame
					n += 1
				if n >= 20000:
					printerr("o momento não chegou: passo %d" % _passo)
			"exige":
				var cond: Callable = p[1]
				var n := 0
				while not cond.call() and n < int(p[3]):
					await get_tree().process_frame
					n += 1
				if n >= int(p[3]):
					printerr("FALHOU: o fluxo parou antes de %s (quadro %d, estado %s)" % [p[2], q, jogo.estado])
					get_tree().quit(1)
					return
				print("chegou: %s (quadro %d)" % [p[2], q])
			"ao_portao":
				var g: Dictionary = jogo.salao.portoes[p[2]]
				var j: Node3D = jogo.jogadores[p[1]]
				j.global_position = g.pos + g.frente * 1.4 + Vector3(0, 0.05, 0)
			"vestir":
				for k in 3:
					jogo.lobby._encaixar(p[1], k, {"valor": p[2][k], "roleta": false})
			"aperta":
				Forja.ctl.simulador_botao(p[1], p[2], true)
				await get_tree().process_frame
				await get_tree().process_frame
				Forja.ctl.simulador_botao(p[1], p[2], false)
				await get_tree().process_frame
			"segura":
				Forja.ctl.simulador_botao(p[1], p[2], p[3])
			"eixo":
				Forja.ctl.simulador_eixo(p[1], p[2], p[3])
			"giro":
				Forja.ctl.simulador_giro(p[1], p[2])
			"dedo":
				Forja.ctl.simulador_dedo(p[1], p[2], p[3], p[4], p[5])
			"anda":
				Forja.ctl.simulador_eixo(p[1], Forja.LX, p[2].x)
				Forja.ctl.simulador_eixo(p[1], Forja.LY, p[2].y)
				for i in p[3]:
					await get_tree().process_frame
				Forja.ctl.simulador_eixo(p[1], Forja.LX, 0.0)
				Forja.ctl.simulador_eixo(p[1], Forja.LY, 0.0)
			"posiciona":
				var j: Node3D = jogo.jogadores[p[1]]
				j.global_position = p[2]
				j.rotation.y = p[3]
			"aviso":
				jogo.hud.mostrar_aviso(p[1])
			"vereditos":
				Forja.veredito(0, "botoes", Forja.PASSOU, Forja.NIVEL_REAGIU, "apertar ✕ ○ □ △", "os quatro chegaram")
				Forja.veredito(1, "vibracao_forte", Forja.FALHOU, Forja.NIVEL_OBEDECEU, "motor esquerdo, às cegas", "a pessoa disse direita duas vezes")
				Forja.veredito(2, "lightbar", Forja.PASSOU, Forja.NIVEL_OBEDECEU, "cor sorteada: verde", "a pessoa disse verde")
			"sentar":
				for pad in Forja.pads():
					if int(pad.lugar) < 0:
						var lugar := Forja.entrar(int(pad.pad))
						if lugar >= 0:
							jogo.lobby.entrou(lugar)
				jogo._sincronizar_jogadores()
				for i in 30:
					await get_tree().process_frame
			"ao_salao":
				jogo._ir_para_o_salao(false)
			"sala":
				jogo._entrar_na_sala(p[1], false)
			"termina":
				jogo.sala.terminar()
			"sala_cortina":
				jogo._entrar_na_sala(p[1], true)
			"podio_de_mentira":
				var pa := Partida.nova(3, false, 7, jogo.ORDEM_DO_FOGO)
				pa.registrar("galeria", [40, 90, 60, 20], [0, 1, 2, 3])
				pa.registrar("impacto", [70, 80, 30, 50], [0, 1, 2, 3])
				pa.registrar("prova", [30, 100, 90, 10], [0, 1, 2, 3])
				jogo.partida = pa
				jogo._trocar(jogo._ir_para_o_podio)
			"creditos":
				jogo.placar.visible = false
				jogo.estado = "titulo"
				jogo._abrir_overlay("creditos", 0)
			"fim":
				get_tree().quit()
				return
