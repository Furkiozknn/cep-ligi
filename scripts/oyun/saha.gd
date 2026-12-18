extends Node3D
## Sahayı, kafes duvarları, kaleleri, tribünleri ve ışıkları kodla kurar.

const Mac = preload("res://scripts/sim/mac.gd")
const TOON = preload("res://shaders/toon.gdshader")
const SAHA = preload("res://shaders/saha.gdshader")
const AG = preload("res://shaders/ag.gdshader")
const SEYIRCI = preload("res://shaders/seyirci.gdshader")
const KONTUR = preload("res://shaders/kontur.gdshader")
const P = preload("res://scripts/oyun/palet.gd")
static var _kontur_mat: ShaderMaterial

var gunes: DirectionalLight3D
var cevre: WorldEnvironment
var seyirci_mat: ShaderMaterial
var saha_mat: ShaderMaterial
var aglar := []              # [ShaderMaterial] her kale için (0: -x kalesi, 1: +x kalesi)
var lambalar := []           # projektör lamba malzemeleri
var _zaman := 0.0
var coskun := 0.0
var gece := false

static func toon(renk: Color, kenar: float = 0.35, kontur: bool = false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("renk", renk)
	m.set_shader_parameter("kenar", kenar)
	m.set_shader_parameter("golge_renk", P.TOON_GOLGE)
	if kontur:
		m.next_pass = kontur_mat()
	return m

## Oyuncu ve topun ortak kontur geçişi (lacivert ters kabuk).
static func kontur_mat() -> ShaderMaterial:
	if _kontur_mat == null:
		_kontur_mat = ShaderMaterial.new()
		_kontur_mat.shader = KONTUR
		_kontur_mat.set_shader_parameter("renk", P.LACIVERT)
		_kontur_mat.set_shader_parameter("kalinlik", 0.022)
	return _kontur_mat

func _kutu(boy: Vector3, konum: Vector3, mat: Material, ebeveyn: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = boy
	mi.mesh = b
	mi.material_override = mat
	mi.position = konum
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ebeveyn.add_child(mi)
	return mi

func _silindir(r: float, h: float, konum: Vector3, mat: Material, eksen: String = "y") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	mi.position = konum
	if eksen == "z":
		mi.rotation.x = PI / 2.0
	elif eksen == "x":
		mi.rotation.z = PI / 2.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func kur() -> void:
	var X := Mac.SAHA_X
	var Z := Mac.SAHA_Z
	# zemin (saha + kenar çimi)
	var zemin := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(X * 2.0 + 8.0, Z * 2.0 + 6.0)
	zemin.mesh = pm
	saha_mat = ShaderMaterial.new()
	saha_mat.shader = SAHA
	saha_mat.set_shader_parameter("yari", Vector2(X + 0.3, Z + 0.3))
	saha_mat.set_shader_parameter("kale_z", Mac.KALE_Z)
	zemin.material_override = saha_mat
	add_child(zemin)
	# reklam panoları (yazısız, renkli şeritler) — kafes duvarı
	var pano_renk := [P.DENIZ, P.LACIVERT_ACIK, P.DENIZ, P.MERCAN]
	var h := 0.8
	var parca := 8.0
	var i := 0
	for sz in [-1.0, 1.0]:
		var x := -X
		while x < X - 0.01:
			_kutu(Vector3(parca - 0.06, h, 0.18), Vector3(x + parca * 0.5, h * 0.5, sz * (Z + 0.09)), toon(pano_renk[i % pano_renk.size()], 0.2))
			x += parca
			i += 1
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var uz := Z - Mac.KALE_Z
			_kutu(Vector3(0.18, h, uz), Vector3(sx * (X + 0.09), h * 0.5, sz * (Mac.KALE_Z + uz * 0.5)), toon(pano_renk[(i + int(sz + 1)) % pano_renk.size()], 0.2))
	# cam (kafesin üst kısmı) — saydam
	var cam := StandardMaterial3D.new()
	cam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cam.albedo_color = Color(0.75, 0.88, 1.0, 0.07)
	cam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cam.cull_mode = BaseMaterial3D.CULL_DISABLED
	_kutu(Vector3(X * 2.0, 2.2, 0.02), Vector3(0, h + 1.1, -(Z + 0.1)), cam)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var uz := Z - Mac.KALE_Z
			_kutu(Vector3(0.02, 2.2, uz), Vector3(sx * (X + 0.1), h + 1.1, sz * (Mac.KALE_Z + uz * 0.5)), cam)
	# cam çerçeve dikmeleri
	var dikme := toon(P.KREM, 0.2)
	var x2 := -X
	while x2 <= X + 0.01:
		_silindir(0.04, 3.0, Vector3(x2, 1.5, -(Z + 0.12)), dikme)
		x2 += 4.0
	# kaleler
	for sx in [-1.0, 1.0]:
		_kale(sx)
	# tribünler
	seyirci_mat = ShaderMaterial.new()
	seyirci_mat.shader = SEYIRCI
	seyirci_mat.set_shader_parameter("taban", P.KUM_KOYU)
	for si in 6:
		seyirci_mat.set_shader_parameter("p%d" % si, P.SEYIRCI[si])
	var beton := toon(P.KUM, 0.1)
	for kat in 5:
		var y := 0.6 + kat * 0.75
		var geri := Z + 1.6 + kat * 1.2
		_kutu(Vector3(X * 2.0 + 10.0, 0.75, 1.2), Vector3(0, y, -geri), seyirci_mat)
		for sx in [-1.0, 1.0]:
			_kutu(Vector3(1.2, 0.75, Z * 2.0 + 4.0), Vector3(sx * (X + 3.4 + kat * 1.2), y, -0.5), seyirci_mat)
	_kutu(Vector3(X * 2.0 + 14.0, 1.2, 1.0), Vector3(0, 4.6, -(Z + 7.8)), beton)
	# çatı
	_kutu(Vector3(X * 2.0 + 12.0, 0.25, 7.5), Vector3(0, 6.4, -(Z + 4.4)), toon(P.DENIZ, 0.1))
	# projektör kuleleri
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := Vector3(sx * (X + 6.0), 0, sz * (Z + 5.0))
			_silindir(0.18, 11.0, p + Vector3(0, 5.5, 0), toon(P.LACIVERT_ACIK, 0.1))
			var lamba := StandardMaterial3D.new()
			lamba.albedo_color = Color(0.9, 0.9, 0.85)
			lamba.emission_enabled = true
			lamba.emission = Color(1.0, 0.97, 0.85)
			lamba.emission_energy_multiplier = 0.0
			var kafa := _kutu(Vector3(1.6, 1.0, 0.3), p + Vector3(0, 11.2, 0), lamba)
			kafa.look_at_from_position(kafa.position, Vector3(0, 0, 0))
			lambalar.append(lamba)
	# ışık ve ortam
	gunes = DirectionalLight3D.new()
	gunes.rotation_degrees = Vector3(-52, -28, 0)
	gunes.light_energy = 1.15
	gunes.shadow_enabled = false
	add_child(gunes)
	cevre = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var gok := Sky.new()
	var gm := ProceduralSkyMaterial.new()
	gok.sky_material = gm
	env.sky = gok
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	cevre.environment = env
	add_child(cevre)
	gece_ayarla(false)

func _kale(sx: float) -> void:
	var X := Mac.SAHA_X
	var beyaz := toon(P.KREM.lightened(0.3), 0.5, true)
	var r := Mac.DIREK_R
	for sz in [-1.0, 1.0]:
		_silindir(r, Mac.KALE_Y, Vector3(sx * X, Mac.KALE_Y * 0.5, sz * Mac.KALE_Z), beyaz)
		_silindir(r * 0.6, Mac.KALE_Y, Vector3(sx * (X + Mac.KALE_DERIN), Mac.KALE_Y * 0.5, sz * Mac.KALE_Z), beyaz)
		_silindir(r * 0.6, Mac.KALE_DERIN, Vector3(sx * (X + Mac.KALE_DERIN * 0.5), Mac.KALE_Y, sz * Mac.KALE_Z), beyaz, "x")
	_silindir(r, Mac.KALE_Z * 2.0, Vector3(sx * X, Mac.KALE_Y, 0), beyaz, "z")
	_silindir(r * 0.6, Mac.KALE_Z * 2.0, Vector3(sx * (X + Mac.KALE_DERIN), Mac.KALE_Y, 0), beyaz, "z")
	var mat := ShaderMaterial.new()
	mat.shader = AG
	mat.set_shader_parameter("merkez", Vector3(sx * (X + Mac.KALE_DERIN), 1.0, 0))
	aglar.append(mat)
	var d := Mac.KALE_DERIN
	# arka ağ
	_ag(Vector2(Mac.KALE_Z * 2.0, Mac.KALE_Y), Vector3(sx * (X + d), Mac.KALE_Y * 0.5, 0), Vector3(0, PI / 2.0, 0), mat)
	# yan ağlar
	for sz in [-1.0, 1.0]:
		_ag(Vector2(d, Mac.KALE_Y), Vector3(sx * (X + d * 0.5), Mac.KALE_Y * 0.5, sz * Mac.KALE_Z), Vector3.ZERO, mat)
	# üst ağ
	_ag(Vector2(d, Mac.KALE_Z * 2.0), Vector3(sx * (X + d * 0.5), Mac.KALE_Y, 0), Vector3(PI / 2.0, 0, 0), mat)

func _ag(boy: Vector2, konum: Vector3, don: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = boy
	q.subdivide_width = 6
	q.subdivide_depth = 6
	mi.mesh = q
	mi.material_override = mat
	mi.position = konum
	mi.rotation = don
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func gece_ayarla(acik: bool) -> void:
	gece = acik
	var env := cevre.environment
	var gm: ProceduralSkyMaterial = env.sky.sky_material
	if acik:
		gm.sky_top_color = P.GECE_GOK_UST
		gm.sky_horizon_color = P.GECE_GOK_UFUK
		gm.ground_horizon_color = Color(0.1, 0.1, 0.14)
		gm.ground_bottom_color = Color(0.02, 0.02, 0.04)
		gm.sun_angle_max = 0.0
		env.ambient_light_color = Color(0.35, 0.4, 0.55)
		env.ambient_light_energy = 0.55
		gunes.light_color = Color(0.92, 0.95, 1.0)
		gunes.light_energy = 1.0
		gunes.rotation_degrees = Vector3(-70, -10, 0)
		for l in lambalar:
			l.emission_energy_multiplier = 3.0
		saha_mat.set_shader_parameter("cim1", P.GECE_CIM1)
		saha_mat.set_shader_parameter("cim2", P.GECE_CIM2)
	else:
		gm.sky_top_color = P.GOK_UST
		gm.sky_horizon_color = P.GOK_UFUK
		gm.ground_horizon_color = P.GOK_UFUK.darkened(0.2)
		gm.ground_bottom_color = P.KUM_KOYU.darkened(0.4)
		gm.sun_angle_max = 30.0
		env.ambient_light_color = P.ORTAM
		env.ambient_light_energy = 0.7
		gunes.light_color = P.GUNES
		gunes.light_energy = 1.2
		gunes.rotation_degrees = Vector3(-52, -28, 0)
		for l in lambalar:
			l.emission_energy_multiplier = 0.0
		saha_mat.set_shader_parameter("cim1", P.CIM1)
		saha_mat.set_shader_parameter("cim2", P.CIM2)

func ag_salla(kale: int, guc: float) -> void:
	var mat: ShaderMaterial = aglar[kale]
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("sallan", v), guc, 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	_zaman += delta
	coskun = move_toward(coskun, 0.0, delta * 0.25)
	seyirci_mat.set_shader_parameter("zaman", _zaman)
	seyirci_mat.set_shader_parameter("coskun", coskun)
