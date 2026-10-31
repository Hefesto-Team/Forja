extends Node

const AMOSTRA_S := 2.0
const LIMITE_S := 400.0

var jogo: Node
var t := 0.0
var quadros: Array = []
var qual := ""
var saida := ""


func _arg(nome: String, padrao: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + nome:
			return "1"
		if a.begins_with("--" + nome + "="):
			return a.substr(nome.length() + 3)
	return padrao


func _ready() -> void:
	qual = _arg("qual", "centelha")
	saida = _arg("saida", OS.get_user_data_dir())
	DirAccess.make_dir_recursive_absolute(saida)
	if _arg("movimento", "") == "reduzido":
		Opcoes.movimento = 1
	jogo = load("res://scenes/main.tscn").instantiate()
	add_child(jogo)
	var ok := await _roteiro()
	_fechar(ok)


func _quadro() -> void:
	await get_tree().process_frame
	t += get_process_delta_time()


func _roteiro() -> bool:
	for i in 90:
		await _quadro()
	for pad in Forja.pads():
		if int(pad.lugar) < 0:
			var lugar := Forja.entrar(int(pad.pad))
			if lugar >= 0:
				jogo.lobby.entrou(lugar)
	jogo._sincronizar_jogadores()
	for i in 30:
		await _quadro()
	jogo._entrar_na_sala(qual, false)
	for i in 10:
		await _quadro()
	var inicio := t
	var parede := Time.get_ticks_msec()
	var proximo := 1.0
	var fotos := 0
	while t - inicio < LIMITE_S:
		await _quadro()
		var sala = jogo.sala
		if not sala is SalaJogo:
			return false
		if sala.fase == "fim" and sala.t_fase > 1.0:
			return true
		var agora := float(Time.get_ticks_msec() - parede) / 1000.0
		if agora >= proximo:
			proximo += AMOSTRA_S
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var estado := "%s/%s" % [sala.fase, str(sala.get("estado")) if sala.get("estado") != null else str(sala.get("etapa"))]
			quadros.append({"t": agora, "estado": estado, "sala": qual, "pausa": sala.fase != "jogo" or _fase_curta(sala), "trocando": false,
				"pq": ChecagensVisuais.pequeno(img)})
			if fotos % 15 == 0:
				img.save_png(saida.path_join("%s-%03d.png" % [qual, fotos]))
			fotos += 1
	return false


func _fase_curta(sala: Node) -> bool:
	return sala is SalaProva and int(sala.etapa) in [SalaProva.CONTAGEM, SalaProva.PLACAR, SalaProva.ACABOU]


func _fechar(ok: bool) -> void:
	var linhas: Array = []
	for i in range(1, quadros.size()):
		linhas.append("%s %s %.4f" % [ChecagensVisuais.hora(float(quadros[i].t)), quadros[i].estado,
			ChecagensVisuais.diferenca(quadros[i - 1].pq, quadros[i].pq)])
	var paradas := ChecagensVisuais.tela_parada(quadros)
	var f := FileAccess.open(saida.path_join("%s-diferencas.txt" % qual), FileAccess.WRITE)
	f.store_string("\n".join(linhas) + "\n")
	f.close()
	print("espera viva: %s, %d quadros, a sala %s" % [qual, quadros.size(), "acabou" if ok else "NÃO acabou no limite"])
	for p in paradas:
		print("REPROVADA: ", p)
	if paradas.is_empty():
		print("espera viva: %s sem tela parada" % qual)
	Forja.gravar_relatorio()
	get_tree().quit(0 if paradas.is_empty() and ok else 1)
