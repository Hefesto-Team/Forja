extends SceneTree

const KENNEY := "res://assets/kenney/mini-characters/character-male-a.glb"
const ORIGEM := "res://assets/willow/personagens/WBA_%s_Unrigged_TPose.fbx"
const ATLAS := "res://assets/willow/Textures/WBA_GradientAtlas_Halloween_v1.png"
const SAIDA := "res://assets/willow/pecas/"
const QUADRIL := 0.17625
const PESCOCO := 0.343
const OMBRO := Vector3(0.099897, 0.28775, -0.01725)
const MAIORIA := 0.7
const ELENCO := {
	"willow-bruxa": {"fbx": "Witch", "quadril": 0.36, "pescoco": 0.74, "braco_x": 0.30, "braco_y": 0.68, "cabeca": 1.0},
	"willow-mumia": {"fbx": "Mummy", "quadril": 0.33, "pescoco": 0.74, "braco_x": 0.19, "braco_y": 0.62, "cabeca": 1.15},
	"willow-esqueleto": {"fbx": "Skeleton", "quadril": 0.43, "pescoco": 0.83, "braco_x": 0.11, "braco_y": 0.74, "cabeca": 1.25},
	"willow-zumbi": {"fbx": "Zombie", "quadril": 0.36, "pescoco": 0.80, "braco_x": 0.25, "braco_y": 0.66, "cabeca": 1.3},
}
const RAIZ := 0
const PERNA_E := 1
const PERNA_D := 2
const TORSO := 3
const BRACO_E := 4
const BRACO_D := 5
const CABECA := 6
const PARTE_DO_OSSO := {PERNA_E: "inferior", PERNA_D: "inferior", TORSO: "superior", BRACO_E: "superior",
	BRACO_D: "superior", CABECA: "cabeca"}


static func _transformacao(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c := n
	while c is Node3D:
		t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


static func _osso_do_ponto(p: Vector3, m: Dictionary) -> int:
	if p.y >= float(m.pescoco):
		return CABECA
	if p.y >= float(m.quadril) and absf(p.x) >= float(m.braco_x):
		return BRACO_E if p.x > 0.0 else BRACO_D
	if p.y < float(m.quadril):
		return PERNA_E if p.x >= 0.0 else PERNA_D
	return TORSO


static func _achar(pai: PackedInt32Array, i: int) -> int:
	while pai[i] != i:
		pai[i] = pai[pai[i]]
		i = pai[i]
	return i


static func _ilhas(vs: PackedVector3Array, idx: PackedInt32Array) -> PackedInt32Array:
	var pai := PackedInt32Array()
	pai.resize(vs.size())
	for i in vs.size():
		pai[i] = i
	var chave := {}
	for i in vs.size():
		var k := vs[i].snapped(Vector3.ONE * 0.0001)
		if chave.has(k):
			pai[_achar(pai, i)] = _achar(pai, chave[k])
		else:
			chave[k] = i
	for t in idx.size() / 3:
		for j in [1, 2]:
			var a := _achar(pai, idx[t * 3])
			var b := _achar(pai, idx[t * 3 + j])
			if a != b:
				pai[a] = b
	var ilha := PackedInt32Array()
	ilha.resize(idx.size() / 3)
	for t in idx.size() / 3:
		ilha[t] = _achar(pai, idx[t * 3])
	return ilha


static func _encaixe(osso: int, m: Dictionary) -> Transform3D:
	var quadril := float(m.quadril)
	var pescoco := float(m.pescoco)
	var s_sup := (PESCOCO - QUADRIL) / (pescoco - quadril)
	match osso:
		PERNA_E, PERNA_D:
			return Transform3D(Basis.from_scale(Vector3.ONE * QUADRIL / quadril), Vector3.ZERO)
		CABECA:
			var s := s_sup * float(m.cabeca)
			return Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(0, PESCOCO - pescoco * s, 0))
		BRACO_E, BRACO_D:
			var lado := 1.0 if osso == BRACO_E else -1.0
			var dentro := Vector3(lado * float(m.braco_x), float(m.braco_y), 0.0)
			var alvo := Vector3(lado * OMBRO.x, OMBRO.y, 0.0)
			return Transform3D(Basis.from_scale(Vector3.ONE * s_sup), alvo - dentro * s_sup)
	return Transform3D(Basis.from_scale(Vector3.ONE * s_sup), Vector3(0, QUADRIL - quadril * s_sup, 0))


static func partes(id: String) -> Dictionary:
	var m: Dictionary = ELENCO[id]
	var cena: Node3D = (load(ORIGEM % m.fbx) as PackedScene).instantiate()
	var mi: MeshInstance3D = cena.find_children("*", "MeshInstance3D", true, false)[0]
	var xf := _transformacao(mi)
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	for v in arr[Mesh.ARRAY_VERTEX]:
		vs.append(xf * v)
	for n in arr[Mesh.ARRAY_NORMAL]:
		ns.append((xf.basis * n).normalized())
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	cena.free()
	var ilha := _ilhas(vs, idx)
	var osso_do_tri := PackedInt32Array()
	osso_do_tri.resize(idx.size() / 3)
	var votos := {}
	for t in idx.size() / 3:
		var c := (vs[idx[t * 3]] + vs[idx[t * 3 + 1]] + vs[idx[t * 3 + 2]]) / 3.0
		osso_do_tri[t] = _osso_do_ponto(c, m)
		var v: Dictionary = votos.get(ilha[t], {})
		v[osso_do_tri[t]] = int(v.get(osso_do_tri[t], 0)) + 1
		votos[ilha[t]] = v
	var dono := {}
	for il in votos:
		var total := 0
		var melhor := -1
		for o in votos[il]:
			total += int(votos[il][o])
			if melhor < 0 or int(votos[il][o]) > int(votos[il][melhor]):
				melhor = o
		if float(votos[il][melhor]) / total >= MAIORIA:
			dono[il] = melhor
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(ATLAS)
	mat.roughness = 0.85
	var out := {"tri": {}}
	for parte in ["cabeca", "superior", "inferior"]:
		var nv := PackedVector3Array()
		var nn := PackedVector3Array()
		var nuv := PackedVector2Array()
		var nossos := PackedInt32Array()
		var npesos := PackedFloat32Array()
		var nidx := PackedInt32Array()
		var mapa := {}
		for t in idx.size() / 3:
			var o: int = dono.get(ilha[t], osso_do_tri[t])
			if PARTE_DO_OSSO[o] != parte:
				continue
			var enc := _encaixe(o, m)
			for j in 3:
				var i := idx[t * 3 + j]
				var k := i * 8 + o
				if not mapa.has(k):
					mapa[k] = nv.size()
					nv.append(enc * vs[i])
					nn.append(ns[i])
					nuv.append(uvs[i])
					nossos.append_array([o, 0, 0, 0])
					npesos.append_array([1.0, 0.0, 0.0, 0.0])
				nidx.append(mapa[k])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = nv
		a[Mesh.ARRAY_NORMAL] = nn
		a[Mesh.ARRAY_TEX_UV] = nuv
		a[Mesh.ARRAY_BONES] = nossos
		a[Mesh.ARRAY_WEIGHTS] = npesos
		a[Mesh.ARRAY_INDEX] = nidx
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		malha.surface_set_material(0, mat)
		out[parte] = malha
		out.tri[parte] = nidx.size() / 3
	return out


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(SAIDA)
	var kenney: Node = (load(KENNEY) as PackedScene).instantiate()
	var pele: Skin = (kenney.find_child("body-mesh", true, false) as MeshInstance3D).skin.duplicate(true)
	kenney.free()
	var falhou := false
	print("personagem         cabeça  superior  inferior")
	for id in ELENCO:
		var d := partes(id)
		print("%-17s  %6d  %8d  %8d" % [id, d.tri.cabeca, d.tri.superior, d.tri.inferior])
		for parte in ["cabeca", "superior", "inferior"]:
			if int(d.tri[parte]) == 0:
				printerr("FAIL %s: a parte %s saiu vazia" % [id, parte])
				falhou = true
		var gravar := {"cabeca": d.cabeca, "superior": d.superior, "inferior": d.inferior, "pele": pele,
			"pele-cabeca": pele}
		for nome in gravar:
			var erro := ResourceSaver.save(gravar[nome], SAIDA + "%s-%s.res" % [id, nome])
			if erro != OK:
				printerr("FAIL %s-%s.res: não gravou (%d)" % [id, nome, erro])
				falhou = true
	quit(1 if falhou else 0)
