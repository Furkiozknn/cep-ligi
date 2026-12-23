extends RefCounted
## Cep Ligi'nin ara sahneleri: mahalledeki kafes, ortadaki tek kupa. Sahadaki oyuncular, top ve kamera kullanılır; kupa burada kurulur.
## Giriş ilk tek kişilik maçta, final öncesi, ilk galibiyet ve ilk yenilgi birer kez; kupayı kaldırma her kupada. Maç sahne sürerken ilerlemez.

const Mac = preload("res://scripts/sim/mac.gd")
const Saha = preload("res://scripts/oyun/saha.gd")
const P = preload("res://scripts/oyun/palet.gd")

var ana
var _kupa: Node3D


func _init(a) -> void:
	ana = a


static func _y(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


## Kamerayı koyar; dar ekranda görüş açısı büyür ki kadrajın eni korunsun.
func _bak(yer: Vector3, hedef: Vector3, aci := 42.0) -> void:
	var b: Vector2 = ana.get_viewport().get_visible_rect().size
	var o := b.x / maxf(b.y, 1.0)
	ana.kamera.fov = aci if o >= 1.6 else minf(80.0, rad_to_deg(2.0 * atan(tan(deg_to_rad(aci) * 0.5) * 1.45 / o)))
	ana.kamera.position = yer
	ana.kamera.look_at(hedef)


func _ac(l: Array, bitti: Callable, koru := 0.35) -> void:
	var eski: String = ana.durum
	ana.durum = "sahne"
	ana.arayuz.visible = false
	ana.pas_balonu.visible = false
	ana.ara.oyna(l, func() -> void:
		if _kupa != null:
			_kupa.queue_free()
			_kupa = null
		ana.arayuz.visible = true
		ana.durum = eski
		ana._boyut_degisti()
		bitti.call(), koru)


## Oyuncuyu yürütür (yalnız görüntü); varınca topa döner.
func _yuru(o, hedef: Vector2, hiz: float, dt: float) -> void:
	var fark: Vector2 = hedef - o.konum
	if fark.length() < 0.08:
		o.hiz = Vector2.ZERO
		return
	o.hiz = fark.normalized() * minf(hiz, fark.length() / maxf(dt, 0.001))
	o.yon = fark.normalized()
	o.konum += o.hiz * dt
	o.kosu_faz += o.hiz.length() * dt * 1.6


func _goster(dt: float) -> void:
	for o in ana.mac.oyuncular:
		o.vurus_anim = maxf(o.vurus_anim - dt * 3.2, 0.0)
	ana._gorselleri_guncelle(dt)
	for g in ana.gorseller:
		g.secili_yap(null)
	for e in ana.etiketler:
		e.visible = false


func _kupa_kur(yer: Vector3) -> void:
	_kupa = Node3D.new()
	ana.add_child(_kupa)
	_kupa.position = yer
	var altin := Saha.toon(P.VURGU, 0.6, true)
	for q in [[0.2, 0.26, 0.1, 0.05, P.LACIVERT], [0.15, 0.2, 0.08, 0.14, P.LACIVERT], [0.05, 0.12, 0.2, 0.28, null], [0.3, 0.09, 0.42, 0.58, null], [0.33, 0.33, 0.05, 0.8, null]]:
		var m := CylinderMesh.new()
		m.top_radius = q[0]
		m.bottom_radius = q[1]
		m.height = q[2]
		m.radial_segments = 20
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = altin if q[4] == null else Saha.toon(q[4], 0.2)
		mi.position.y = q[3]
		_kupa.add_child(mi)
	for s in [-1.0, 1.0]:
		var t := TorusMesh.new()
		t.inner_radius = 0.09
		t.outer_radius = 0.14
		t.rings = 16
		t.ring_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = altin
		mi.position = Vector3(s * 0.3, 0.6, 0)
		mi.rotation.x = PI * 0.5
		_kupa.add_child(mi)


func giris(bitti: Callable) -> void:
	ana.arayuz.menu_gizle()
	ana.mac_baslat("demo")
	ana.saha.stad_ayarla(0)
	ana._top_sec()
	ana.ses.kalabalik_baslat()
	for i in 200:
		ana.mac.adim(_yz())
	var m = ana.mac
	var pas := [Vector2(3.0, 5.5), Vector2(8.0, -4.0), Vector2(12.5, 3.0), Vector2(20.8, -1.2)]   # üç pas, sonra köşeye şut
	var birik := [0.0]
	var akis := func(dt: float) -> void:
		birik[0] += minf(dt, 0.05)
		while birik[0] >= Mac.DT:
			birik[0] -= Mac.DT
			m.adim(_yz())
		_goster(dt)
	_ac([
		{"sure": 3.8, "yazi": "Okul bitince herkes aynı yere koşar: mahalledeki kafese.", "gir": func() -> void: ana.ses.cal("duduk", -10.0),
			"kare": func(k: float, _t: float, dt: float) -> void:
				akis.call(dt)
				_bak(Vector3(lerpf(-30.0, -14.0, _y(k)), lerpf(15.0, 9.0, _y(k)), lerpf(30.0, 22.0, _y(k))), Vector3(lerpf(4.0, 0.0, k), 1.5, -2.0))},
		{"sure": 3.6, "yazi": "Taç yok, korner yok. Top duvardan döner, oyun durmaz.",
			"kare": func(k: float, _t: float, dt: float) -> void:
				akis.call(dt)
				var q: Vector3 = ana.top_dugum.position
				_bak(Vector3(clampf(q.x, -12.0, 12.0) - 4.0 + k * 3.0, 3.2, clampf(q.z, -8.0, 6.0) + 8.5), Vector3(q.x, 0.8, q.z), 46.0)},
		{"sure": 4.6, "yazi": "Üç isabetli pas topu kor yapar. Onu kaleci bile tutamaz.", "gir": func() -> void: _pas_kur(pas),
			"kare": func(k: float, t: float, dt: float) -> void: _pas_oyna(pas, k, t, dt)},
		{"sure": 3.6, "yazi": "Ortada tek bir kupa var. Dört takım da onu istiyor.", "gir": func() -> void:
				ana._isi = 0.0
				m.zincir = 0
				m.kor_sut = false
				m.durum = "oyun"
				m.top.konum = Vector3(0, -3.0, 0)
				_kupa_kur(Vector3.ZERO)
				for o in m.oyuncular:
					var yan := -1.0 if o.takim == 0 else 1.0
					o.durum = "normal"
					o.hiz = Vector2.ZERO
					o.konum = Vector2(yan * (2.7 + 0.25 * absf(o.no % 4 - 1.5)), (o.no % 4 - 1.5) * 1.25)
					o.yon = Vector2(-yan, -0.25 * (o.no % 4 - 1.5)).normalized(),
			"kare": func(k: float, t: float, dt: float) -> void:
				_goster(dt)
				ana.top_golge.position.y = -1.0
				_kupa.rotation.y = t * 0.7
				var a := lerpf(-0.45, 0.35, _y(k))
				var r := lerpf(5.6, 4.2, _y(k))
				_bak(Vector3(sin(a) * r, lerpf(2.6, 1.5, _y(k)), cos(a) * r), Vector3(0, 0.75, 0))},
	], func() -> void:
		ana.top_golge.position.y = 0.025
		bitti.call())


func _yz() -> Dictionary:
	var k: Dictionary = ana.yzler[0].komutlar(Mac.DT, [])
	k.merge(ana.yzler[1].komutlar(Mac.DT, []))
	return k


func _pas_kur(pas: Array) -> void:
	var m = ana.mac
	m.durum = "oyun"
	m.zincir = 0
	m.kor_sut = false
	var hucum := [1, 2, 3]
	for i in 3:
		var o = m.oyuncular[hucum[i]]
		o.durum = "normal"
		o.hiz = Vector2.ZERO
		o.konum = pas[i] - Vector2(0.5, 0.0)
		o.yon = Vector2.RIGHT
	for i in 3:
		var o = m.oyuncular[5 + i]
		o.durum = "normal"
		o.konum = [Vector2(6.5, 1.5), Vector2(11.0, -1.5), Vector2(15.0, 4.6)][i]
	m.oyuncular[4].konum = Vector2(18.8, 0.3)
	m.oyuncular[4].durum = "normal"
	m.oyuncular[0].konum = Vector2(-18.0, 0.0)
	m.top.konum = Vector3(pas[0].x, Mac.TOP_R, pas[0].y)


func _pas_oyna(pas: Array, k: float, t: float, dt: float) -> void:
	var m = ana.mac
	var an := [0.05, 0.25, 0.45, 0.72, 0.8]      # vuruşlar: pas, pas, (kontrol), şut, ağ
	var once := k - dt / 4.6
	for i in 2:
		if once < an[i] and k >= an[i]:
			m.oyuncular[1 + i].vurus_anim = 1.0
			m.oyuncular[1 + i].vurus_tur = "pas"
			m.oyuncular[1 + i].yon = ((pas[i + 1] as Vector2) - pas[i]).normalized()
			ana.ses.cal("pas", -4.0)
		if once < an[i] + 0.16 and k >= an[i] + 0.16:
			m.zincir = i + 1
			ana.ses.cal("tik", -8.0, 1.0 + 0.25 * (i + 1))
	if once < 0.52 and k >= 0.52:
		m.zincir = 3
		ana.ses.cal("oh", -10.0, 1.2)
	if once < an[3] and k >= an[3]:
		m.oyuncular[3].vurus_anim = 1.0
		m.oyuncular[3].vurus_tur = "sut"
		m.oyuncular[3].yon = ((pas[3] as Vector2) - pas[2]).normalized()
		m.kor_sut = true
		ana.ses.cal("vurus", 0.0)
	if once < an[3] + 0.02 and k >= an[3] + 0.02:
		m.oyuncular[4].durum = "atlayis"
		m.oyuncular[4].atlayis_yon = -1.0
		m.oyuncular[4].durum_sure = 0.55
	if once < an[4] and k >= an[4]:
		ana.saha.ag_salla(1, 1.0)
		ana.saha.coskun = 1.0
		ana.ses.cal("ag", -4.0)
		ana.ses.kalabalik_hedef = -6.0
	m.oyuncular[4].durum_sure = maxf(0.0, m.oyuncular[4].durum_sure - dt)
	var p: Vector2 = pas[0]
	if k < an[3]:
		var i := 0 if k < an[1] else 1
		p = (pas[i] as Vector2).lerp(pas[i + 1], clampf((k - an[i]) / 0.16, 0.0, 1.0))
	else:
		p = (pas[2] as Vector2).lerp(pas[3], clampf((k - an[3]) / (an[4] - an[3]), 0.0, 1.0))
	m.top.konum = Vector3(p.x, Mac.TOP_R + (0.9 * clampf((k - an[3]) / 0.08, 0.0, 1.0) if k > an[3] else 0.0), p.y)
	for j in 3:      # savunma topun peşinde
		var o = m.oyuncular[5 + j]
		_yuru(o, p + Vector2(1.6, (j - 1) * 1.8), 3.4, dt)
		if k < an[3]:
			o.yon = (p - o.konum).normalized()
	_goster(dt)
	_bak(Vector3(lerpf(1.0, 9.5, _y(k)), lerpf(4.6, 3.4, k), lerpf(13.0, 9.5, _y(k))), Vector3(lerpf(5.0, 16.5, _y(k)), 0.8, 0.0), 44.0)
	ana.kamera.position += Vector3(0, sin(t * 40.0) * 0.05, 0) * clampf(1.0 - absf(k - an[4]) * 12.0, 0.0, 1.0)


## Final öncesi: iki takım kupanın iki yanında. Santra dizilişi geri konur.
func final_mac(bitti: Callable) -> void:
	var m = ana.mac
	var sakla := []
	for o in m.oyuncular:
		sakla.append([o.konum, o.yon, o.hiz])
		var yan := -1.0 if o.takim == 0 else 1.0
		o.konum = Vector2(yan * 7.0, (o.no % 4 - 1.5) * 1.5)
		o.yon = Vector2(-yan, 0)
	var top: Vector3 = m.top.konum
	m.top.konum = Vector3(0, -3.0, 0)
	ana.ses.kalabalik_baslat()
	ana.ses.kalabalik_hedef = -6.0
	ana.saha.coskun = 1.0
	var yuru := func(dt: float) -> void:
		for o in m.oyuncular:
			var yan := -1.0 if o.takim == 0 else 1.0
			_yuru(o, Vector2(yan * 1.9, (o.no % 4 - 1.5) * 1.5), 1.7, dt)
			if o.hiz == Vector2.ZERO:
				o.yon = Vector2(-yan, 0)
		_goster(dt)
		ana.top_golge.position.y = -1.0
	_ac([
		{"sure": 3.4, "yazi": "Final. Mahallede kimse evde değil.", "gir": func() -> void: _kupa_kur(Vector3.ZERO),
			"kare": func(k: float, _t: float, dt: float) -> void:
				yuru.call(dt)
				_kupa.rotation.y += dt * 0.6
				_bak(Vector3(lerpf(5.0, 0.0, _y(k)), lerpf(7.5, 2.4, _y(k)), lerpf(19.0, 9.0, _y(k))), Vector3(0, 1.4, -1.0))},
		{"sure": 3.6, "yazi": "%s kupanın son sahibi. Geri vermeye niyetleri yok." % ana.arayuz.takim_adlari[1],
			"kare": func(k: float, _t: float, dt: float) -> void:
				yuru.call(dt)
				_kupa.rotation.y += dt * 0.6
				_bak(Vector3(lerpf(-2.2, -1.3, _y(k)), 1.75, lerpf(4.6, 3.4, _y(k))), Vector3(1.9, 1.15, -0.4), 40.0)},
	], func() -> void:
		for i in m.oyuncular.size():
			m.oyuncular[i].konum = sakla[i][0]
			m.oyuncular[i].yon = sakla[i][1]
			m.oyuncular[i].hiz = sakla[i][2]
		m.top.konum = top
		ana.top_golge.position.y = 0.025
		bitti.call(), 0.8)


## Kazananlar kupanın çevresinde. kupa: kupayı kaldırdı; değilse ilk galibiyet.
func zafer(kupa: bool, bitti: Callable) -> void:
	var m = ana.mac
	for o in m.oyuncular:
		o.durum = "normal"
		if o.takim == 0:
			var a: float = [-0.95, -0.35, 0.35, 0.95][o.no % 4]
			o.konum = Vector2(sin(a) * 3.0, -cos(a) * 1.7)
			o.yon = Vector2(-sin(a) * 0.5, 1.0).normalized()
		else:
			o.konum = Vector2(9.0 + o.no % 4 * 1.2, -7.0 + o.no % 4 * 1.6)
			o.yon = Vector2(1, 0.3).normalized()
		o.hiz = Vector2.ZERO
	m.top.konum = Vector3(1.3, Mac.TOP_R, 0.9)
	ana.saha.coskun = 1.0
	ana.ses.kalabalik_hedef = -4.0
	var cek := func(k: float, dt: float, r0: float, r1: float, y0: float, y1: float) -> void:
		_goster(dt)
		if _kupa != null:
			_kupa.rotation.y += dt * 0.8
			_kupa.position.y = 1.0 + sin(ana._zaman * 2.4) * 0.08
		var a := lerpf(0.35, -0.3, _y(k))
		_bak(Vector3(sin(a) * lerpf(r0, r1, _y(k)), lerpf(y0, y1, _y(k)), cos(a) * lerpf(r0, r1, _y(k))), Vector3(0, 1.2, -0.6))
	if not kupa:
		_ac([{"sure": 3.4, "yazi": "Kafeste ilk galibiyet. Artık herkes adını biliyor.", "gir": func() -> void: ana.ses.cal("gol", -4.0),
			"kare": func(k: float, _t: float, dt: float) -> void: cek.call(k, dt, 6.0, 8.5, 1.6, 3.6)}], bitti, 0.6)
		return
	var gece: bool = ana.saha.gece
	_ac([
		{"sure": 3.6, "yazi": "%s kupayı kaldırdı. Bütün mahalle ayakta." % ana.arayuz.takim_adlari[0], "gir": func() -> void:
				_kupa_kur(Vector3(0, 1.0, -0.3))
				ana.ses.cal("gol", 0.0),
			"kare": func(k: float, _t: float, dt: float) -> void: cek.call(k, dt, 6.4, 4.6, 2.6, 1.5)},
		{"sure": 3.6, "yazi": "Hava karardı, kimse eve gitmedi. Kupa bu gece sahada uyuyacak.", "gir": func() -> void:
				ana.saha.gece_ayarla(true)
				ana.saha.coskun = 1.0,
			"kare": func(k: float, _t: float, dt: float) -> void: cek.call(k, dt, 7.0, 24.0, 2.4, 12.0)},
	], func() -> void:
		ana.saha.gece_ayarla(gece)
		bitti.call(), 0.6)


func yenilgi(bitti: Callable) -> void:
	var m = ana.mac
	for o in m.oyuncular:
		o.durum = "normal"
		o.hiz = Vector2.ZERO
		if o.takim == 0:
			o.konum = [Vector2(-3.4, -1.2), Vector2(-1.6, 0.4), Vector2(1.9, -0.6), Vector2(3.6, 1.0)][o.no % 4]
			o.yon = Vector2(-0.4 + 0.3 * (o.no % 4), 1.0).normalized()
			if o.no % 4 in [1, 3]:
				o.durum = "tutus"
		else:
			o.konum = Vector2(-12.0 - o.no % 4, -8.0 + o.no % 4 * 2.0)
	m.durum = "oyun"
	m.top.konum = Vector3(0.2, Mac.TOP_R, 2.4)
	_ac([
		{"sure": 3.2, "yazi": "Son düdük. Ayaklar ağır, kimse konuşmuyor.", "gir": func() -> void: ana.ses.cal("oh", -6.0),
			"kare": func(k: float, _t: float, dt: float) -> void:
				_goster(dt)
				_bak(Vector3(lerpf(-2.0, 1.0, _y(k)), lerpf(1.2, 1.5, k), lerpf(6.6, 7.6, _y(k))), Vector3(0, 0.85, 0))},
		{"sure": 3.4, "yazi": "Ama kafesin kapısı kilitlenmez. Top hâlâ orada.",
			"kare": func(k: float, t: float, dt: float) -> void:
				m.top.konum.x = 0.2 + 0.7 * _y(minf(1.0, t / 2.4))
				for o in m.oyuncular:
					if o.takim == 0:
						o.durum = "normal"
						_yuru(o, Vector2(o.konum.x * 1.02, -11.0), 1.5, dt)
				_goster(dt)
				_bak(Vector3(0.9, lerpf(0.7, 1.6, _y(k)), lerpf(4.4, 6.2, _y(k))), Vector3(0.6, 0.5, 0.0), 40.0)},
	], bitti, 0.6)
