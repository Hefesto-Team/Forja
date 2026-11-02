extends Node3D

const ORDEM_DO_FOGO := ["centelha", "viga", "molde", "impacto", "galeria", "canto", "caminhos", "voz", "prova"]

var estado := "titulo"
var fogo := -1
var partida: Partida = null
var _partidas := 0
var _blocos_do_podio: Node3D = null
var _confete_t := 0.0
var salao: Salao
var jogadores: Array[ForjaPlayer] = []
var sala: Sala
var sala_id := ""
var camera: Camera3D
var _cam_pos := Vector3(0, 6, 14)
var _cam_olhar := Vector3(0, 1, 0)
var _t := 0.0

var ui: Control
var titulo: TelaTitulo
var lobby: TelaLobby
var hud: HudJogo
var visor: Visor
var painel: PainelSala
var resultado: TelaResultado
var diagnostico: Diagnostico
var livro: Livro
var pausa: Pausa
var escolha: EscolhaPartida
var placar: Placar
var tela_opcoes: TelaOpcoes
var tela_virar: TelaVirar
var creditos: TelaCreditos
var cortina: ColorRect
var overlay := ""
var _trocando := false
var _stick_antes := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _portao_perto := ""
var _robo_placar_rodada := -1
var _robo_placar_t := 0.0
var _som_de_quem := ""
var _caiu := {}
var intro: TelaIntro
var _viu_a_intro := false
var _t_titulo := 0.0
var play_ms := -1
var _toca_titulo: AudioStreamPlayer
var _mapa_titulo := {}
var _titulo_pos_ant := 0.0
var _titulo_voltas := 0
var _foco_do_titulo: CameraAttributesPractical
var _robo_estado := ""
var _robo_espera := 0.0
var _virar_espera := -1.0
var _virar_clunk := false
var _virar_caneta := false
var _intervalo_ms := 0.0
var _intervalo_gesto := 0.0
var _intervalo_vez := 0
var _robo_intervalo_t := -1.0
var jogados_na_noite := {}
const INTERVALO_GUARDA_MS := 500.0


func _ready() -> void:
	camera = $Camera3D
	_ambiente()
	salao = Salao.new()
	salao.name = "Salao"
	add_child(salao)
	for l in 4:
		var p := ForjaPlayer.new()
		p.montar(l)
		p.visible = false
		p.controlavel = false
		add_child(p)
		p.global_position = salao.pedestais[l]
		jogadores.append(p)
	_interface()
	pausa.escolheu.connect(_na_pausa)
	Forja.pads_mudaram.connect(_ao_mudar_os_controles)
	escolha.escolheu.connect(_comecar_a_partida.bind(true))
	Forja.registrar("FORJA %s" % Forja.versao())
	var quadros := Quadros.new()
	quadros.name = "Quadros"
	quadros.fonte = trecho
	add_child(quadros)
	_mostrar("titulo")
	_abrir_pelos_args.call_deferred()


func _exit_tree() -> void:
	if salao and salao.get_parent() == null:
		salao.free()


func trecho() -> Dictionary:
	if _trocando:
		return {"trecho": "troca"}
	var t := {"trecho": estado}
	if estado == "sala" and sala:
		t["slot"] = str(sala.id)
		var fase = sala.get("fase")
		if fase != null:
			t["fase"] = str(fase)
	if overlay != "":
		t["overlay"] = overlay
	return t


var env: Environment
const ESCALA_NA_MONTAGEM := 1.9


func _ambiente() -> void:
	RenderingServer.set_default_clear_color(Tema.FITA)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Tema.FITA
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.82
	env.ssao_enabled = false
	env.fog_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	acender(-1)


func acender(numero: int, lado_b := false) -> void:
	var luz := Tema.luz_da_secao(numero, lado_b)
	env.background_color = Tema.FITA
	env.ambient_light_color = luz.preenchimento
	env.ambient_light_energy = 0.42
	env.fog_light_color = luz.nevoa
	env.fog_density = luz.densidade
	env.glow_enabled = true
	env.fog_enabled = true
	var sol := get_node_or_null("Sol") as DirectionalLight3D
	if sol:
		sol.visible = true
		sol.light_color = luz.preenchimento
	if sala and numero > 0:
		sala.acender(luz)
	elif salao:
		salao.acender(luz)


func _interface() -> void:
	ui = Control.new()
	ui.name = "UI"
	ui.theme = Tema.tema()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Interface.add_child(ui)
	titulo = TelaTitulo.new()
	lobby = TelaLobby.new()
	lobby.jogadores = jogadores
	lobby.salao = salao
	hud = HudJogo.new()
	hud.camera = camera
	painel = PainelSala.new()
	resultado = TelaResultado.new()
	diagnostico = Diagnostico.new()
	livro = Livro.new()
	pausa = Pausa.new()
	escolha = EscolhaPartida.new()
	placar = Placar.new()
	tela_opcoes = TelaOpcoes.new()
	creditos = TelaCreditos.new()
	intro = TelaIntro.new()
	tela_virar = TelaVirar.new()
	for c in [titulo, lobby, hud, painel, resultado, diagnostico, livro, tela_virar, pausa, escolha, placar, tela_opcoes, creditos, intro]:
		ui.add_child(c)
	visor = Visor.new()
	visor.jogadores = jogadores
	visor.hud = hud
	ui.add_child(visor)
	ui.move_child(visor, hud.get_index() + 1)
	lobby.visor = visor
	placar.virou.connect(_virou_no_placar)
	cortina = ColorRect.new()
	cortina.color = Color(Tema.FITA, 0.0)
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(cortina)
	resultado.visible = false
	diagnostico.visible = false
	livro.visible = false
	pausa.visible = false
	escolha.visible = false
	placar.visible = false
	tela_virar.visible = false
	tela_opcoes.visible = false
	creditos.visible = false
	intro.visible = false
	intro.musica_do_titulo_volta.connect(_tocar_o_titulo)
	tela_opcoes.mudou.connect(func(_c: String) -> void: Forja.aplicar_opcoes())


func _abrir_pelos_args() -> void:
	var tela := ""
	var n_partida := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tela="):
			tela = a.substr(7)
		if a.begins_with("--partida="):
			n_partida = int(a.substr(10))
	var sala_pedida := Forja.sala_pedida
	if sala_pedida == "giro":
		sala_pedida = "viga"
	var pede_o_fogo := "--prova-de-fogo" in OS.get_cmdline_user_args()
	var experimento := Forja.experimento != ""
	if sala_pedida != "" or pede_o_fogo or experimento or n_partida > 0 or tela in ["lobby", "salao", "diagnostico", "livro"]:
		await get_tree().process_frame
		await get_tree().process_frame
		_todos_entram()
	if experimento:
		_ir_para_o_salao(false)
		_entrar_na_sala("bancada", false)
		return
	if pede_o_fogo:
		_ir_para_o_salao(false)
		_comecar_a_prova_de_fogo(false)
		return
	if n_partida > 0:
		_ir_para_o_salao(false)
		_comecar_a_partida(n_partida, "--sorteada" in OS.get_cmdline_user_args(), false)
		return
	if sala_pedida != "" and Catalogo.existe(sala_pedida):
		_ir_para_o_salao(false)
		_entrar_na_sala(sala_pedida, false)
		return
	match tela:
		"lobby":
			_mostrar("lobby")
		"salao":
			_ir_para_o_salao(false)
		"diagnostico":
			_ir_para_o_salao(false)
			_abrir_overlay("diagnostico", 0)
		"livro":
			_ir_para_o_salao(false)
			_abrir_overlay("livro", 0)


func _todos_entram() -> void:
	for p in Forja.pads():
		if int(p.lugar) < 0:
			Forja.entrar(int(p.pad))
	_sincronizar_jogadores()
	for l in 4:
		if Forja.ocupado(l):
			Itens.escolhido[l] = jogadores[l].item_i


func _mostrar(qual: String) -> void:
	var antes := estado
	var era_lobby := antes == "lobby"
	estado = qual
	if antes == "titulo" and qual != "titulo":
		_placas_do_salao(true)
	if era_lobby and qual != "lobby":
		Ritmo.parar()
		for l in 4:
			Forja.gatilhos_off(l)
	if qual == "titulo":
		_t_titulo = 0.0
		titulo.play_desde = -1.0
		_tocar_o_titulo()
		_placas_do_salao(false)
	elif qual == "lobby":
		_toca_titulo = null
		var m := Musica.mapa("MUS_TELA_CONSTRUCAO")
		Ritmo.tocar("MUS_TELA_CONSTRUCAO", m.bpm, m.primeiro_tempo)
	elif qual == "virar":
		_toca_titulo = null
		Musica.calar()
	elif qual != "intro":
		_toca_titulo = null
		Musica.tocar(Catalogo.apelido(sala_id) if qual == "sala" else ("salao" if qual == "intervalo" else qual))
	titulo.visible = qual == "titulo"
	intro.visible = qual == "intro"
	lobby.visible = qual == "lobby"
	tela_virar.visible = qual in ["virar", "intervalo"]
	hud.visible = _hud_visivel()
	if qual != "salao":
		hud.vencidas = -1
		hud.dica_presa = {}
	salao.pausar_ambiente(not qual in ["salao", "intervalo"])
	if qual == "salao" and not Forja.som_pronto():
		Forja.som_preparar(Forja.PAPEL_ALTO_FALANTE)
	salao.pedestais_no.visible = qual in ["lobby", "podio", "intro", "intervalo"]
	salao.modo_montagem(qual == "lobby")
	salao.acender_focos(qual in ["lobby", "podio"])
	_focar_o_titulo(qual == "titulo")
	for p in jogadores:
		p.contornar(ForjaPlayer.CONTORNO_MONTAGEM if qual == "lobby" else ForjaPlayer.CONTORNO_JOGO)
	if qual != "sala":
		acender(0 if qual == "podio" else -1, qual == "intervalo")
		PosFita.gastar(partida.passo + 1 if partida and qual in ["virar", "intervalo"] else 1)
	_palco_da_montagem(qual == "lobby")
	for p in jogadores:
		p.palco = qual in ["salao", "podio", "intervalo"]
		p.scale = Vector3.ONE * (ESCALA_NA_MONTAGEM if qual == "lobby" else 1.0)
		p.etiqueta_no_mundo(qual != "lobby")
	if qual == "lobby" or qual == "intervalo":
		for l in 4:
			var p := jogadores[l]
			p.controlavel = false
			p.global_position = salao.pedestais[l]
			p.rotation.y = 0.0
		_sincronizar_jogadores()
		lobby.abrir()


func _palco_da_montagem(ligado: bool) -> void:
	var sol := get_node_or_null("Sol") as DirectionalLight3D
	if sol:
		sol.visible = not ligado
	env.glow_enabled = not ligado
	env.fog_enabled = not ligado
	if not ligado:
		return
	env.background_color = Tema.PRETO_DA_MONTAGEM
	env.ambient_light_energy = 0.1
	env.fog_density = 0.0


func _sincronizar_jogadores() -> void:
	for l in 4:
		var ocupado := Forja.ocupado(l)
		var p := jogadores[l]
		if ocupado and not p.visible:
			p.visible = true
			if estado == "lobby":
				p.global_position = salao.pedestais[l]
				p.rotation.y = 0.0
				p.gesto("emote-yes", 1.0)
		elif not ocupado and p.visible:
			p.visible = false
			lobby.prontos[l] = false
	_abrir_o_som()


func _ao_mudar_os_controles() -> void:
	var voltou := false
	for l in 4:
		if not Forja.ocupado(l):
			_caiu.erase(l)
		elif not Forja.lugar(l).get("conectado", false):
			_caiu[l] = true
		elif _caiu.has(l):
			_caiu.erase(l)
			voltou = true
	if voltou:
		_abrir_o_som(true)


func _abrir_o_som(refazer := false) -> void:
	var quem := ""
	for l in 4:
		if Forja.ocupado(l):
			quem += str(l)
	if quem == _som_de_quem and not refazer:
		return
	var antes := _som_de_quem
	_som_de_quem = quem
	var papel := Forja.PAPEL_ALTO_FALANTE
	if estado == "sala" and sala is SalaJogo and (sala as SalaJogo).papel_som >= 0:
		papel = (sala as SalaJogo).papel_som
	Forja.som_preparar(papel)
	for l in 4:
		if Forja.ocupado(l) and not str(l) in antes:
			Som.pio(l, jogadores[l].modelo_i)


func _trocar(acao: Callable) -> void:
	if _trocando:
		return
	_trocando = true
	Som.tocar("transicao", null, -10.0)
	var tw := create_tween()
	tw.tween_property(cortina, "color:a", 1.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	acao.call()
	_cam_pos = _pose_da_camera()[0]
	_cam_olhar = _pose_da_camera()[1]
	var tw2 := create_tween()
	tw2.tween_property(cortina, "color:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw2.finished
	_trocando = false


func _ir_para_o_lobby() -> void:
	_sair_da_sala()
	if salao.get_parent() == null:
		add_child(salao)
	for l in 4:
		lobby.prontos[l] = false
	lobby.contagem = -1.0
	Forja.silencio_todos()
	_mostrar("lobby")


func _ir_para_o_salao(com_cortina := true) -> void:
	var feito := func():
		_sair_da_sala()
		if salao.get_parent() == null:
			add_child(salao)
		var i := 0
		for p in jogadores:
			if not p.visible:
				continue
			var volta := salao.saida_do_portao(Catalogo.apelido(sala_id), p.lugar) if sala_id != "" else Vector3(-3.0 + i * 2.0, 0.05, 3.2)
			p.global_position = volta
			p.controlavel = true
			p.visible = Forja.ocupado(p.lugar)
			i += 1
		_mostrar("salao")
		var de_onde: Vector3 = _pose_da_camera()[0]
		for p in jogadores:
			if p.visible:
				p.olhar_para(de_onde)
		salao.mostrar_colecao(partida != null and partida.lado() == "B")
		hud.vencidas = Colecao.secoes_acesas()
		hud.sala = {}
		hud.status_da_sala = ["", "", "", ""]
		hud.lado = partida.lado() if partida else "A"
		hud.da_sala = null
	if com_cortina:
		_trocar(feito)
	else:
		feito.call()
		_cam_pos = _pose_da_camera()[0]
		_cam_olhar = _pose_da_camera()[1]


func _entrar_na_sala(id: String, com_cortina := true, pronta: Sala = null) -> void:
	if pronta == null and not Catalogo.existe(id):
		return
	var feito := func():
		_sair_da_sala()
		if salao.get_parent() != null:
			remove_child(salao)
		sala_id = id
		sala = pronta if pronta != null else Catalogo.criar(id)
		_marcar_jogado(sala.id)
		sala.name = "Sala"
		add_child(sala)
		var js: Array = []
		for p in jogadores:
			if p.visible:
				js.append(p)
		if fogo >= 0 and sala is SalaJogo:
			var sj := sala as SalaJogo
			sj.na_prova_de_fogo = "Prova de Fogo · sala %d de %d" % [fogo + 1, ORDEM_DO_FOGO.size()]
			sj.seguir = "Seguir a Prova de Fogo" if fogo + 1 < ORDEM_DO_FOGO.size() else "O livro da sessão"
		elif partida and sala is SalaJogo:
			var sj := sala as SalaJogo
			sj.na_prova_de_fogo = partida.rotulo()
			sj.seguir = "O placar"
		painel.escondido = false
		sala.entrar(js)
		sala.terminou.connect(_ao_terminar_a_sala)
		painel.sala = sala
		hud.create_livre = not (sala is SalaJogo and (((sala as SalaJogo).botoes_pedidos >> Forja.CREATE) & 1
			or (sala as SalaJogo).cega))
		_mostrar("sala")
		acender(sala.numero(), partida != null and partida.lado() == "B")
		PosFita.gastar(partida.passo + 1 if partida else 1)
		PosFita.rasgo_curto()
		hud.sala = {"nome": sala.nome, "acao": sala.acao}
		hud.dica_presa = {}
		hud.da_sala = sala
		hud.combo_max = [0, 0, 0, 0]
		var n := Musica.SALA_DA_SECAO.find(Catalogo.apelido(str(sala.id)))
		var lado_da_fita := partida.lado() if partida else "A"
		hud.trocar_etiqueta(str(Catalogo.secao(str(sala.id)).get("nome", sala.nome)), "LADO %s · FAIXA %02d" % [lado_da_fita, partida.passo + 1 if partida else maxi(n, 1)],
			Tema.tinta_da_secao(maxi(n, 0)), HudJogo.inclinacao_da_faixa(partida.semente if partida else 0, n), lado_da_fita == "B")
		sala.julgou.connect(visor.julgamento)
		sala.carimbou.connect(func(l: int, id_do_carimbo: String) -> void: visor.bater(l, id_do_carimbo))
		sala.falou.connect(visor.fala)
	if com_cortina:
		_trocar(feito)
	else:
		feito.call()
		_cam_pos = _pose_da_camera()[0]
		_cam_olhar = _pose_da_camera()[1]


func _marcar_jogado(slot: String) -> void:
	var s := Catalogo.secao(slot)
	if s.is_empty() or not slot in s.minigames:
		return
	jogados_na_noite[slot] = true
	for m in s.minigames:
		if not jogados_na_noite.has(m):
			return
	for m in s.minigames:
		jogados_na_noite.erase(m)
	jogados_na_noite[slot] = true


func _ao_terminar_a_sala() -> void:
	if estado != "sala" or overlay != "" or _trocando:
		return
	if sala_id == "bancada":
		return
	if sala is SalaJogo:
		_registrar_na_colecao(sala as SalaJogo)
	if partida and sala is SalaJogo:
		_placar_da_sala(sala as SalaJogo)
		return
	if fogo >= 0:
		fogo += 1
		if fogo < ORDEM_DO_FOGO.size():
			_entrar_na_sala(ORDEM_DO_FOGO[fogo])
			return
		fogo = -1
		Forja.registrar("Prova de Fogo: terminou")
		Forja.evento("sala", 0, {"evento": "prova_de_fogo", "o": "terminou"})
		Forja.gravar_relatorio()
		if "--sair-no-fim" in OS.get_cmdline_user_args():
			get_tree().quit()
			return
		_ir_para_o_salao()
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if estado == "salao" and overlay == "":
				_abrir_overlay("livro", 0))
		return
	_ir_para_o_salao()


func _registrar_na_colecao(sj: SalaJogo) -> void:
	var presentes: Array = []
	for l in 4:
		if sj.jogando[l]:
			presentes.append(l)
	var r := Colecao.registrar(Catalogo.apelido(sj.id), sj.pontos, presentes, sj.coop, sj.coop and sj.coop_venceu and sj.erros_do_grupo() == 0)
	for nome in r.desbloqueou:
		Forja.aviso.emit("%s na forja" % nome)
	if r.recorde >= 0:
		Forja.aviso.emit("Recorde da noite: P%d" % (r.recorde + 1))
		Musica.jingle("JIN_RECORDE")
		Forja.sentir(r.recorde, "acerto")


func _comecar_a_prova_de_fogo(com_cortina := true) -> void:
	fogo = 0
	Forja.registrar("Prova de Fogo: começou (semente %d)" % Forja.semente)
	Forja.evento("sala", 0, {"evento": "prova_de_fogo", "o": "começou"})
	_entrar_na_sala(ORDEM_DO_FOGO[0], com_cortina)


func _comecar_a_partida(n: int, sorteada: bool, com_cortina := true) -> void:
	if overlay != "":
		_fechar_overlay()
	fogo = -1
	partida = Partida.nova(n, sorteada, Forja.semente + _partidas, ORDEM_DO_FOGO, jogados_na_noite, Forja.semente)
	_partidas += 1
	var ids := ", ".join(partida.salas)
	Forja.registrar("Partida: começou, %d salas%s, nível %s (%s)" % [partida.salas.size(), ", sorteadas" if sorteada else "",
		Forja.NIVEIS[Forja.nivel], ids])
	Forja.evento("sala", 0, {"evento": "partida", "o": "começou", "salas": ids})
	_entrar_na_sala(partida.sala_atual(), com_cortina)


func _placar_da_sala(sj: SalaJogo) -> void:
	var presentes: Array = []
	for l in 4:
		if sj.jogando[l]:
			presentes.append(l)
	var e := partida.registrar(sala_id, sj.pontos, presentes)
	var linha: PackedStringArray = []
	for l in presentes:
		linha.append("P%d %dº +%d" % [l + 1, int(e.colocacao[l]), int(e.ganhos[l])])
	Forja.registrar("Partida: %s — %s" % [sj.nome, " · ".join(linha)])
	Forja.evento("sala", 0, {"evento": "partida", "o": "placar", "sala": sala_id, "ganhos": e.ganhos})
	_abrir_overlay("placar", 0)


func _seguir_a_partida() -> void:
	if partida.acabou():
		overlay = ""
		placar.visible = false
		_trocar(_ir_para_o_podio)
	elif partida.passo == partida.metade() and not partida.virou:
		_virar_espera = _ate_o_proximo_compasso()
		if _virar_espera <= 0.0:
			_virar_a_fita()
	else:
		overlay = ""
		placar.visible = false
		_entrar_na_sala(partida.sala_atual())


func _ate_o_proximo_compasso() -> float:
	var tocador: AudioStreamPlayer = null
	for c in Musica.get_children():
		if c is AudioStreamPlayer and c.playing and c.volume_db > -30.0:
			tocador = c
	if tocador == null:
		return 0.0
	var mapa := Musica.mapa(Musica.atual)
	var compasso := 4.0 * 60.0 / maxf(float(mapa.get("bpm", 120.0)), 30.0)
	var fase := fposmod(tocador.get_playback_position() - float(mapa.get("primeiro_tempo", 0.0)), compasso)
	return compasso - fase if fase > 0.02 else 0.0


func _virar_a_fita() -> void:
	_virar_espera = -1.0
	overlay = ""
	placar.visible = false
	_sair_da_sala()
	if salao.get_parent() == null:
		add_child(salao)
	_bonecos_nos_pedestais()
	_mostrar("virar")
	tela_virar.virar()
	_virar_clunk = false
	_virar_caneta = false
	Som.tocar("fx_virar", null, -6.0)
	for l in 4:
		if Forja.ocupado(l):
			Forja.sentir(l, "fita", 1600)
			Forja.gatilhos_off(l)
	Forja.evento("sala", 0, {"evento": "partida", "o": "virou", "passo": partida.passo})


func _bonecos_nos_pedestais() -> void:
	for p in jogadores:
		p.controlavel = false
		p.global_position = salao.pedestais[p.lugar]
		p.rotation.y = 0.0


func _quadro_virar(dt: float) -> void:
	if _atalhos_de_overlay():
		return
	tela_virar.andar(dt)
	if not _virar_clunk and tela_virar.ms >= TelaVirar.CLUNK_MS:
		_virar_clunk = true
		Forja.evento("momento", 0, {"slot": "virar", "nome": "fita_virada", "lugar": -1, "ms_desde_o_corte": int(round(tela_virar.ms))})
	if not _virar_caneta and tela_virar.ms >= TelaVirar.CANETA_MS:
		_virar_caneta = true
		Som.tocar("fx_caneta", null, -6.0)
	if tela_virar.ms >= TelaVirar.TOTAL_MS:
		_ir_para_o_intervalo()


func _ir_para_o_intervalo() -> void:
	partida.virou = true
	_intervalo_ms = 0.0
	_intervalo_gesto = 0.0
	_intervalo_vez = 0
	_robo_intervalo_t = -1.0
	_mostrar("intervalo")
	tela_virar.intervalo(partida.rotulo())
	_cam_pos = _pose_da_camera()[0]
	_cam_olhar = _pose_da_camera()[1]
	Forja.evento("sala", 0, {"evento": "partida", "o": "intervalo", "passo": partida.passo})


func _quadro_intervalo(dt: float) -> void:
	if _atalhos_de_overlay():
		return
	_intervalo_ms += dt * 1000.0
	_intervalo_gesto -= dt
	if _intervalo_gesto <= 0.0:
		var mapa := Musica.mapa(Musica.atual)
		_intervalo_gesto = 16.0 * 60.0 / maxf(float(mapa.get("bpm", 120.0)), 30.0)
		for k in 4:
			var l := (_intervalo_vez + k) % 4
			if Forja.ocupado(l):
				jogadores[l].gesto("emote-yes", 1.0)
				_intervalo_vez = l + 1
				break
	if Forja.robo:
		_robo_do_intervalo()
	if _intervalo_ms < INTERVALO_GUARDA_MS:
		return
	for l in 4:
		if Forja.ocupado(l) and Forja.apertou(l, Forja.CRUZ):
			Forja.sentir(l, "toque")
			Som.tocar("ui_confirma", null, -6.0)
			_entrar_na_sala(partida.sala_atual())
			return


func _robo_do_intervalo() -> void:
	if _intervalo_ms <= 2000.0 or (_robo_intervalo_t >= 0.0 and _intervalo_ms - _robo_intervalo_t <= 4000.0):
		return
	_robo_intervalo_t = _intervalo_ms
	for l in 4:
		if Forja.ocupado(l):
			Forja.robo_confirmar(l, 0.0)
			return


func _ir_para_o_podio() -> void:
	_sair_da_sala()
	if salao.get_parent() == null:
		add_child(salao)
	painel.escondido = false
	var lista := partida.podio(partida.presentes())
	for p in jogadores:
		p.controlavel = false
		p.preso = true
		p.global_position = _base_do_podio(p.lugar)
		p.rotation.y = 0.0
	_blocos_do_podio = Node3D.new()
	salao.add_child(_blocos_do_podio)
	if not Forja.som_pronto():
		Forja.som_preparar(Forja.PAPEL_ALTO_FALANTE)
	for e in lista:
		var l := int(e.lugar)
		var altura: float = [1.1, 0.7, 0.45, 0.25][clampi(int(e.degrau) - 1, 0, 3)]
		var bloco := CSGBox3D.new()
		bloco.size = Vector3(1.5, 1.0, 1.5)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Tema.OXIDO_BRILHO.lerp(Forja.cor_do_lugar(l), 0.25)
		Tema.emissivo(mat, 0.6 if int(e.degrau) == 1 else 0.0, l)
		bloco.material = mat
		var base: Vector3 = _base_do_podio(l)
		bloco.position = base + Vector3(0, -0.5, 0)
		bloco.scale = Vector3(1, 0.01, 1)
		_blocos_do_podio.add_child(bloco)
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var espera := 0.25 * (4 - int(e.degrau))
		tw.tween_property(bloco, "scale", Vector3(1, altura, 1), 0.7).set_delay(espera)
		tw.tween_property(bloco, "position", base + Vector3(0, altura * 0.5, 0), 0.7).set_delay(espera)
		tw.tween_property(jogadores[l], "global_position", base + Vector3(0, altura, 0), 0.7).set_delay(espera)
		if int(e.degrau) == 1:
			jogadores[l].gesto("emote-yes", 2.0)
			Forja.sentir(l, "perfeito", 400)
			get_tree().create_timer(0.9).timeout.connect(func() -> void:
				Som.tocar("vitoria_noite")
				Som.no_controle(l, "vitoria_noite", 0.8))
	_confete_t = 0.0
	_mostrar("podio")
	Musica.tocar("podio")
	hud.sala = {}
	hud.dica_presa = {}
	placar.nomes = hud.nomes.duplicate()
	placar.abrir(partida, true)
	placar.visible = true
	var frase := Placar.frase_do_vencedor(lista)
	Forja.registrar("Partida: terminou — P%d venceu, %s" % [int(lista[0].lugar) + 1, frase] if not lista.is_empty() else "Partida: terminou")
	Forja.evento("sala", 0, {"evento": "partida", "o": "terminou", "podio": lista.map(func(e): return int(e.lugar) + 1)})
	Forja.gravar_relatorio()


func _base_do_podio(l: int) -> Vector3:
	var b: Vector3 = salao.pedestais[l]
	return Vector3(b.x * 0.75, b.y, b.z)


func _quadro_podio() -> void:
	if not placar.pronto():
		return
	for e in partida.podio(partida.presentes()):
		if int(e.degrau) == 1 and jogadores[int(e.lugar)]._gesto <= 0.0:
			jogadores[int(e.lugar)].gesto("emote-yes", 2.0)
	_confete_t -= get_process_delta_time()
	if _confete_t <= 0.0:
		_confete_t = 0.45
		for e in partida.podio(partida.presentes()):
			if int(e.degrau) == 1:
				var alto: Vector3 = jogadores[int(e.lugar)].global_position + Vector3(randf_range(-1.2, 1.2), 3.2, randf_range(-0.6, 0.6))
				Efeitos.faiscas(salao, alto, Forja.cor_do_lugar(randi() % 4), Opcoes.confete(22), 0.9)
	if Forja.robo:
		if _robo_do_podio():
			return
	for l in 4:
		if not Forja.ocupado(l):
			continue
		if Forja.apertou(l, Forja.CRUZ):
			var n := partida.salas.size()
			var sorteada := partida.sorteada
			_sair_do_podio()
			_comecar_a_partida(n, sorteada)
			return
		if Forja.apertou(l, Forja.CIRCULO):
			_sair_do_podio()
			partida = null
			_ir_para_o_salao()
			return


func _robo_do_podio() -> bool:
	if "--sair-no-fim" in OS.get_cmdline_user_args() and placar._t > 3.0:
		get_tree().quit()
		return true
	return false


func _robo_do_placar() -> void:
	var rodada: int = _partidas * 100 + partida.historico.size() if partida else -1
	if placar._t <= Placar.T_PRONTO + 0.6:
		return
	if rodada == _robo_placar_rodada and placar._t - _robo_placar_t < 4.0:
		return
	_robo_placar_rodada = rodada
	_robo_placar_t = placar._t
	for l in 4:
		if Forja.ocupado(l):
			Forja.robo_confirmar(l, 0.0)
			return


func _sair_do_podio() -> void:
	placar.visible = false
	for p in jogadores:
		p.preso = false
	if is_instance_valid(_blocos_do_podio):
		_blocos_do_podio.queue_free()
	_blocos_do_podio = null


func _sair_da_sala() -> void:
	painel.sala = null
	hud.da_sala = null
	visor.vivos = []
	resultado.fechar()
	hud.create_livre = true
	if sala:
		sala.sair()
		sala.queue_free()
		sala = null
		for p in jogadores:
			p.controlavel = true
			p.visible = Forja.ocupado(p.lugar)


func _process(dt: float) -> void:
	_t += dt
	if estado == "lobby":
		_sincronizar_jogadores()
	if not _trocando:
		if overlay != "":
			_quadro_overlay()
		else:
			match estado:
				"titulo": _quadro_titulo(dt)
				"intro": _quadro_intro(dt)
				"lobby": _quadro_lobby(dt)
				"salao": _quadro_salao()
				"sala": _quadro_sala()
				"podio": _quadro_podio()
				"virar": _quadro_virar(dt)
				"intervalo": _quadro_intervalo(dt)
	if sala:
		for l in 4:
			hud.status_da_sala[l] = sala.status(l) if Forja.ocupado(l) else ""
	for l in 4:
		hud.combo[l] = sala.combo(l) if sala is SalaJogo and Forja.ocupado(l) else 0
		hud.pontos[l] = int(sala.pontos[l]) if sala is SalaJogo else -1
	if estado == "sala" and sala and sala.camera_modo == "corrida":
		sala.puxar_os_de_tras()
	_mover_camera(dt)
	for l in 4:
		_stick_antes[l] = Forja.mover(l)
	if Forja.robo:
		_robo(dt)


func _algum_pad_apertou(botao: int) -> int:
	for p in Forja.pads():
		if Forja.pad_apertou(int(p.pad), botao):
			return int(p.pad)
	return -1


func _quadro_titulo(dt: float) -> void:
	_t_titulo += dt
	var batidas := _batidas_do_titulo()
	titulo.batidas = batidas
	_achar_os_alto_falantes()
	var pulso := _pulso_da_forja(batidas, clampf(_t_titulo / 2.0, 0.0, 1.0))
	titulo.pulso = pulso
	salao.pulso = pulso
	titulo.contador_s = _t_titulo
	if not Forja.modulo:
		if titulo.play_desde < 0.0 and Forja.apertou(0, Forja.CRUZ):
			_dar_play(0)
	elif Forja.conectados() == 0:
		if titulo.play_desde < 0.0 and (Forja.tecla_apertou(KEY_ENTER) or Forja.tecla_apertou(KEY_SPACE)):
			if Forja.jogar_no_teclado():
				_dar_play(0)
	else:
		for p in Forja.pads():
			var i := int(p.pad)
			var l := int(p.lugar)
			var play := Forja.pad_apertou(i, Forja.CRUZ) or Forja.pad_apertou(i, Forja.OPTIONS)
			var sentou := false
			if l < 0 and play and titulo.play_desde < 0.0:
				l = Forja.entrar(i)
				if l >= 0:
					Forja.registrar("P%d entrou" % (l + 1))
					_achar_os_alto_falantes()
					sentou = true
			if l >= 0:
				for b in [Forja.CRUZ, Forja.CIRCULO, Forja.QUADRADO, Forja.TRIANGULO, Forja.OPTIONS]:
					if Forja.pad_apertou(i, b):
						if not sentou:
							Som.pio(l, jogadores[l].modelo_i)
						Forja.sentir(l, "toque")
						Forja.gatilhos_off(l)
						break
			if titulo.play_desde >= 0.0:
				continue
			if Forja.pad_apertou(i, Forja.TRIANGULO):
				_abrir_overlay("creditos", 0)
				return
			if play and l >= 0:
				_dar_play(l)
	if titulo.play_desde >= 0.0 and batidas >= ceil((titulo.play_desde + 4.0) / 4.0) * 4.0:
		_trocar(_ir_para_a_intro if not _viu_a_intro else _ir_para_o_lobby)


func _achar_os_alto_falantes() -> void:
	_abrir_o_som()


func _pulso_da_forja(batidas: float, entrada: float) -> float:
	return entrada * (0.55 + 0.45 * pow(1.0 - fposmod(batidas, 1.0), 3.0))


func _dar_play(l: int) -> void:
	Som.tocar("fx_play", null, -6.0)
	Forja.sentir(l, "fita")
	Forja.piscar(l, Tema.TUNGSTENIO, 0.4)
	get_tree().create_timer(0.15).timeout.connect(func() -> void: Som.no_controle(l, "fx_play", 0.7))
	titulo.play_desde = _batidas_do_titulo()
	play_ms = Time.get_ticks_msec()
	Forja.registrar("PLAY (P%d)" % (l + 1))


func _placas_do_salao(visivel: bool) -> void:
	for id in salao.portoes:
		var placa = salao.portoes[id].get("placa")
		if placa is Node3D:
			placa.visible = visivel


func _ir_para_a_intro() -> void:
	_viu_a_intro = true
	_mostrar("intro")
	intro.tocador = _toca_titulo
	intro.comecar(salao, jogadores)
	var fase := fposmod(_batidas_do_titulo(), 4.0)
	intro.t = fase * TelaIntro.BATIDA_S if fase < 2.0 else 0.0


func _quadro_intro(dt: float) -> void:
	_t_titulo += dt
	salao.pulso = _pulso_da_forja(_batidas_do_titulo(), 1.0)
	intro.quadro(dt)
	var pulou := false
	if intro.t > 0.5:
		if Forja.modulo:
			for p in Forja.pads():
				for b in [Forja.CRUZ, Forja.CIRCULO, Forja.QUADRADO, Forja.TRIANGULO, Forja.OPTIONS]:
					if Forja.pad_apertou(int(p.pad), b):
						pulou = true
		elif Forja.apertou(0, Forja.CRUZ):
			pulou = true
	if pulou or intro.acabou:
		_trocar(func() -> void:
			intro.terminar()
			_ir_para_o_lobby())


func _tocar_o_titulo() -> void:
	var slot: String = Musica.TELAS.titulo if not Musica.mapa_gerado(Musica.TELAS.titulo).is_empty() else "titulo"
	_toca_titulo = Musica.tocar_do_zero(slot)
	_mapa_titulo = Musica.mapa(slot)
	_titulo_pos_ant = 0.0
	_titulo_voltas = 0


func _batidas_do_titulo() -> float:
	if _toca_titulo == null or not _toca_titulo.playing:
		return _t_titulo * 115.0 / 60.0
	var pos := _toca_titulo.get_playback_position() + AudioServer.get_time_since_last_mix()
	var r := Ritmo.posicao_continua(pos, _titulo_pos_ant, _titulo_voltas, Musica.laco_s(_toca_titulo))
	_titulo_voltas = int(r[1])
	_titulo_pos_ant = pos
	var s := float(r[0]) - AudioServer.get_output_latency() - float(_mapa_titulo.get("primeiro_tempo", 0.0))
	return s * float(_mapa_titulo.get("bpm", 115.0)) / 60.0


func _focar_o_titulo(ligado: bool) -> void:
	if _foco_do_titulo == null:
		_foco_do_titulo = CameraAttributesPractical.new()
		_foco_do_titulo.dof_blur_far_distance = 3.0
		_foco_do_titulo.dof_blur_far_transition = 2.0
		_foco_do_titulo.dof_blur_amount = 0.06
		camera.attributes = _foco_do_titulo
	_foco_do_titulo.dof_blur_far_enabled = ligado


func _robo(dt: float) -> void:
	if _trocando or overlay != "" or not Forja.robo_confirma:
		return
	if estado != _robo_estado:
		_robo_estado = estado
		_robo_espera = 3.0 if estado == "titulo" else 0.6
	if estado == "lobby":
		for l in 4:
			lobby.robo(l, dt)
		return
	_robo_espera -= dt
	if _robo_espera > 0.0:
		return
	match estado:
		"titulo":
			if titulo.play_desde >= 0.0:
				return
			for l in 4:
				var lg := Forja.lugar(l)
				if bool(lg.get("conectado", false)) or bool(lg.get("reservado", false)):
					Forja.robo_apertar(l, Forja.CRUZ)
					_robo_espera = 3.0
					return


var _quadrado_t := {}


func _quadro_lobby(dt: float) -> void:
	_achar_os_alto_falantes()
	if _atalhos_de_overlay():
		return
	for p in Forja.pads():
		var i := int(p.pad)
		if int(p.lugar) >= 0 or not Forja.pad_segura(i, Forja.QUADRADO):
			_quadrado_t.erase(i)
			continue
		_quadrado_t[i] = float(_quadrado_t.get(i, 0.0)) + dt
		if float(_quadrado_t[i]) >= 1.0:
			Forja.trocar_lugar(i)
			_quadrado_t[i] = -INF
	for p in Forja.pads():
		if int(p.lugar) < 0 and Forja.pad_apertou(int(p.pad), Forja.CRUZ):
			var l := Forja.entrar(int(p.pad))
			if l >= 0:
				Forja.registrar("P%d entrou no lobby" % (l + 1))
				lobby.entrou(l)
				_sincronizar_jogadores()
	var dx := [0, 0, 0, 0]
	var dy := [0, 0, 0, 0]
	for l in 4:
		dx[l] = _passo(l, false)
		dy[l] = _passo(l, true)
	lobby.quadro(dt, dx, dy)
	_sincronizar_jogadores()
	var ocupados := 0
	var prontos := 0
	for l in 4:
		if Forja.ocupado(l) and bool(Forja.lugar(l).get("conectado", false)):
			ocupados += 1
			if lobby.prontos[l]:
				prontos += 1
	if ocupados > 0 and prontos == ocupados:
		if lobby.contagem < 0.0:
			lobby.contagem = 1.6
		lobby.contagem -= dt
		if lobby.contagem <= 0.0:
			lobby.contagem = -1.0
			_ir_para_o_salao()
	else:
		lobby.contagem = -1.0


func _quadro_salao() -> void:
	if _atalhos_de_overlay():
		return
	for q in jogadores:
		hud.nomes[q.lugar] = q.nome
	var perto := ""
	var quem := -1
	for p in jogadores:
		if not p.visible:
			continue
		var g := salao.portao_perto(p.global_position)
		if g != "":
			perto = g
			quem = p.lugar
			break
	if perto != _portao_perto:
		if _portao_perto != "":
			salao.abrir_portao(_portao_perto, false)
		if perto != "":
			salao.abrir_portao(perto, true)
			Som.tocar("portao", salao.centro_do_portao(perto), -8.0)
		_portao_perto = perto
	if perto == "":
		_perto_da_bigorna()
		return
	var dados: Dictionary = salao.portoes[perto].dados
	var cabeca := Vector3.ZERO
	for p in jogadores:
		if p.lugar == quem:
			cabeca = p.global_position + Vector3(0, 1.9, 0)
	hud.dica_presa = {"lugar": quem, "cabeca": cabeca, "fechado": not dados.aberta,
		"linhas": [["cruz", "Tocar a faixa" if dados.aberta else "Em breve"]]}
	if dados.aberta:
		for p in jogadores:
			if p.visible and Forja.apertou(p.lugar, Forja.CRUZ):
				_som_do_cruz(p.lugar, true)
				_entrar_na_sala(Catalogo.proximo(perto, Forja.semente, jogados_na_noite))
				return
	elif quem >= 0 and Forja.apertou(quem, Forja.CRUZ):
		_som_do_cruz(quem, false)


func _som_do_cruz(lugar: int, confirma: bool) -> void:
	if confirma:
		Som.tocar("ui_confirma", null, -12.0)
		Som.no_controle(lugar, "ui_confirma", 0.85)
	else:
		Som.tocar("ui_volta", null, -12.0)
		Som.no_controle(lugar, "ui_volta", 0.85)
	Forja.sentir(lugar, "toque")


func _perto_da_bigorna() -> void:
	var centro := salao.bigorna.global_position
	for p in jogadores:
		if not p.visible:
			continue
		if Vector2(p.global_position.x - centro.x, p.global_position.z - centro.z).length() > 3.1:
			continue
		hud.dica_presa = {"lugar": p.lugar, "cabeca": p.global_position + Vector3(0, 1.9, 0), "fechado": false,
			"linhas": [["cruz", "Tocar A Prova"], ["quadrado", "Partida"], ["triangulo", "Prova de Fogo"]]}
		for q in jogadores:
			if not q.visible:
				continue
			if Forja.apertou(q.lugar, Forja.CRUZ):
				_som_do_cruz(q.lugar, true)
				_entrar_na_sala("prova")
				return
			if Forja.apertou(q.lugar, Forja.QUADRADO):
				_som_do_cruz(q.lugar, true)
				_abrir_overlay("partida", q.lugar)
				return
			if Forja.apertou(q.lugar, Forja.TRIANGULO):
				_som_do_cruz(q.lugar, true)
				Som.tocar("martelo", centro + Vector3(0, 1, 0))
				_comecar_a_prova_de_fogo()
				return
		return
	hud.dica_presa = {}


func _quadro_sala() -> void:
	if sala is SalaJogo and (sala as SalaJogo).fase == "fim" and not resultado.visible and overlay == "" and _plano_do_fim() == "":
		var sj := sala as SalaJogo
		resultado.nomes = hud.nomes.duplicate()
		resultado.abrir(sj.colocacao, sj.pontos, sj.coop, sj.coop_venceu, sj.nome, sj.frase_do_resultado())
		resultado.sala_da_bancada = sj if Forja.bancada else null
	_atalhos_de_overlay()


func _atalhos_de_overlay() -> bool:
	var create_livre := Forja.bancada and not (sala is SalaJogo and ((sala as SalaJogo).botoes_pedidos >> Forja.CREATE) & 1)
	for l in 4:
		if not Forja.ocupado(l):
			continue
		if create_livre and Forja.apertou(l, Forja.CREATE):
			_abrir_overlay("diagnostico", l)
			return true
		if Forja.apertou(l, Forja.OPTIONS):
			_abrir_overlay("pausa", l)
			return true
	return false


func _abrir_overlay(qual: String, lugar: int) -> void:
	if qual in ["diagnostico", "livro"] and not Forja.bancada:
		return
	if qual == "diagnostico" and not _diagnostico_livre():
		hud.mostrar_aviso("Prova às cegas: o diagnóstico volta no fim da sala")
		return
	overlay = qual
	resultado.fechar()
	diagnostico.visible = qual == "diagnostico"
	livro.visible = qual == "livro"
	pausa.visible = qual == "pausa"
	escolha.visible = qual == "partida"
	placar.visible = qual == "placar"
	tela_opcoes.visible = qual == "opcoes"
	creditos.visible = qual == "creditos"
	if qual in ["opcoes", "creditos"]:
		titulo.visible = false
		lobby.visible = false
	for p in jogadores:
		p.controlavel = false
	hud.visible = false
	painel.escondido = true
	if sala is SalaJogo:
		(sala as SalaJogo).congelar(true)
	if qual == "livro":
		livro.abrir()
	if qual == "pausa":
		pausa.abrir(lugar, estado == "sala", _diagnostico_livre(), Forja.bancada,
			hud.etiqueta.get("tinta", Tema.GRAFITE) if estado == "sala" else Tema.GRAFITE)
		_parar_a_fita()
	if qual == "partida":
		escolha.abrir(lugar, Forja.semente + _partidas, ORDEM_DO_FOGO)
	if qual == "placar":
		placar.nomes = hud.nomes.duplicate()
		placar.abrir(partida, false)
	if qual == "opcoes":
		tela_opcoes.abrir(lugar)
	if qual == "creditos":
		creditos.abrir()
	get_tree().paused = false


func _diagnostico_livre() -> bool:
	return not (estado == "sala" and sala is SalaJogo and not (sala as SalaJogo).diagnostico_livre())


func _hud_visivel() -> bool:
	return estado in ["salao", "sala"] and overlay == "" and not (estado == "sala" and sala and not sala.com_hud)


func _fechar_overlay() -> void:
	var overlay_antes_de_fechar := overlay
	overlay = ""
	hud.visible = _hud_visivel()
	painel.escondido = false
	if sala is SalaJogo:
		(sala as SalaJogo).congelar.call_deferred(false)
	diagnostico.visible = false
	livro.visible = false
	pausa.visible = false
	escolha.visible = false
	placar.visible = false
	if overlay_antes_de_fechar == "pausa":
		PosFita.rasgo_curto()
	if _pausa_da_fita:
		_pausa_da_fita = false
		PosFita.soltar("desbota", 67)
		Musica.abafar(false)
		for l in 4:
			Forja.gatilhos_devolver(l)
	if overlay_antes_de_fechar == "opcoes":
		Opcoes.gravar(Forja.robo)
		Forja.registrar_opcoes()
	tela_opcoes.visible = false
	creditos.visible = false
	titulo.visible = estado == "titulo"
	lobby.visible = estado == "lobby"
	var pode := estado == "salao"
	for p in jogadores:
		p.controlavel = pode and p.visible


func _passo(l: int, vertical: bool, clique := true) -> int:
	var agora: Vector2 = Forja.mover(l)
	var antes: Vector2 = _stick_antes[l]
	var a := agora.y if vertical else agora.x
	var b := antes.y if vertical else antes.x
	var passo := 0
	if a > 0.6 and b <= 0.6:
		passo = 1
	elif a < -0.6 and b >= -0.6:
		passo = -1
	if passo != 0 and clique:
		Forja.som_falante(l, "clique", 0.5)
	return passo


func _quadro_overlay() -> void:
	match overlay:
		"diagnostico":
			for l in 4:
				if Forja.apertou(l, Forja.CIRCULO) or Forja.apertou(l, Forja.CREATE):
					_ui(l, "ui_volta")
					_fechar_overlay()
					return
		"livro":
			for l in 4:
				if Forja.apertou(l, Forja.CIRCULO):
					_ui(l, "ui_volta")
					_fechar_overlay()
					return
				var dy := _passo(l, true, false)
				var dx := _passo(l, false, false)
				if dx != 0 or dy != 0:
					livro.navegar(dx, dy)
					_ui(l, "ui_tique")
		"pausa":
			var q := pausa.quem
			var dy2 := _passo(q, true, false)
			if dy2 != 0:
				pausa.navegar(dy2)
				_ui(q, "ui_tique")
			if Forja.apertou(q, Forja.CRUZ):
				_ui(q, "ui_confirma")
				pausa.confirmar()
			elif Forja.apertou(q, Forja.CIRCULO) or Forja.apertou(q, Forja.OPTIONS):
				_ui(q, "ui_volta")
				_fechar_overlay()
		"partida":
			var qp := escolha.quem
			var dy3 := _passo(qp, true, false)
			if dy3 != 0:
				escolha.navegar(dy3)
				_ui(qp, "ui_tique")
			var dx3 := _passo(qp, false, false)
			if dx3 != 0:
				escolha.trocar(dx3)
				_ui(qp, "ui_tique")
			if Forja.apertou(qp, Forja.CRUZ):
				_ui(qp, "ui_confirma")
				escolha.confirmar()
			elif Forja.apertou(qp, Forja.CIRCULO):
				_ui(qp, "ui_volta")
				_fechar_overlay()
		"opcoes":
			var qo := tela_opcoes.quem
			var dyo := _passo(qo, true, false)
			if dyo != 0:
				tela_opcoes.navegar(dyo)
				_ui(qo, "ui_tique")
			var dxo := _passo(qo, false, false)
			if dxo != 0:
				var ja_sente := tela_opcoes.sente_ao_trocar()
				tela_opcoes.trocar(dxo)
				if ja_sente:
					Som.ui(qo, "ui_tique")
				else:
					_ui(qo, "ui_tique")
			if Forja.apertou(qo, Forja.CRUZ):
				_ui(qo, "ui_confirma")
				tela_opcoes.tocou()
			if Forja.apertou(qo, Forja.CIRCULO) or Forja.apertou(qo, Forja.OPTIONS):
				_ui(qo, "ui_volta")
				_fechar_overlay()
		"creditos":
			for p in Forja.pads():
				if Forja.pad_apertou(int(p.pad), Forja.CIRCULO) or Forja.pad_apertou(int(p.pad), Forja.CRUZ):
					if int(p.lugar) >= 0:
						_ui(int(p.lugar), "ui_volta")
					else:
						Som.tocar("ui_volta", null, -12.0)
					_fechar_overlay()
					return
		"placar":
			if _virar_espera > 0.0:
				_virar_espera -= get_process_delta_time()
				if _virar_espera <= 0.0:
					_virar_a_fita()
				return
			if not placar.pronto():
				for l in 4:
					if Forja.ocupado(l) and Forja.apertou(l, Forja.CRUZ):
						placar.pular()
				return
			if Forja.robo:
				_robo_do_placar()
			for l in 4:
				if Forja.ocupado(l) and Forja.apertou(l, Forja.CRUZ):
					_seguir_a_partida()
					return


func _na_pausa(acao: String) -> void:
	match acao:
		"continuar":
			_fechar_overlay()
		"diagnostico":
			_abrir_overlay("diagnostico", pausa.quem)
		"livro":
			_abrir_overlay("livro", pausa.quem)
		"opcoes":
			_abrir_overlay("opcoes", pausa.quem)
		"salao":
			_fechar_overlay()
			fogo = -1
			partida = null
			_ir_para_o_salao()
		"lobby":
			_fechar_overlay()
			fogo = -1
			partida = null
			_trocar(_ir_para_o_lobby)
		"sair":
			Forja.gravar_relatorio()
			get_tree().quit()


func _pose_da_camera() -> Array:
	match estado:
		"titulo":
			var b := salao.bigorna.global_position
			var olhar := b + Vector3(0, 1.0, 0)
			var k := 1.0 - (0.0 if Opcoes.reduzido() else 0.03 * TelaIntro.entra_sai(fmod(titulo.batidas, 32.0) / 32.0))
			return [olhar + Vector3(0, 0, 9.0) * k, olhar]
		"intro":
			return intro.pose_da_camera()
		"lobby", "intervalo":
			if estado == "lobby":
				return [Vector3(0, 2.0, 14.2), Vector3(0, 0.5, 4.4)]
			return [Vector3(0, 2.9, 14.2), Vector3(0, 0.55, 4.4)]
		"podio":
			var olhar_do_podio := Vector3(-2.9, 0.9, 4.4)
			var pos_do_podio := Vector3(-2.9, 3.5, 16.85)
			return [olhar_do_podio + (pos_do_podio - olhar_do_podio) * Lente.recuo(_lente()), olhar_do_podio]
		"sala":
			if sala is SalaJogo and _plano_do_fim() != "":
				return _pose_do_fim(sala as SalaJogo, _plano_do_fim())
			if sala:
				return _pose_da_sala()
	var soma := Vector3.ZERO
	var n := 0
	var mn := Vector3(INF, 0, INF)
	var mx := Vector3(-INF, 0, -INF)
	for p in jogadores:
		if p.visible:
			var q := p.global_position
			soma += q
			n += 1
			mn = Vector3(minf(mn.x, q.x), 0, minf(mn.z, q.z))
			mx = Vector3(maxf(mx.x, q.x), 0, maxf(mx.z, q.z))
	var c := soma / n if n > 0 else Vector3(0, 0, 2)
	var abertura := maxf(mx.x - mn.x, (mx.z - mn.z) * 1.6) if n > 1 else 0.0
	var dist := clampf(8.6 + abertura * 0.5, 8.6, 18.0)
	c.x = clampf(c.x, -6.0, 6.0)
	c.z = clampf(c.z, -4.0, 5.0)
	if not Opcoes.reduzido():
		c.x += dist * 0.02 * (_deriva_do_salao() - 0.5)
	return [c + Vector3(0, dist * 0.6, dist * 0.92), c + Vector3(0, 1.0, -4.2)]


func _deriva_do_salao() -> float:
	var bpm := Ritmo.bpm if Ritmo.bpm > 0.0 else 110.0
	var f := fmod(_t * bpm / 60.0 / 64.0, 2.0)
	var k := f if f < 1.0 else 2.0 - f
	return (1.0 - cos(PI * k)) * 0.5


func _lente() -> float:
	match estado:
		"titulo":
			return 85.0
		"intro":
			return intro.lente()
		"sala":
			return _lente_da_sala()
		"salao", "podio":
			return 35.0
	return Lente.PADRAO


func _tangentes() -> Vector2:
	_enquadrar()
	var tam := get_viewport().get_visible_rect().size
	var aspecto := tam.x / maxf(tam.y, 1.0)
	var t := tan(deg_to_rad(camera.fov) * 0.5)
	if camera.keep_aspect == Camera3D.KEEP_HEIGHT:
		return Vector2(t, t * aspecto)
	return Vector2(t / aspecto, t)


func _pose_da_sala(tangentes := Vector2.ZERO) -> Array:
	var olhar: Vector3 = sala.camera_olhar
	var dir: Vector3 = (sala.camera_pos - olhar).normalized()
	var recuo := Lente.recuo(sala.lente())
	var modo: String = sala.camera_modo
	if modo == "grupo" or modo == "corrida":
		var alvos: Array = sala.alvos_da_camera()
		if not alvos.is_empty():
			var tg := tangentes if tangentes != Vector2.ZERO else _tangentes()
			if modo == "grupo":
				return Enquadramento.grupo(alvos, dir, sala.camera_distancia, tg.x, tg.y)
			return Enquadramento.corrida(alvos, sala.camera_frente, dir, sala.camera_distancia, tg.x, tg.y)
		var parada: Vector3 = olhar + (sala.camera_pos - olhar) * recuo
		return [parada, olhar]
	var puxa := Vector3.ZERO
	if modo == "dupla" and sala.camera_foco != Vector3.ZERO:
		puxa = (sala.camera_foco - olhar) * 0.15
		puxa.y = 0.0
		puxa = puxa.limit_length(1.5)
	return [olhar + (sala.camera_pos - olhar) * recuo + puxa, olhar + puxa]


func _enquadrar() -> void:
	var tam := get_viewport().get_visible_rect().size
	if tam.y <= 0.0:
		return
	var fov_v := Lente.fov(_lente())
	if tam.x / tam.y < 16.0 / 9.0 - 0.01:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov_v) * 0.5) * 16.0 / 9.0))
	else:
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.fov = fov_v


func _mover_camera(dt: float) -> void:
	_enquadrar()
	var pose := _pose_da_camera()
	var k := minf(1.0, dt * (1.2 if estado in ["titulo", "intro"] else 4.0))
	if _cortou_o_fim(pose):
		k = 1.0
	_cam_pos = _cam_pos.lerp(pose[0], k)
	_cam_olhar = _cam_olhar.lerp(pose[1], k)
	camera.global_position = _cam_pos
	camera.look_at(_cam_olhar)
	if estado == "intro":
		camera.rotate_object_local(Vector3.BACK, deg_to_rad(intro.rolagem()))
	if estado == "sala" and sala and not Opcoes.reduzido():
		var a: float = maxf(sala.abalo, minf(0.08, 0.12 * sala.tremor))
		if a > 0.0:
			var b := camera.global_basis
			camera.global_position += (b.x * sin(_t * 71.0) + b.y * sin(_t * 53.0 + 1.3)) * a


var _pausa_da_fita := false


func _parar_a_fita() -> void:
	if _pausa_da_fita:
		return
	_pausa_da_fita = true
	Som.tocar("fx_stop", null, -6.0)
	for l in 4:
		Forja.gatilhos_pausar(l)
	PosFita.ajustar("desbota", 0.6, 67)
	Musica.abafar(true)


func _ui(l: int, id: String) -> void:
	Som.ui(l, id)
	Forja.sentir(l, "toque")


var _plano_antes := ""
const FOLGA_DO_GRUPO_NO_FIM := 1.3


func _plano_do_fim() -> String:
	if estado != "sala" or not sala is SalaJogo:
		return ""
	return (sala as SalaJogo).plano_do_fim()


func _lente_da_sala() -> float:
	match _plano_do_fim():
		"resultado":
			return 35.0 if sala is SalaJogo and (sala as SalaJogo).vencedor_do_fim() < 0 else 50.0
		"inserto":
			return 85.0
	return sala.lente() if sala else 35.0


func _pose_do_fim(sj: SalaJogo, plano: String) -> Array:
	if plano == "inserto":
		var u := sj.jogador(sj.ultimo_do_inserto())
		if u != null and is_instance_valid(u):
			var cabeca := u.global_position + Vector3(0, 1.3, 0)
			return [cabeca + _horizontal_para_a_camera(sj, cabeca) * 3.2, cabeca]
	var w := sj.vencedor_do_fim()
	var pw: ForjaPlayer = sj.jogador(w) if w >= 0 else null
	var alvo := Vector3.ZERO
	var d := 5.2
	if pw != null and is_instance_valid(pw):
		alvo = pw.global_position + Vector3(0, 1.1, 0)
	else:
		var juntos: Array = []
		for l in 4:
			var p := sj.jogador(l)
			if sj.jogando[l] and p != null and is_instance_valid(p):
				juntos.append(p.global_position)
		if juntos.is_empty():
			return _pose_da_sala()
		var centro := Vector3.ZERO
		for q in juntos:
			centro += q
		centro /= juntos.size()
		alvo = centro + Vector3(0, 1.1, 0)
		var k_grupo := 0.5
		if not Opcoes.reduzido():
			k_grupo = TelaIntro.entra_sai(clampf(sj.t_fase / (SalaJogo.BATIDAS_DO_RESULTADO * sj.batida_do_fim()), 0.0, 1.0))
		var da_sala: Vector3 = sj.camera_pos - sj.camera_olhar
		var dir_grupo := da_sala.normalized().rotated(Vector3.UP, deg_to_rad(lerpf(-5.0, 5.0, k_grupo)))
		var tg := _tangentes()
		return Enquadramento.grupo(juntos, dir_grupo, Vector2(5.2, da_sala.length() * FOLGA_DO_GRUPO_NO_FIM), tg.x, tg.y)
	var k := 0.5
	if not Opcoes.reduzido():
		k = TelaIntro.entra_sai(clampf(sj.t_fase / (SalaJogo.BATIDAS_DO_RESULTADO * sj.batida_do_fim()), 0.0, 1.0))
	var dir := _horizontal_para_a_camera(sj, alvo).rotated(Vector3.UP, deg_to_rad(lerpf(-7.5, 7.5, k)))
	var baixo := deg_to_rad(8.0)
	var pos := alvo + dir * d * cos(baixo) - Vector3(0, d * sin(baixo), 0)
	pos.y = maxf(pos.y, alvo.y - 0.75)
	return [pos, alvo]


func _horizontal_para_a_camera(sj: SalaJogo, alvo: Vector3) -> Vector3:
	var dir: Vector3 = sj.camera_pos - alvo
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.01 else Vector3.BACK


func _cortou_o_fim(pose: Array) -> bool:
	var plano := _plano_do_fim()
	if plano == _plano_antes:
		return false
	var antes := _plano_antes
	_plano_antes = plano
	if antes == "inserto":
		visor.vivos = visor.vivos.filter(func(c): return c.id != "car_emburrado")
	if sala is SalaJogo:
		var sj := sala as SalaJogo
		var quem := sj.vencedor_do_fim() if plano == "resultado" else (sj.ultimo_do_inserto() if plano == "inserto" else -1)
		var p: ForjaPlayer = sj.jogador(quem) if quem >= 0 else null
		if p != null and is_instance_valid(p):
			p.olhar_para(pose[0])
		elif plano == "resultado":
			for l in 4:
				var q := sj.jogador(l)
				if sj.jogando[l] and q != null and is_instance_valid(q):
					q.olhar_para(pose[0])
	return true


func _virou_no_placar(l: int, onde: Vector2) -> void:
	if visor.get_index() < placar.get_index():
		ui.move_child(visor, placar.get_index())
	if not placar.visibility_changed.is_connected(_visor_volta_ao_hud):
		placar.visibility_changed.connect(_visor_volta_ao_hud, CONNECT_ONE_SHOT)
	visor.bater(l, "car_virada", onde)


func _visor_volta_ao_hud() -> void:
	ui.move_child(visor, hud.get_index() + 1)
