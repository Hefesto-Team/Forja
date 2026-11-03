extends Node

var _passo := 0
var _t := 0.0


func _ready() -> void:
	if OS.get_environment("QUADRO_PARTIDA") == "":
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(dt: float) -> void:
	var m = get_tree().current_scene
	if m == null or not m.has_method("trecho"):
		return
	_t += dt
	match _passo:
		0:
			if m.estado == "titulo" and _t > 4.0:
				Forja.ctl.simulador_botao(0, Forja.CRUZ, true)
				_passo = 1
				_t = 0.0
		1:
			if _t > 0.1:
				Forja.ctl.simulador_botao(0, Forja.CRUZ, false)
				_passo = 2
		2:
			if m.estado == "salao" and not m._trocando:
				_passo = 3
				_t = 0.0
		3:
			if _t > 4.0:
				_passo = 4
				print("prova de quadro: a partida de %s começa no salão" % OS.get_environment("QUADRO_PARTIDA"))
				m._comecar_a_partida(int(OS.get_environment("QUADRO_PARTIDA")), true, true)
