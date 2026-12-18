extends Node3D
## Oyuncunun görünümü: ilkel şekillerden gövde ve kodla yapılan koşu, vuruş, kayma, atlayış ve düşüş hareketleri.
## Model +X yönüne bakar; düğüm Y ekseninde döndürülür.

const Saha = preload("res://scripts/oyun/saha.gd")

var beden: Node3D           # kayma/atlayışta eğilen kısım
var bacak := []             # [sol, sağ] kalça eklemleri
var kol := []
var forma_mat: ShaderMaterial
var halka: MeshInstance3D
var ok_isareti: MeshInstance3D
var golge: MeshInstance3D
var _dusus := 0.0
var _faz := 0.0

func _parca(mesh: Mesh, mat: Material, konum: Vector3, ebeveyn: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = konum
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ebeveyn.add_child(mi)
	return mi

static func _kapsul(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 3
	return c

## renkler: {"forma", "sort", "corap", "deri", "sac"}
func kur(renkler: Dictionary, golge_mesh: Mesh, golge_mat: Material) -> void:
	forma_mat = Saha.toon(renkler["forma"], 0.35, true)
	var sort_mat := Saha.toon(renkler["sort"], 0.35, true)
	var corap_mat := Saha.toon(renkler["corap"], 0.35, true)
	var deri_mat := Saha.toon(renkler["deri"], 0.25, true)
	var sac_mat := Saha.toon(renkler["sac"], 0.15, true)
	var ayakkabi := Saha.toon(Color(0.12, 0.12, 0.14), 0.2, true)
	golge = _parca(golge_mesh, golge_mat, Vector3(0, 0.02, 0), self)
	golge.scale = Vector3(1.2, 1, 1.2)
	beden = Node3D.new()
	add_child(beden)
	# gövde, şort
	var govde := _parca(_kapsul(0.21, 0.66), forma_mat, Vector3(0, 1.17, 0), beden)
	govde.scale = Vector3(0.8, 1.0, 1.15)
	var sort := _parca(_kapsul(0.2, 0.42), sort_mat, Vector3(0, 0.86, 0), beden)
	sort.scale = Vector3(0.85, 0.7, 1.15)
	# kafa ve saç
	var kafa_m := SphereMesh.new()
	kafa_m.radius = 0.15
	kafa_m.height = 0.3
	kafa_m.radial_segments = 12
	kafa_m.rings = 6
	_parca(kafa_m, deri_mat, Vector3(0.0, 1.63, 0), beden)
	var sac_m := SphereMesh.new()
	sac_m.radius = 0.158
	sac_m.height = 0.2
	sac_m.is_hemisphere = true
	sac_m.radial_segments = 12
	sac_m.rings = 4
	var sac := _parca(sac_m, sac_mat, Vector3(-0.015, 1.66, 0), beden)
	sac.rotation.z = 0.25
	# bacaklar
	for sz in [-1.0, 1.0]:
		var ek := Node3D.new()
		ek.position = Vector3(0, 0.82, sz * 0.105)
		beden.add_child(ek)
		_parca(_kapsul(0.075, 0.46), deri_mat, Vector3(0, -0.2, 0), ek)
		_parca(_kapsul(0.07, 0.4), corap_mat, Vector3(0, -0.56, 0), ek)
		var ayak := BoxMesh.new()
		ayak.size = Vector3(0.24, 0.08, 0.11)
		_parca(ayak, ayakkabi, Vector3(0.05, -0.78, 0), ek)
		bacak.append(ek)
	# kollar
	for sz in [-1.0, 1.0]:
		var ek := Node3D.new()
		ek.position = Vector3(0, 1.4, sz * 0.27)
		beden.add_child(ek)
		_parca(_kapsul(0.07, 0.24), forma_mat, Vector3(0, -0.09, 0), ek)
		_parca(_kapsul(0.055, 0.42), deri_mat, Vector3(0, -0.32, 0), ek)
		if renkler.get("eldiven", null) != null:
			var e := SphereMesh.new()
			e.radius = 0.075
			e.height = 0.15
			_parca(e, Saha.toon(renkler["eldiven"]), Vector3(0, -0.55, 0), ek)
		kol.append(ek)
	# seçim halkası ve ok
	var tor := TorusMesh.new()
	tor.inner_radius = 0.5
	tor.outer_radius = 0.62
	tor.rings = 24
	tor.ring_segments = 4
	var halka_mat := StandardMaterial3D.new()
	halka_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halka_mat.albedo_color = Saha.P.VURGU
	halka = _parca(tor, halka_mat, Vector3(0, 0.04, 0), self)
	halka.scale = Vector3(1, 0.15, 1)
	halka.visible = false
	var koni := CylinderMesh.new()
	koni.top_radius = 0.16
	koni.bottom_radius = 0.0
	koni.height = 0.3
	koni.radial_segments = 8
	ok_isareti = _parca(koni, halka_mat, Vector3(0, 2.15, 0), self)
	ok_isareti.visible = false

func secili_yap(renk) -> void:
	if renk == null:
		halka.visible = false
		ok_isareti.visible = false
		forma_mat.set_shader_parameter("parlama", 0.0)
		return
	var m: StandardMaterial3D = halka.material_override
	m.albedo_color = renk
	halka.visible = true
	ok_isareti.visible = true
	forma_mat.set_shader_parameter("parlama", 0.4)

## Simülasyondaki oyuncu durumunu görünüme yansıtır.
func guncelle(o, delta: float, zaman: float, kutlama: bool = false) -> void:
	position = Vector3(o.konum.x, 0, o.konum.y)
	var hedef_aci := atan2(-o.yon.y, o.yon.x)
	rotation.y = lerp_angle(rotation.y, hedef_aci, minf(1.0, delta * 18.0))
	var hiz: float = o.hiz.length()
	var kos := clampf(hiz / 7.0, 0.0, 1.0)
	_faz = o.kosu_faz * 2.6
	var salin := sin(_faz) * (0.15 + 0.85 * kos)
	var b_sol := salin * 0.95
	var b_sag := -salin * 0.95
	var k_sol := -salin * 0.8
	var k_sag := salin * 0.8
	var zip := absf(cos(_faz)) * 0.06 * kos
	var egim := -0.12 * kos
	var beden_don := Vector3.ZERO
	var beden_yer := Vector3(0, zip, 0)
	# vuruş: sağ bacak geri çekilip ileri savrulur
	if o.vurus_anim > 0.0:
		var a: float = 1.0 - o.vurus_anim
		var savur := -1.4 * sin(a * PI * 1.0) + (0.9 if a < 0.3 else 0.0) * sin(a / 0.3 * PI)
		match o.vurus_tur:
			"rovesata":
				beden_don = Vector3(0, 0, -PI * 1.1 * sin(a * PI))
				beden_yer.y += sin(a * PI) * 1.0
				b_sag = -2.2 * sin(a * PI)
			"vole":
				beden_don = Vector3(0.6 * sin(a * PI), 0, 0)
				b_sag = -1.8 * sin(a * PI)
			_:
				b_sag = savur * (1.3 if o.vurus_tur == "sut" else 0.9)
				k_sol = -0.9 * sin(a * PI)
				egim += 0.15 * sin(a * PI) * (1.0 if o.vurus_tur == "sut" else 0.5)
	match o.durum:
		"kayma":
			beden_don = Vector3(0, 0, -1.15)
			beden_yer = Vector3(0.1, 0.32, 0)
			b_sag = -1.3
			b_sol = -1.0
			k_sol = 1.2
			k_sag = 1.2
		"atlayis":
			var t := clampf(1.0 - o.durum_sure / 0.55, 0.0, 1.0)
			beden_don = Vector3(-o.atlayis_yon * 1.25 * sin(minf(t * 2.0, 1.0) * PI * 0.5), 0, 0)
			beden_yer = Vector3(0, 0.35 * sin(t * PI), 0)
			k_sol = 2.8 if o.atlayis_yon < 0.0 else 2.2
			k_sag = 2.8 if o.atlayis_yon > 0.0 else 2.2
		"tutus":
			k_sol = -1.3
			k_sag = -1.3
		"sendele":
			_dusus = minf(_dusus + delta * 4.0, 1.0)
			beden_don = Vector3(0, 0, -1.35 * sin(_dusus * PI * 0.5))
			beden_yer = Vector3(0, 0.12 * _dusus, 0)
	if kutlama and o.durum == "normal":
		k_sol = 2.7 + sin(zaman * 9.0) * 0.25
		k_sag = 2.7 - sin(zaman * 9.0) * 0.25
		beden_yer.y += absf(sin(zaman * 7.0 + o.no)) * 0.18
	if o.durum != "sendele":
		_dusus = 0.0
	beden.rotation = beden.rotation.lerp(beden_don + Vector3(0, 0, egim), minf(1.0, delta * 16.0))
	beden.position = beden.position.lerp(beden_yer, minf(1.0, delta * 16.0))
	bacak[0].rotation.z = lerpf(bacak[0].rotation.z, b_sol, minf(1.0, delta * 20.0))
	bacak[1].rotation.z = lerpf(bacak[1].rotation.z, b_sag, minf(1.0, delta * 20.0))
	kol[0].rotation.z = lerpf(kol[0].rotation.z, k_sol, minf(1.0, delta * 16.0))
	kol[1].rotation.z = lerpf(kol[1].rotation.z, k_sag, minf(1.0, delta * 16.0))
	if halka.visible:
		ok_isareti.position.y = 2.2 + sin(zaman * 6.0) * 0.06
