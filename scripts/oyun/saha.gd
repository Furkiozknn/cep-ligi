extends Node3D
## Sahayı, kafes duvarları, kaleleri, tribünleri ve ışıkları kodla kurar.

const Mac = preload("res://scripts/sim/mac.gd")
const TOON = preload("res://shaders/toon.gdshader")
const SAHA = preload("res://shaders/saha.gdshader")
const AG = preload("res://shaders/ag.gdshader")
const SEYIRCI = preload("res://shaders/seyirci.gdshader")
const KONTUR = preload("res://shaders/kontur.gdshader")
const LAMBA = preload("res://shaders/lamba.gdshader")
const P = preload("res://scripts/oyun/palet.gd")
## Stadyumlar: çim renkleri (gündüz, gece), çizgi, gök, panolar. Zeminin topa etkisi Mac.ZEMINLER'de, aynı sırayla.
const STADLAR := [
	{"ad": "Mahalle Stadı", "not": "çim, tribünler dolu", "cim": [P.CIM1, P.CIM2], "gece_cim": [P.GECE_CIM1, P.GECE_CIM2], "cizgi": Color("#fbf7ee"),
		"gok": [P.GOK_UST, P.GOK_UFUK], "pano": [P.DENIZ, P.LACIVERT_ACIK, P.MERCAN], "cevre": P.KUM_KOYU},
	{"ad": "Kar Yaylası", "not": "donmuş kar: top uzun kayar", "cim": [Color("#9db4cb"), Color("#abc0d4")], "gece_cim": [Color("#8fa3bd"), Color("#9db1c9")], "cizgi": Color("#24408a"),
		"gok": [Color("#8fb0cf"), Color("#e6edf2")], "pano": [Color("#8a4b36"), Color("#6d3a2b"), Color("#a35f3f")], "cevre": Color("#e2eaf1")},
	{"ad": "Sahil", "not": "kum: top çabuk durur, az seker", "cim": [Color("#d9b978"), Color("#e2c589")], "gece_cim": [Color("#a48a5e"), Color("#ae956a")], "cizgi": Color("#1d5f9c"),
		"gok": [Color("#4fa6dc"), Color("#cfeef2")], "pano": [Color("#f4ecd8"), Color("#2fa39a"), P.MERCAN], "cevre": Color("#e3c78c")},
	{"ad": "Çatı Katı", "not": "sert zemin: top çok seker", "cim": [Color("#6f6a80"), Color("#7a758b")], "gece_cim": [Color("#625e75"), Color("#6c6880")], "cizgi": Color("#ffd98a"),
		"gok": [Color("#5a5f9e"), Color("#f2a878")], "pano": [Color("#d9468f"), Color("#3a3f66"), Color("#36b5c9")], "cevre": Color("#6a6472")},
]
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
var stad := 0
var _panolar := []           # reklam panosu malzemeleri, stadyuma göre boyanır
var _tribun: Node3D          # mahalle stadının tribünleri ve çatısı
var _dekor: Node3D           # öteki stadyumların çevresi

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
	_tribun = Node3D.new()
	add_child(_tribun)
	var h := 0.8
	var parca := 8.0
	var i := 0
	for sz in [-1.0, 1.0]:
		var x := -X
		while x < X - 0.01:
			_kutu(Vector3(parca - 0.06, h, 0.18), Vector3(x + parca * 0.5, h * 0.5, sz * (Z + 0.09)), _pano())
			x += parca
			i += 1
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var uz := Z - Mac.KALE_Z
			_kutu(Vector3(0.18, h, uz), Vector3(sx * (X + 0.09), h * 0.5, sz * (Mac.KALE_Z + uz * 0.5)), _pano())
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
		_kutu(Vector3(X * 2.0 + 10.0, 0.75, 1.2), Vector3(0, y, -geri), seyirci_mat, _tribun)
		for sx in [-1.0, 1.0]:
			_kutu(Vector3(1.2, 0.75, Z * 2.0 + 4.0), Vector3(sx * (X + 3.4 + kat * 1.2), y, -0.5), seyirci_mat, _tribun)
	_kutu(Vector3(X * 2.0 + 14.0, 1.2, 1.0), Vector3(0, 4.6, -(Z + 7.8)), beton, _tribun)
	# çatı
	_kutu(Vector3(X * 2.0 + 12.0, 0.25, 7.5), Vector3(0, 6.4, -(Z + 4.4)), toon(P.DENIZ, 0.1), _tribun)
	# projektör kuleleri
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := Vector3(sx * (X + 6.0), 0, sz * (Z + 5.0))
			_silindir(0.18, 11.0, p + Vector3(0, 5.5, 0), toon(P.LACIVERT_ACIK, 0.1))
			var lamba := ShaderMaterial.new()
			lamba.shader = LAMBA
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
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED   # mat boyada görünmüyordu, her piksele yük bindiriyordu
	cevre.environment = env
	add_child(cevre)
	stad_ayarla(0)

func _pano() -> ShaderMaterial:
	var m := toon(P.DENIZ, 0.2)
	_panolar.append(m)
	return m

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
	var st: Dictionary = STADLAR[stad]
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
			l.set_shader_parameter("guc", 3.0)
		saha_mat.set_shader_parameter("cim1", st["gece_cim"][0])
		saha_mat.set_shader_parameter("cim2", st["gece_cim"][1])
	else:
		gm.sky_top_color = st["gok"][0]
		gm.sky_horizon_color = st["gok"][1]
		gm.ground_horizon_color = (st["gok"][1] as Color).darkened(0.2)
		gm.ground_bottom_color = (st["cevre"] as Color).darkened(0.4)
		gm.sun_angle_max = 30.0
		env.ambient_light_color = P.ORTAM
		env.ambient_light_energy = 0.7
		gunes.light_color = P.GUNES
		gunes.light_energy = 1.2
		gunes.rotation_degrees = Vector3(-52, -28, 0)
		for l in lambalar:
			l.set_shader_parameter("guc", 0.0)
		saha_mat.set_shader_parameter("cim1", st["cim"][0])
		saha_mat.set_shader_parameter("cim2", st["cim"][1])
	# malzemeler ışığı kendileri hesaplar (shaders/isik.gdshaderinc), güneşi ve ortam rengini buradan alırlar
	var g := gunes.light_color.srgb_to_linear() * gunes.light_energy * PI
	var o := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
	RenderingServer.global_shader_parameter_set("gunes_yon", gunes.basis.z)
	RenderingServer.global_shader_parameter_set("gunes_renk", Vector3(g.r, g.g, g.b))
	RenderingServer.global_shader_parameter_set("ortam_renk", Vector3(o.r, o.g, o.b))

## Stadyumu değiştirir: zemin ve pano renkleri, çevre süsleri, gök.
func stad_ayarla(no: int) -> void:
	stad = clampi(no, 0, STADLAR.size() - 1)
	var st: Dictionary = STADLAR[stad]
	for i in _panolar.size():
		_panolar[i].set_shader_parameter("renk", st["pano"][[0, 1, 0, 2][i % 4]])
	saha_mat.set_shader_parameter("cizgi_renk", st["cizgi"])
	_tribun.visible = stad == 0
	if _dekor != null:
		_dekor.queue_free()
	_dekor = Node3D.new()
	add_child(_dekor)
	var r := RandomNumberGenerator.new()
	r.seed = 77 + stad
	match stad:
		1:
			_yayla(r)
		2:
			_sahil(r)
		3:
			_cati(r)
	gece_ayarla(gece)

func _yer(renk: Color, y: float = -0.06, boy := Vector2(150, 110), konum := Vector3(0, 0, -18)) -> MeshInstance3D:
	return _kutu(Vector3(boy.x, 0.1, boy.y), konum + Vector3(0, y - 0.05, 0), toon(renk, 0.0), _dekor)

func _koni(alt: float, ust: float, h: float, konum: Vector3, mat: Material, kose: int = 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.bottom_radius = alt
	c.top_radius = ust
	c.height = h
	c.radial_segments = kose
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	mi.position = konum + Vector3(0, h * 0.5, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dekor.add_child(mi)
	return mi

## Küçük tribün: arka kenarda birkaç basamak seyirci.
func _basamak(kat: int, yari: float) -> void:
	for k in kat:
		_kutu(Vector3(yari * 2.0, 0.75, 1.2), Vector3(0, 0.6 + k * 0.75, -(Mac.SAHA_Z + 1.8 + k * 1.2)), seyirci_mat, _dekor)

func _yayla(r: RandomNumberGenerator) -> void:
	_yer(STADLAR[1]["cevre"])
	_basamak(2, 13.0)
	var kar := toon(Color("#f3f7fa"), 0.1)
	var cam := toon(Color("#3f6b62"), 0.1)
	var govde := toon(Color("#5a4036"), 0.1)
	for i in 5:                    # karlı dağlar
		var x := -52.0 + i * 26.0 + r.randf_range(-4, 4)
		var h := r.randf_range(15.0, 24.0)
		_koni(h * 0.95, 0.0, h, Vector3(x, -0.5, -62.0), toon(Color("#8fa3b8"), 0.1), 6)
		_koni(h * 0.40, 0.0, h * 0.42, Vector3(x, -0.5 + h * 0.585, -61.9), kar, 6)
	var yerler: Array = []
	for i in 15:                   # arkada çam sırası
		yerler.append(Vector3(-34.0 + i * 4.9 + r.randf_range(-1.4, 1.4), 0, -21.0 - r.randf_range(0, 9)))
	for sx: float in [-1.0, 1.0]:
		for i in 4:
			yerler.append(Vector3(sx * r.randf_range(26.0, 32.0), 0, -11.0 + i * 6.0))
	for p: Vector3 in yerler:
		var b := r.randf_range(0.9, 1.5)
		_koni(0.28 * b, 0.28 * b, 1.0 * b, p, govde, 6)
		_koni(1.9 * b, 0.0, 3.0 * b, p + Vector3(0, 0.8 * b, 0), cam)
		_koni(1.4 * b, 0.0, 2.4 * b, p + Vector3(0, 2.3 * b, 0), cam)
		_koni(0.72 * b, 0.0, 1.3 * b, p + Vector3(0, 3.5 * b, 0), kar)
	var yagis := CPUParticles3D.new()   # hafif kar
	yagis.amount = 110
	yagis.lifetime = 6.0
	yagis.preprocess = 6.0
	yagis.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	yagis.emission_box_extents = Vector3(26, 0.5, 16)
	yagis.position = Vector3(0, 12, -2)
	yagis.direction = Vector3(0.3, -1, 0)
	yagis.spread = 12.0
	yagis.gravity = Vector3.ZERO
	yagis.initial_velocity_min = 1.8
	yagis.initial_velocity_max = 2.6
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color.WHITE
	q.material = m
	yagis.mesh = q
	_dekor.add_child(yagis)

func _sahil(r: RandomNumberGenerator) -> void:
	_yer(STADLAR[2]["cevre"])
	_yer(Color("#f3f6ee"), 0.01, Vector2(150, 1.0), Vector3(0, 0, -24.6))   # köpük
	_yer(Color("#2f9fc4"), 0.0, Vector2(170, 60), Vector3(0, 0, -55.0))
	_yer(Color("#58bfd0"), 0.02, Vector2(150, 5), Vector3(0, 0, -27.6))
	_basamak(1, 17.0)
	var govde := toon(Color("#9a7450"), 0.1)
	var yaprak := toon(Color("#3f9a5c"), 0.1)
	var yerler: Array = []
	for i in 8:
		yerler.append(Vector3(-31.0 + i * 8.9 + r.randf_range(-2, 2), 0, -18.6 - r.randf_range(0, 3)))
	for sx: float in [-1.0, 1.0]:
		for i in 2:
			yerler.append(Vector3(sx * r.randf_range(26.0, 29.0), 0, -7.0 + i * 11.0))
	for p: Vector3 in yerler:      # palmiyeler
		var h := r.randf_range(4.2, 6.0)
		var g := _koni(0.26, 0.17, h, p, govde, 7)
		g.rotation.z = r.randf_range(-0.12, 0.12)
		var tepe := p + Vector3(-sin(g.rotation.z) * h * 0.5, h, 0)
		for k in 7:
			var a := k * TAU / 7.0 + r.randf_range(-0.2, 0.2)
			var y := _kutu(Vector3(2.3, 0.07, 0.55), tepe + Vector3(cos(a) * 1.05, -0.28, sin(a) * 1.05), yaprak, _dekor)
			y.rotation = Vector3(0, -a, 0)
			y.rotate_object_local(Vector3.BACK, -0.42)
	var renkler := [P.MERCAN, P.VURGU, Color("#2fa39a"), P.KREM]
	for i in 9:                    # şemsiyeler
		var p2 := Vector3(-26.0 + i * 6.5 + r.randf_range(-1.5, 1.5), 0, -16.4 - r.randf_range(0, 1.2))
		_koni(0.05, 0.05, 2.0, p2, toon(P.KREM, 0.1), 5)
		_koni(1.35, 0.0, 0.7, p2 + Vector3(0, 1.7, 0), toon(renkler[i % 4], 0.1), 10)
	for i in 3:                    # yelkenliler
		var p3 := Vector3(-24.0 + i * 25.0 + r.randf_range(-4, 4), 0, -40.0 - i * 4.0)
		_kutu(Vector3(3.4, 0.6, 1.0), p3 + Vector3(0, 0.3, 0), toon(P.LACIVERT_ACIK, 0.1), _dekor)
		_koni(1.7, 0.0, 4.6, p3 + Vector3(0, 0.6, 0), toon(P.KREM, 0.1), 3)

func _cati(r: RandomNumberGenerator) -> void:
	_kutu(Vector3(Mac.SAHA_X * 2.0 + 14.0, 1.0, Mac.SAHA_Z * 2.0 + 11.0), Vector3(0, -0.56, -1.0), toon(STADLAR[3]["cevre"], 0.1), _dekor)
	var korkuluk := toon(Color("#4b4757"), 0.1)
	_kutu(Vector3(Mac.SAHA_X * 2.0 + 14.0, 1.0, 0.4), Vector3(0, 0.4, -(Mac.SAHA_Z + 6.4)), korkuluk, _dekor)
	for sx: float in [-1.0, 1.0]:
		_kutu(Vector3(0.4, 1.0, Mac.SAHA_Z * 2.0 + 11.0), Vector3(sx * (Mac.SAHA_X + 6.8), 0.4, -1.0), korkuluk, _dekor)
	_basamak(2, 9.0)
	# su deposu ve havalandırmalar
	_koni(1.7, 1.7, 2.6, Vector3(-17.0, 1.2, -(Mac.SAHA_Z + 4.2)), toon(Color("#8a5a44"), 0.1), 12)
	_koni(1.9, 0.0, 1.0, Vector3(-17.0, 3.8, -(Mac.SAHA_Z + 4.2)), toon(Color("#5d3d33"), 0.1), 12)
	for i in 3:
		_kutu(Vector3(2.0, 1.4, 1.6), Vector3(13.0 + i * 3.4, 0.7, -(Mac.SAHA_Z + 4.0)), toon(Color("#a9a7b2"), 0.1), _dekor)
	# şehir: ışıklı pencereli kuleler
	var pencere := StandardMaterial3D.new()
	pencere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pencere.albedo_color = Color("#ffd98a")
	var kuleler := [toon(Color("#3f3d63"), 0.1), toon(Color("#514a72"), 0.1), toon(Color("#2f3254"), 0.1)]
	for i in 16:
		var sag := i >= 12
		var g := r.randf_range(5.0, 8.0)
		var h := r.randf_range(24.0, 42.0)
		var p := Vector3(-52.0 + i * 9.4, -26.0 + h * 0.5, -34.0 - r.randf_range(0, 14))
		if sag:
			p = Vector3((1.0 if i % 2 == 0 else -1.0) * 37.0, -26.0 + h * 0.5, -14.0 + (i - 12) * 6.0)
		_kutu(Vector3(g, h, g), p, kuleler[i % 3], _dekor)
		var ust := p.y + h * 0.5
		for k in 6:
			var yy := ust - 1.6 - k * 2.2
			if yy < -3.0:
				break
			var en := r.randf_range(0.25, 0.8) * g
			var kay := r.randf_range(-0.5, 0.5) * (g - en) * 0.9
			if sag:
				_kutu(Vector3(0.1, 0.5, en), p + Vector3(-signf(p.x) * (g * 0.5 + 0.05), yy - p.y, kay), pencere, _dekor)
			else:
				_kutu(Vector3(en, 0.5, 0.1), p + Vector3(kay, yy - p.y, g * 0.5 + 0.05), pencere, _dekor)

func ag_salla(kale: int, guc: float) -> void:
	var mat: ShaderMaterial = aglar[kale]
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("sallan", v), guc, 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	_zaman += delta
	coskun = move_toward(coskun, 0.0, delta * 0.25)
	seyirci_mat.set_shader_parameter("zaman", _zaman)
	seyirci_mat.set_shader_parameter("coskun", coskun)
