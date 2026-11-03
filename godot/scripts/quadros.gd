class_name Quadros
extends Node

const TETO_JOGO_MS := 25.0
const TETO_MS := 50.0
const FAIXAS_MS := [25.0, 50.0, 100.0]

var fonte: Callable
var trecho := {}
var _antes_us := 0
var _inicio_us := 0
var _dts := PackedFloat32Array()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000


func _process(_dt: float) -> void:
	var agora := Time.get_ticks_usec()
	if _antes_us > 0:
		_dts.append((agora - _antes_us) / 1000.0)
	_antes_us = agora
	var novo: Dictionary = fonte.call() if fonte.is_valid() else {}
	if novo != trecho:
		_fechar(agora, novo)
		trecho = novo
		_inicio_us = agora


func _exit_tree() -> void:
	_fechar(Time.get_ticks_usec(), {})
	trecho = {}


func _fechar(agora: int, para: Dictionary) -> void:
	if not trecho.is_empty() and not _dts.is_empty():
		var e := trecho.duplicate()
		e.merge(resumo(_dts))
		e["s"] = snappedf((agora - _inicio_us) / 1000000.0, 0.01)
		e["teto_ms"] = teto(trecho)
		e["para"] = rotulo(para)
		Forja.evento("desempenho", 0, e)
	_dts = PackedFloat32Array()


static func teto(t: Dictionary) -> float:
	return TETO_JOGO_MS if str(t.get("fase", "")) == "jogo" else TETO_MS


static func rotulo(t: Dictionary) -> String:
	if t.is_empty():
		return "fim"
	var partes := [str(t.get("trecho", "?"))]
	for k in ["slot", "fase", "overlay"]:
		if t.has(k):
			partes.append(str(t[k]))
	return " ".join(partes)


static func resumo(dts: PackedFloat32Array) -> Dictionary:
	var ordem := dts.duplicate()
	ordem.sort()
	var n := ordem.size()
	var r := {"quadros": n, "pior_ms": 0.0, "p99_ms": 0.0}
	for f in FAIXAS_MS:
		r["acima_%d" % int(f)] = 0
	if n == 0:
		return r
	r["pior_ms"] = snappedf(ordem[n - 1], 0.1)
	r["p99_ms"] = snappedf(ordem[clampi(ceili(n * 0.99) - 1, 0, n - 1)], 0.1)
	for dt in ordem:
		for f in FAIXAS_MS:
			if dt > f:
				r["acima_%d" % int(f)] += 1
	return r
