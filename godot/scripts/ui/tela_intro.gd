class_name TelaIntro
extends Control

signal musica_do_titulo_volta

const BATIDA_S := 60.0 / 115.0
const COMPASSO_S := 4.0 * BATIDA_S
const ENROSCA := 8.0
const ESCURO := 16.0
const NOS_PEDESTAIS := 24.0
const VOLTA := 36.0
const FIM := 48.0
const DURACAO := FIM * BATIDA_S
const TOM_DO_LUGAR := [1.0, 1.1225, 1.3348, 1.4983]
const ACENDE := [NOS_PEDESTAIS * BATIDA_S, 27.0 * BATIDA_S, 30.0 * BATIDA_S, 33.0 * BATIDA_S]
const ACENDER_S := 4.0 / 60.0
const TOM_ENROSCADO := 0.94
const ROLAGEM := 6.0
const LENTE := 35.0
const LENTE_NO_AUGE := 24.0
const BRILHO_DO_ARO := 1.5
const ARO_NO_ACENDER := 3.0
const SOBE_O_VU := 4
const CONTA := NOS_PEDESTAIS
const RECUA := 34.0
const FICA_NA_LUZ := 1.0
const ANDA := 1.0

var t := 0.0
var acabou := false
var salao: Salao = null
var jogadores: Array = []
var _estatica := 0.0
var _acendeu := [false, false, false, false]
var _vento := [false, false]
var _calou := false
var _voltou := false
var _rasgou := false
var _quadros_do_rasgo := 0
var tocador: AudioStreamPlayer = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func comecar(sala: Salao, bonecos: Array) -> void:
	salao = sala
	jogadores = bonecos
	t = 0.0
	acabou = false
	_estatica = 0.0
	_acendeu = [false, false, false, false]
	_vento = [false, false]
	_calou = false
	_voltou = false
	_rasgou = false
	_quadros_do_rasgo = 0
	_tom(1.0)
	for l in 4:
		var p: ForjaPlayer = jogadores[l]
		p.visible = true
		p.controlavel = false
		p.preso = true
		p.global_position = salao.pedestais[l]
		p.rotation.y = 0.0
		p.animar("static")
		p.cabeca(false)
		p.acender(0.0)
		_aro(l, 0.0, BRILHO_DO_ARO)
		salao.luz_da_armadura(l, 0.0)
	_texto_do_mundo(false)
	queue_redraw()


func terminar() -> void:
	_tom(1.0)
	if salao:
		salao.pulso = -1.0
		salao.apagado = 0.0
	for p in jogadores:
		p.preso = false
		p.cabeca(true)
		p.acender(1.0)
		p.animar("idle")
	for l in 4:
		_aro(l, 1.0, BRILHO_DO_ARO)
		if salao:
			salao.luz_da_armadura(l, 0.0)
	_texto_do_mundo(true)
	_estatica = 0.0
	queue_redraw()


static func entra_sai(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5


func batidas() -> float:
	return t / BATIDA_S


func _tom(k: float) -> void:
	if tocador and is_instance_valid(tocador):
		tocador.pitch_scale = k


func rolagem() -> float:
	if Opcoes.reduzido():
		return 0.0
	var b := batidas()
	if b < ENROSCA or b >= ENROSCA + 3.0:
		return 0.0
	if b < ENROSCA + 2.0:
		return ROLAGEM * entra_sai((b - ENROSCA) / 2.0)
	return ROLAGEM * (1.0 - entra_sai(b - ENROSCA - 2.0))


func lente() -> float:
	if Opcoes.reduzido():
		return LENTE
	var b := batidas() - ENROSCA - 1.0
	if b < 0.0 or b >= 2.0:
		return LENTE
	return lerpf(LENTE, LENTE_NO_AUGE, entra_sai(b if b < 1.0 else 2.0 - b))


static func tom_da_fita(b: float) -> float:
	if b < ENROSCA - 1.0 or b >= ENROSCA + 2.0:
		return 1.0
	if b < ENROSCA:
		return lerpf(1.0, TOM_ENROSCADO, b - (ENROSCA - 1.0))
	return lerpf(TOM_ENROSCADO, 1.0, (b - ENROSCA) / 2.0)


func _rasgar() -> void:
	if not Opcoes.flashes or Opcoes.reduzido():
		return
	var subida := int(BATIDA_S * 1000.0)
	var descida := int(2.0 * BATIDA_S * 1000.0)
	PosFita.ajustar("semente", randf() * 100.0)
	PosFita.ajustar("rasgo", 0.6, subida)
	PosFita.ajustar("aberracao", 8.0, subida)
	get_tree().create_timer(BATIDA_S).timeout.connect(func() -> void:
		PosFita.ajustar("rasgo", 0.0, descida)
		PosFita.ajustar("aberracao", 0.0, descida))


func quadro(dt: float) -> void:
	if salao == null:
		return
	t += dt
	var b := batidas()
	if b < VOLTA:
		salao.apagado = entra_sai((b - ENROSCA) / (ESCURO - ENROSCA))
	else:
		salao.apagado = 1.0 - entra_sai((b - VOLTA) / 4.0)
	if b < ENROSCA:
		_estatica = 0.0
	elif b < ESCURO:
		_estatica = entra_sai((b - ENROSCA) / (ESCURO - ENROSCA))
	elif b < ESCURO + 6.0:
		_estatica = lerpf(1.0, 0.35, entra_sai((b - ESCURO) / 6.0))
	elif b < VOLTA:
		_estatica = 0.35
	else:
		_estatica = lerpf(0.35, 0.0, clampf((b - VOLTA) / 4.0, 0.0, 1.0))
	if b < ENROSCA + 3.0:
		_tom(tom_da_fita(b))
	if b >= ENROSCA and not _calou:
		_calou = true
		Som.tocar("vento")
		Musica.calar()
	if b >= ENROSCA and not _rasgou:
		_rasgou = true
		_rasgar()
	if _rasgou and b < ENROSCA + 3.0 and Opcoes.flashes and not Opcoes.reduzido():
		_quadros_do_rasgo += 1
		if _quadros_do_rasgo % 2 == 0:
			PosFita.ajustar("semente", randf() * 100.0)
	if b >= ENROSCA + 4.0 and not _vento[1]:
		_vento[1] = true
		Som.tocar("vento")
	for l in 4:
		if t >= ACENDE[l] and not _acendeu[l]:
			_acendeu[l] = true
			_acender_a_armadura(l)
		var p: ForjaPlayer = jogadores[l]
		if t >= ACENDE[l]:
			var k := clampf((t - ACENDE[l]) / ACENDER_S, 0.0, 1.0)
			p.acender(k)
			salao.luz_da_armadura(l, k)
		_aro(l, vu_do_aro(l, t), brilho_do_aro(l, t))
	if b >= VOLTA and not _voltou:
		_voltou = true
		musica_do_titulo_volta.emit()
	if t >= DURACAO:
		acabou = true
	queue_redraw()


static func vu_do_aro(l: int, agora: float) -> float:
	var desde: float = (agora - ACENDE[l]) / BATIDA_S + 1.0
	if desde < 0.0:
		return 0.0
	return minf(1.0, floorf(desde * SOBE_O_VU + 1.0) / SOBE_O_VU)


static func brilho_do_aro(l: int, agora: float) -> float:
	if agora < ACENDE[l]:
		return BRILHO_DO_ARO
	var k := clampf((agora - ACENDE[l]) / BATIDA_S, 0.0, 1.0)
	return lerpf(ARO_NO_ACENDER, BRILHO_DO_ARO, 1.0 - pow(1.0 - k, 3.0))


func aro(l: int) -> ShaderMaterial:
	if salao == null or salao.pedestais_no == null:
		return null
	var no := salao.pedestais_no.get_node_or_null("Aro%d" % l)
	return no.material as ShaderMaterial if no is CSGShape3D else null


func _aro(l: int, parte: float, energia: float) -> void:
	var m := aro(l)
	if m:
		m.set_shader_parameter("parte", parte)
		m.set_shader_parameter("energia", energia)


func _acender_a_armadura(l: int) -> void:
	Som.tocar("bigorna", null, 0.0, TOM_DO_LUGAR[l])
	if Forja.ocupado(l):
		Forja.sentir(l, "acerto")
	var p: ForjaPlayer = jogadores[l]
	var pouco := Opcoes.reduzido()
	Efeitos.faiscas(salao, p.global_position + Vector3(0, 1.6, 0), Tema.JOGADOR[l], 8 if pouco else 24, 0.8)


func _texto_do_mundo(visivel: bool) -> void:
	if salao:
		for id in salao.portoes:
			var placa = salao.portoes[id].get("placa")
			if placa is Node3D:
				placa.visible = visivel
	for p in jogadores:
		if p.etiqueta:
			p.etiqueta.visible = visivel


func pose_da_camera() -> Array:
	var b := Vector3(0, 0, -1.0)
	if salao and salao.bigorna:
		b = salao.bigorna.global_position
	var bigorna := [b + Vector3(3.2, 2.2, 4.2), b + Vector3(0, 1.2, 0)]
	var pedestais := [Vector3(0, 2.9, 14.2), Vector3(0, 0.55, 4.4)]
	var bt := batidas()
	if bt < ESCURO:
		return bigorna
	if bt >= VOLTA:
		return pedestais
	var lugar := _lugar_da_camera(0)
	if bt < NOS_PEDESTAIS:
		var k := entra_sai((bt - ESCURO) / (NOS_PEDESTAIS - 2.0 - ESCURO))
		return [bigorna[0].lerp(lugar[0], k), bigorna[1].lerp(lugar[1], k)]
	if bt >= RECUA:
		var quarto := _lugar_da_camera(3)
		var k := entra_sai((bt - RECUA) / (VOLTA - RECUA))
		return [quarto[0].lerp(pedestais[0], k), quarto[1].lerp(pedestais[1], k)]
	var de := clampi(int((bt - NOS_PEDESTAIS) / 3.0), 0, 3)
	var ate := mini(de + 1, 3)
	var k := entra_sai((bt - NOS_PEDESTAIS - de * 3.0 - FICA_NA_LUZ) / ANDA)
	var a := _lugar_da_camera(de)
	var b2 := _lugar_da_camera(ate)
	return [a[0].lerp(b2[0], k), a[1].lerp(b2[1], k)]


func _lugar_da_camera(l: int) -> Array:
	var p := Vector3(-4.2 + l * 2.8, 0.0, 4.4)
	if salao and l < salao.pedestais.size():
		p = salao.pedestais[l] - Vector3(0, 0.32, 0)
	return [p + Vector3(2.2, 1.4, 1.6), p + Vector3(-0.2, 0.55, 0)]


func firmeza() -> float:
	var bt := batidas()
	return 6.0 if bt >= CONTA and bt < VOLTA else 1.2


func _draw() -> void:
	if _estatica <= 0.0:
		return
	var densidade := _estatica
	if Opcoes.reduzido():
		densidade = 0.0
	elif not Opcoes.flashes:
		densidade *= 0.4
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t * 24.0)
	for i in int(60 * densidade):
		var y := rng.randf() * size.y
		var h := rng.randf_range(2.0, 10.0)
		var cor: Color = Tema.GRAFITE if rng.randf() < 0.5 else Tema.ETIQUETA
		cor.a = rng.randf_range(0.05, 0.25) * densidade
		draw_rect(Rect2(0, y, size.x, h), cor)
	var escuro := salao.apagado if salao else 0.0
	draw_rect(Rect2(Vector2.ZERO, size), Color(Tema.FITA, 0.35 * escuro))
