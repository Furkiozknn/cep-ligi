extends Node3D
## Oyunun yöneticisi: menü, maç döngüsü (60 Hz sabit adım), girdi, yapay zekâ, kamera, olaylar, tekrar, kayıt.

const Mac = preload("res://scripts/sim/mac.gd")
const Yz = preload("res://scripts/sim/yz.gd")
const Saha = preload("res://scripts/oyun/saha.gd")
const OyuncuGorsel = preload("res://scripts/oyun/oyuncu_gorsel.gd")
const Girdi = preload("res://scripts/oyun/girdi.gd")
const Ses = preload("res://scripts/oyun/ses.gd")
const Arayuz = preload("res://scripts/oyun/arayuz.gd")
const Palet = preload("res://scripts/oyun/palet.gd")
const Urunler = preload("res://scripts/oyun/urunler.gd")
const TOP_SHADER = preload("res://shaders/top.gdshader")
## Loafbrr, Balls (CC0), bkz. top/KAYNAK.txt. Sıra stadyumlarla aynı: mahalle, kar, sahil, çatı.
const TOPLAR := [[preload("res://top/futbol.obj"), preload("res://top/futbol.png")], [preload("res://top/futbol.obj"), preload("res://top/futbol.png")],
	[preload("res://top/voleybol.obj"), preload("res://top/voleybol.png")], [preload("res://top/basketbol.obj"), preload("res://top/basketbol.png")]]
const GOLGE_SHADER = preload("res://shaders/golge.gdshader")
signal olay_oldu(ol: Dictionary)
var kayit_yolu := "user://kayit.json"
const TEKRAR_KARE := 150          # golden önceki 2.5 sn
const INSAN_RENK := [Color(1.0, 0.86, 0.2), Color(0.3, 0.95, 1.0)]
const TAKIMLAR := [
	{"ad": "NARLAR", "forma": Color("#d0413a"), "sort": Color(0.96, 0.96, 0.96), "corap": Color("#d0413a"), "kaleci": Color(0.98, 0.78, 0.12)},
	{"ad": "MARTILAR", "forma": Color("#2f6cc0"), "sort": Color("#1f2b47"), "corap": Color(0.96, 0.96, 0.96), "kaleci": Color(0.25, 0.8, 0.35)},
	{"ad": "ÇINARLAR", "forma": Color(0.16, 0.62, 0.34), "sort": Color(0.95, 0.95, 0.92), "corap": Color(0.16, 0.62, 0.34), "kaleci": Color(0.95, 0.45, 0.1)},
	{"ad": "KUZGUNLAR", "forma": Color(0.14, 0.14, 0.17), "sort": Color(0.14, 0.14, 0.17), "corap": Color(0.98, 0.82, 0.15), "kaleci": Color(0.6, 0.3, 0.85)},
]

var saha: Saha
var ses: Ses
var arayuz: Arayuz
var kamera: Camera3D
var mac: Mac
var yzler := []                   # [Yz takım 0, Yz takım 1]
var girdiler := []                # Girdi nesneleri
var insan_takim := []             # her girdinin takımı
var gorseller := []
var top_dugum: Node3D
var top_mesh: MeshInstance3D
var top_iz: CPUParticles3D
var _isi := 0.0                    # topun görünen sıcaklığı (0..1)
var top_golge: MeshInstance3D
var pas_balonu: Label3D
var etiketler := []               # insan oyuncu üstündeki 1P/2P yazısı
var durum := "menu"               # menu, mac, duraklat, sonuc, sahne
var dokun: CanvasLayer           # telefon tuşları
var ortak: CanvasLayer             # dil, ses seviyesi, paylaşma
var ara: CanvasLayer               # ara sahne bantları ve yazısı
var market: CanvasLayer            # menüde ve maç sonunda jetonla alışveriş
var sahneler
var sahnesiz := false              # otomatik tur ve profil koşarken ara sahne açılmaz
var mod := "demo"                 # demo, cpu, iki_karsi, iki_ayni, antrenman
var ayar := {"zorluk": 0, "sure": 150.0, "gece": false, "ses": true, "muzik": true, "takim": 0, "stad": -1}   # yeni oyuncu Kolay'da başlar; stad -1: her maç sıradaki stadyum
var _stad_sira := 0
var _depo := {}                    # market: para, puan, al, sec, gor
var _gorunus := []                 # vitrin maçının kurulduğu görünüş ürünleri
const KUPA_STAD := [0, 1, 0]     # turların oynandığı stadyum
var kayit := {"kolay": [0, 0, 0], "orta": [0, 0, 0], "zor": [0, 0, 0], "iki": [0, 0, 0]}
var kupa := {"tur": 0, "kazanilan": 0, "en_iyi": 0, "hak": true}   # hak: yarı final/finalde bir kez yeniden oynama   # Cep Kupası: 3 tur, zorluk tur tur artar
const KUPA_TURLAR := ["Çeyrek final", "Yarı final", "Final"]
const KUPA_HIKAYE := [
	"Mahalle sahası, tribünler yarı dolu. Rakip genç ve hızlı ama acemi.",
	"Rakip disiplinli, kalesini iyi korur. Sabırlı oyna, boşluğu bekle.",
	"Tribünler tıklım tıklım. Rakip kupanın son sahibi; kazanan kupayı kaldırır."]
var _maclik := []                 # bu maçta harcanan tek seferlik ürünler
var _birikim := 0.0
var _zaman := 0.0
var _hiz_olcek := 1.0
var _kayit_halka := []            # tekrar için son karelerin görüntüsü
var _tekrar := []                 # oynatılan tekrar kareleri
var _tekrar_i := 0.0
var _gol_kareler := []            # gol anına kadarki kareler + sonrası
var _gol_ek := 0
var _gol_sayac := 0.0
var _kam_hedef := Vector3.ZERO
var _kam_sarsinti := 0.0
var _oto_secim_sayac := 0.0
var _antrenman := {"sut": 0, "gol": 0}
var _menu_ekran := "ana"
var _oynadi := false            # hiç tuşa basılmayan maç jeton getirmez
var oto_girdi := {}               # otomasyon: girdi no -> Komut (gerçek tuş yerine)
var oto_beyin: Callable           # otomasyon: (girdi no, oyuncu no) -> Komut, her adımda çağrılır
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	Girdi.eylemleri_kur()
	_kayit_yukle()
	saha = Saha.new()
	add_child(saha)
	saha.kur()
	ses = Ses.new()
	add_child(ses)
	ses.acik = ayar["ses"]
	ses.muzik_acik = ayar["muzik"]
	kamera = Camera3D.new()
	kamera.fov = 42.0
	kamera.far = 200.0
	add_child(kamera)
	kamera.position = Vector3(0, 17, 20)
	kamera.look_at(Vector3.ZERO)
	arayuz = Arayuz.new()
	add_child(arayuz)
	arayuz.secim.connect(_menu_secim)
	dokun = preload("res://scripts/oyun/dokunmatik.gd").new()
	dokun.duzen = _dokun_duzen
	dokun.kos_tusu = KEY_SHIFT
	dokun.durak_yeri = Vector2(1.0, 0.0)
	dokun.durak_kay = Vector2(-60, 56)
	add_child(dokun)
	ortak = preload("res://scripts/oyun/ortak.gd").new()
	ortak.taban = 0.5
	ortak.adres = "https://furkiozknn.github.io/cep-ligi/"
	ortak.kaynak = ["Abstraction · FREE Music Loop Bundle · tallbeard.itch.io · CC0", "Loafbrr · Balls · loafbrr.itch.io · CC0",
		"Gregor Quendel · Free Crowd Cheering Sounds · gregor-quendel.itch.io · CC BY 4.0",
		"Work With Sounds (Torsten Nilsson, Konrad Gutkowski) · Wikimedia Commons · CC BY 4.0",
		"Ci · 400 Sounds Pack · ci.itch.io · CC0", "Anthousai · Freesound · CC0"]
	ortak.menude = func() -> bool: return durum in ["menu", "duraklat"] and not market.acik
	ortak.ana_menude = func() -> bool: return durum == "menu" and _menu_ekran == "ana" and not market.acik
	ortak.alt_ekran = func() -> bool: return durum == "menu" and _menu_ekran != "ana"
	ortak.ara_ver = func() -> void:
		if durum == "mac":
			_duraklat()
	ortak.paylas = _paylas_metni
	ortak.kalite = func(k: int) -> void: get_viewport().msaa_3d = Viewport.MSAA_2X if k == 0 else Viewport.MSAA_DISABLED
	add_child(ortak)
	_market_kur()
	ara = preload("res://scripts/oyun/ara_sahne.gd").new()
	add_child(ara)
	sahneler = preload("res://scripts/oyun/sahneler.gd").new(self)
	_top_kur()
	pas_balonu = Label3D.new()
	pas_balonu.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pas_balonu.font_size = 64
	pas_balonu.pixel_size = 0.006
	pas_balonu.outline_size = 14
	pas_balonu.no_depth_test = true
	pas_balonu.text = "PAS!"
	pas_balonu.modulate = Color(1, 1, 1)
	pas_balonu.visible = false
	add_child(pas_balonu)
	saha.gece = ayar["gece"]
	get_viewport().size_changed.connect(_boyut_degisti)
	mac_baslat("demo")
	_ana_menu()
	var oto := ""
	var profil := ""
	var etiket := "deneme"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--oto="):
			oto = a.substr(6)
		elif a.begins_with("--profil="):
			profil = a.substr(9)
		elif a.begins_with("--etiket="):
			etiket = a.substr(9)
	sahnesiz = profil != "" or oto != ""
	if profil != "":
		var P = load("res://scripts/profil.gd")
		var pr = P.new()
		pr.ana = self
		pr.liste = profil.split(",")
		pr.etiket = etiket
		add_child(pr)
	if oto != "":
		var Oto = load("res://scripts/oto.gd")
		var o = Oto.new()
		o.ana = self
		o.senaryo = oto
		add_child(o)

func _boyut_degisti() -> void:
	# dar pencerede kamerayı biraz geri çek ki saha sığsın
	var b := get_viewport().get_visible_rect().size
	kamera.fov = 42.0 if b.x / maxf(b.y, 1.0) >= 1.6 else 48.0

## Topun modeli stadyuma ve takılı top ürününe göre değişir; fizik aynıdır.
func _top_sec() -> void:
	var desen := ["", "karpuz", "disko"].find(market.secili("top"))
	var t: Array = TOPLAR[clampi(saha.stad if saha != null and desen == 0 else 0, 0, TOPLAR.size() - 1)]
	(top_mesh.material_override as ShaderMaterial).set_shader_parameter("desen", desen)
	top_mesh.mesh = t[0]
	top_mesh.scale = Vector3.ONE * Mac.TOP_R
	(top_mesh.material_override as ShaderMaterial).set_shader_parameter("doku", t[1])

func _top_kur() -> void:
	top_dugum = Node3D.new()
	add_child(top_dugum)
	top_mesh = MeshInstance3D.new()
	var tm := ShaderMaterial.new()
	tm.shader = TOP_SHADER
	tm.next_pass = Saha.kontur_mat()
	top_mesh.material_override = tm
	top_dugum.add_child(top_mesh)
	_top_sec()
	# kor topun arkasında kalan kıvılcımlar
	top_iz = CPUParticles3D.new()
	top_iz.local_coords = false
	top_iz.amount = 26
	top_iz.lifetime = 0.45
	top_iz.emitting = false
	var kure := SphereMesh.new()
	kure.radius = 0.13
	kure.height = 0.26
	kure.radial_segments = 6
	kure.rings = 3
	var im := StandardMaterial3D.new()
	im.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	im.vertex_color_use_as_albedo = true
	kure.material = im
	top_iz.mesh = kure
	top_iz.gravity = Vector3(0, 1.5, 0)
	top_iz.direction = Vector3.UP
	top_iz.spread = 60.0
	top_iz.initial_velocity_min = 0.2
	top_iz.initial_velocity_max = 0.9
	var egri := Curve.new()
	egri.add_point(Vector2(0, 1))
	egri.add_point(Vector2(1, 0))
	top_iz.scale_amount_curve = egri
	top_iz.color = Palet.KOR
	top_dugum.add_child(top_iz)
	top_golge = MeshInstance3D.new()
	top_golge.mesh = _golge_mesh()
	var gm := ShaderMaterial.new()
	gm.shader = GOLGE_SHADER
	top_golge.material_override = gm
	add_child(top_golge)

func _golge_mesh() -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	q.orientation = PlaneMesh.FACE_Y
	return q

# ---------------- maç kurulumu ----------------

## ayni: yarıda kesilen maç baştan başlıyor; harcanmış ürünler geri istenmez.
func mac_baslat(yeni_mod: String, ayni := false) -> void:
	mod = yeni_mod
	_oynadi = false
	_gol_kareler.clear()   # önceki maçın gol tekrarı yeni maçta oynamasın
	_gol_ek = 0
	for g in gorseller:
		g.queue_free()
	gorseller.clear()
	for e in etiketler:
		e.queue_free()
	etiketler.clear()
	mac = Mac.new(_rng.randi())
	mac.sure_sinir = ayar["sure"]
	var no: int = ayar["stad"] if ayar["stad"] >= 0 else _stad_sira % Saha.STADLAR.size()
	if mod == "kupa":
		no = KUPA_STAD[clampi(int(kupa["tur"]), 0, 2)]
	elif mod != "demo" and ayar["stad"] < 0:
		_stad_sira += 1
		_kayit_yaz()
	if no != saha.stad or mod == "demo":
		saha.stad_ayarla(no)
	_top_sec()
	mac.zemin = Mac.ZEMINLER[no]
	if mod == "antrenman":
		mac.antrenman_kur()
	elif mod == "demo":
		mac.sure_sinir = 100000.0
	var z: int = ayar["zorluk"]
	if mod == "kupa":
		z = clampi(int(kupa["tur"]), 0, 2)
	yzler = [Yz.new(mac, 0, 1 if mod == "demo" else z, _rng.randi()), Yz.new(mac, 1, 1 if mod == "demo" else z, _rng.randi())]
	girdiler.clear()
	insan_takim.clear()
	match mod:
		"cpu", "antrenman", "kupa":
			_insan_ekle(1, 0)
		"iki_karsi":
			_insan_ekle(1, 0)
			_insan_ekle(2, 1)
		"iki_ayni":
			_insan_ekle(1, 0)
			_insan_ekle(2, 0)
	var golge_mat := ShaderMaterial.new()
	golge_mat.shader = GOLGE_SHADER
	golge_mat.set_shader_parameter("koyu", 0.35)
	var tk := [TAKIMLAR[ayar["takim"]], TAKIMLAR[(ayar["takim"] + 1) % TAKIMLAR.size()]]
	if mod == "demo":
		tk = [TAKIMLAR[0], TAKIMLAR[1]]
	elif mod == "kupa":
		tk[1] = TAKIMLAR[_kupa_rakip(int(kupa["tur"]))]
	_takviye_kur(ayni)
	if market.secili("forma") == "altin":
		tk[0] = tk[0].merged({"forma": Color("#eab020"), "sort": Color("#1f2b47"), "corap": Color("#eab020"), "kaleci": Color(0.6, 0.3, 0.85)}, true)
	for t in 2:
		arayuz.takim_adlari[t] = tk[t]["ad"]
		arayuz.takim_renk[t] = tk[t]["forma"] if tk[t]["forma"].v > 0.3 else tk[t]["corap"]
	arayuz.renkleri_yenile()
	var deriler := [Color(0.96, 0.8, 0.66), Color(0.78, 0.56, 0.4), Color(0.55, 0.38, 0.26), Color(0.92, 0.72, 0.55)]
	var saclar := [Color(0.15, 0.1, 0.06), Color(0.35, 0.22, 0.1), Color(0.9, 0.75, 0.4), Color(0.08, 0.07, 0.07)]
	for o in mac.oyuncular:
		var g := OyuncuGorsel.new()
		add_child(g)
		var r := {"deri": deriler[o.no % 4], "sac": saclar[(o.no * 3) % 4]}
		var takim: Dictionary = tk[o.takim]
		r["bas"] = market.secili("bas") if o.takim == 0 else ""
		if o.kaleci:
			r["forma"] = takim["kaleci"]
			r["sort"] = Color(0.12, 0.12, 0.14)
			r["corap"] = takim["kaleci"]
			r["eldiven"] = Color(0.95, 0.95, 0.95)
		else:
			r["forma"] = takim["forma"]
			r["sort"] = takim["sort"]
			r["corap"] = takim["corap"]
		g.kur(r, _golge_mesh(), golge_mat)
		g.visible = o.aktif
		gorseller.append(g)
	for i in girdiler.size():
		var e := Label3D.new()
		e.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		e.text = "SEN" if girdiler.size() == 1 else "%dP" % (i + 1)
		e.font_size = 56
		e.pixel_size = 0.011 if arayuz.parmak else 0.007      # telefonda okunmuyordu
		e.outline_size = 12
		e.no_depth_test = true
		e.modulate = INSAN_RENK[i]
		add_child(e)
		etiketler.append(e)
	_birikim = 0.0
	_kayit_halka.clear()
	_tekrar.clear()
	_antrenman = {"sut": 0, "gol": 0}
	_hiz_olcek = 1.0
	arayuz.tekrar_isaret.visible = false
	if mod == "demo":
		ses.macta = false
		arayuz.oyun_hud(false)
	else:
		ses.macta = true
		arayuz.oyun_hud(true)
		arayuz.ipucu.text = _ipucu_metni()
		var cantadan := ", ".join(_maclik.map(func(id: String) -> String: return tr(market.urun(id)["ad"])))
		if no > 0 or cantadan != "":
			arayuz.olay(Saha.STADLAR[no]["ad"], Saha.STADLAR[no]["not"] if cantadan == "" else "Bu maçta: %s" % cantadan, Palet.KREM, 1.8)
		elif girdiler.size() == 1 and mod != "antrenman":
			arayuz.olay(tk[0]["ad"], "senin takımın: sağdaki kaleye gol at", arayuz.takim_renk[0].lightened(0.35), 1.8)
		ses.kalabalik_baslat()
	_insanlari_sec(true)

func _insan_ekle(no: int, takim: int) -> void:
	var g := Girdi.new(no)
	girdiler.append(g)
	insan_takim.append(takim)
	girdiler[0].tek = girdiler.size() == 1

func _ipucu_metni() -> String:
	if girdiler.size() == 1:
		return "Pas %s · Şut %s (basılı tut) · Ara pası %s · Aşırt %s · Koş %s · Rakipte topken: %s müdahale, %s oyuncu değiştir · Esc duraklat" % [
			Girdi.tus_adi(1, "pas"), Girdi.tus_adi(1, "sut"), Girdi.tus_adi(1, "ara"), Girdi.tus_adi(1, "asirt"), Girdi.tus_adi(1, "kos"),
			Girdi.tus_adi(1, "sut"), Girdi.tus_adi(1, "pas")]
	return "1P: WASD, pas/şut/ara/aşırt %s %s %s %s   ·   2P: oklar, %s %s %s %s   ·   Esc duraklat" % [
		Girdi.tus_adi(1, "pas"), Girdi.tus_adi(1, "sut"), Girdi.tus_adi(1, "ara"), Girdi.tus_adi(1, "asirt"),
		Girdi.tus_adi(2, "pas", false), Girdi.tus_adi(2, "sut", false), Girdi.tus_adi(2, "ara", false), Girdi.tus_adi(2, "asirt", false)]

## Her insanın kontrol edeceği oyuncuyu seçer (top kendi takımındaysa topu olan, değilse topa en yakın).
func _insanlari_sec(zorla: bool = false) -> void:
	for i in girdiler.size():
		var g: Girdi = girdiler[i]
		var t: int = insan_takim[i]
		var diger := []
		for j in girdiler.size():
			if j != i and insan_takim[j] == t and girdiler[j].oyuncu >= 0:
				diger.append(girdiler[j].oyuncu)
		var sahip: int = mac.top.sahip
		var yeni := g.oyuncu
		if sahip >= 0 and mac.oyuncular[sahip].takim == t and not mac.oyuncular[sahip].kaleci:
			if not (sahip in diger):
				yeni = sahip
		elif zorla or g.oyuncu < 0 or _zaman - g.son_degisim > 0.8:
			var haric: int = diger[0] if diger.size() > 0 else -1
			var en: int = yzler[t].en_iyi_kovalayan(haric)
			if en >= 0:
				yeni = en
		if yeni != g.oyuncu and yeni >= 0:
			g.oyuncu = yeni
			g.sarj = -1.0

func _degistir(i: int) -> void:
	var g: Girdi = girdiler[i]
	var t: int = insan_takim[i]
	# topa en yakın ikinci adama geç
	var en := -1
	var en_d := INF
	for o in mac.oyuncular:
		if o.takim != t or o.kaleci or o.no == g.oyuncu or not o.aktif:
			continue
		var dolu := false
		for j in girdiler.size():
			if j != i and girdiler[j].oyuncu == o.no:
				dolu = true
		if dolu:
			continue
		var d: float = o.konum.distance_to(mac.top_yer())
		if d < en_d:
			en_d = d
			en = o.no
	if en >= 0:
		g.oyuncu = en
		g.son_degisim = _zaman
		ses.cal("tik", -10.0)

# ---------------- market ----------------

func _market_kur() -> void:
	market = preload("res://scripts/oyun/market.gd").new()
	market.urunler = Urunler.LISTE
	market.depo = _depo
	market.para_adi = "jeton"
	market.esikler = Urunler.ESIK
	market.puan = func() -> int: return int(_depo.get("puan", 0))
	market.basari = func(id: String) -> bool: return Urunler.basari(id, kayit, kupa)
	market.para_yolu = "Jeton maçlardan ve golden gelir; zor rakip daha çok verir."
	market.puan_yolu = "Galibiyet 20-30, beraberlik 10, yenilgi 6, her gol 2, kupa 50 puan. Seviye yükseldikçe yeni ürün açılır."
	market.kaydet = _kayit_yaz
	market.yazi = arayuz.yazi_tipi
	market.renk = {"zemin": Color("#131b2e"), "kart": Color("#1f2b47"), "kenar": Palet.LACIVERT_ACIK.lightened(0.12), "yazi": Palet.KREM,
		"soluk": Palet.SOLUK, "vurgu": Palet.VURGU, "uyari": Color("#ff9a86")}
	market.ses = func(ad: String) -> void: ses.cal({"al": "zip", "olmaz": "duvar", "tus": "tik"}[ad], -6.0)
	market.simge = Urunler.ciz
	market.kapaninca = func() -> void:
		if durum == "menu":
			if _gorunus != _gorunus_oku():
				mac_baslat("demo")      # vitrin maçı yeni görünüşle oynansın
			_ana_menu()
		else:
			arayuz.menu_ac()
	add_child(market)

## Başarısı tamamlanmış efsane ürünlerin adları.
func _efsaneler() -> Array:
	return Urunler.LISTE.filter(func(u: Dictionary) -> bool: return u.get("kd", "") == "e" and Urunler.basari(u["id"], kayit, kupa)).map(func(u: Dictionary) -> String: return u["ad"])

func _gorunus_oku() -> Array:
	return ["top", "bas", "forma"].map(func(g: String) -> String: return market.secili(g))

## Ürünler yalnız bilgisayara karşı ve antrenmanda işler; karşılıklı maçta iki taraf eşittir.
func _takviye_kur(ayni: bool) -> void:
	_gorunus = _gorunus_oku()
	if not ayni:
		_maclik = []
		if mod in ["cpu", "kupa", "iki_ayni"]:
			for id: String in Urunler.MACLIK:
				if (id != "avans" or mod != "kupa") and market.kullan(id, 1) > 0:
					_maclik.append(id)
			if not _maclik.is_empty():
				_kayit_yaz()
	if mod in ["cpu", "kupa", "iki_ayni", "antrenman"]:
		mac.takviye[0] = Urunler.takviye(market.adet, _maclik)
	if "avans" in _maclik:
		mac.skor[0] = 1

## Gol kutlaması ürünleri. yon: golün olduğu kale (+1 ya da -1).
func _kutlama(yon: float) -> void:
	match market.secili("kutlama"):
		"konfeti":
			for z: float in [-5.0, 0.0, 5.0]:
				_patlat(Vector3(yon * (Mac.SAHA_X - 3.0), 4.2, z), [Palet.VURGU, Palet.MERCAN, Palet.KREM, Color("#5fd07a"), Color("#6fb6ff")], 70, 2.6, Vector3(0, -3.2, 0), 80.0, Vector2(1.5, 4.5), 0.26)
		"fiskiye":
			for i in 4:
				get_tree().create_timer(i * 0.35, false).timeout.connect(func() -> void:
					for z: float in [-1.0, 1.0]:
						_patlat(Vector3(yon * (Mac.SAHA_X - 0.3), 0.3, z * (Mac.KALE_Z + 0.4)), [Palet.VURGU, Palet.KOR, Palet.KREM], 34, 0.95, Vector3(0, -11.0, 0), 16.0, Vector2(7.5, 11.0), 0.17))

func _patlat(yer: Vector3, renkler: Array, adet: int, omur: float, cekim: Vector3, acilma: float, hiz: Vector2, boy: float) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(boy, boy)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	q.material = m
	p.mesh = q
	p.amount = adet
	p.lifetime = omur
	p.one_shot = true
	p.explosiveness = 0.85
	p.direction = Vector3.UP
	p.spread = acilma
	p.gravity = cekim
	p.initial_velocity_min = hiz.x
	p.initial_velocity_max = hiz.y
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -220.0
	p.angular_velocity_max = 220.0
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = range(renkler.size()).map(func(i: int) -> float: return float(i) / renkler.size())
	g.colors = renkler
	p.color_initial_ramp = g
	add_child(p)
	p.position = yer
	p.emitting = true
	p.finished.connect(p.queue_free)

# ---------------- ana döngü ----------------

func _process(delta: float) -> void:
	_zaman += delta
	if arayuz.parmak != ortak.dokunma and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):      # basılan düğme parmağın altında yenilenmesin
		arayuz.parmak_sec(ortak.dokunma)
	if durum == "sahne":            # oyuncuları ve kamerayı ara sahne oynatır
		return
	if durum == "duraklat":
		_gorselleri_guncelle(0.0)
		return
	if durum == "mac" or durum == "menu" or durum == "sonuc":
		if _tekrar.size() > 0:
			_tekrar_oynat(delta)
		else:
			_birikim += delta * _hiz_olcek
			var n := 0
			while _birikim >= Mac.DT and n < 4:
				_birikim -= Mac.DT
				_adim()
				n += 1
			if n == 4:
				_birikim = 0.0
			_gorselleri_guncelle(delta)
	_hiz_olcek = move_toward(_hiz_olcek, 1.0, delta * 1.2)
	_kamera(delta)
	if mod != "demo":
		arayuz.zincir_goster(mac.zincir_takim, mac.zincir)
		arayuz.skor_guncelle(mac.skor, mac.sure, mac.sure_sinir, mac.altin_gol, mod)
		if mod == "antrenman":
			arayuz.antrenman_yazi.text = "Şut %d   ·   Gol %d" % [_antrenman["sut"], _antrenman["gol"]]
	for i in 2:
		var deger := -1.0
		if durum == "mac" and i < girdiler.size() and girdiler[i].sarj >= 0.0:
			deger = clampf(0.25 + girdiler[i].sarj / 0.9 * 0.75, 0.0, 1.0)
		arayuz.guc_goster(i, deger)

func _adim() -> void:
	var komutlar := {}
	var insan_no := [[], []]
	if durum == "mac":
		_oto_secim_sayac -= Mac.DT
		if _oto_secim_sayac <= 0.0:
			_oto_secim_sayac = 0.12
			_insanlari_sec()
		for i in girdiler.size():
			var g: Girdi = girdiler[i]
			if g.oyuncu < 0:
				continue
			var k: Mac.Komut
			if oto_beyin.is_valid():
				k = oto_beyin.call(i, g.oyuncu)
			elif oto_girdi.has(i):
				k = oto_girdi[i]
			else:
				k = g.komut(mac, Mac.DT)
			# Yardımdan önce bakılır: _pas_karsila oyuncuyu kendiliğinden koşturur, o oynamak sayılmaz.
			_oynadi = _oynadi or k.hareket.length() > 0.1 or k.pas or k.sut_guc > 0.0
			_pas_karsila(insan_takim[i], g.oyuncu, k)
			if k.degistir:
				_degistir(i)
				k = Mac.Komut.new()
			komutlar[g.oyuncu] = k
			insan_no[insan_takim[i]].append(g.oyuncu)
	for t in 2:
		komutlar.merge(yzler[t].komutlar(Mac.DT, insan_no[t]))
	mac.adim(komutlar)
	_kaydet_kare()
	for ol in mac.olaylar:
		_olay(ol)

## Takımın pası havadayken oyuncu yön vermiyorsa alıcı topa kendisi koşar (pas boşa gitmesin); yön verilirse karışmaz.
func _pas_karsila(takim: int, no: int, k: Mac.Komut) -> void:
	if mac.top.sahip >= 0 or k.hareket.length() > 0.2 or not mac.pas_yolda(takim):
		return
	var o = mac.oyuncular[no]
	yzler[takim]._git(o, k, yzler[takim].yetisme(o)[1], 0.4)
	k.kos = true

func _olay(ol: Dictionary) -> void:
	olay_oldu.emit(ol)
	var tur: String = ol["tur"]
	var demo := mod == "demo"
	var db := -12.0 if demo else 0.0
	match tur:
		"pas", "ara":
			ses.cal("pas", db - 4.0)
			var h: int = ol["hedef"]
			if h >= 0 and not demo and _insan_takimi(mac.oyuncular[ol["oyuncu"]].takim):
				pas_balonu.visible = true
				pas_balonu.set_meta("hedef", h)
				pas_balonu.set_meta("sure", 0.9)
				pas_balonu.text = "ARA PASI!" if tur == "ara" else "PAS!"
		"sut", "vole", "rovesata":
			ses.cal("vurus", db + 2.0)
			_kam_sarsinti = 0.35 if ol.get("kor", false) else 0.15
			if ol.get("kor", false):
				ses.cal("duvar", db, 0.6)
			if tur == "rovesata" and not demo:
				arayuz.olay("RÖVEŞATA!", "", Color(1, 0.85, 0.3), 0.6)
			if mod == "antrenman":
				_antrenman["sut"] += 1
		"asirt":
			ses.cal("pas", db, 0.8)
			if mod == "antrenman" and ol["sut"]:
				_antrenman["sut"] += 1
		"zincir":
			ses.cal("tik", db - 6.0, 1.0 + 0.25 * int(ol["n"]))
			if not demo and _insan_takimi(ol["takim"]):
				if int(ol["n"]) >= Mac.ZINCIR_KOR:
					ses.cal("oh", db - 4.0, 1.2)
					arayuz.olay("KOR TOP!", "şimdi vur: kaleci tutamaz", Palet.KOR, 0.7)
				else:
					pas_balonu.visible = true
					pas_balonu.set_meta("hedef", ol["oyuncu"])
					pas_balonu.set_meta("sure", 0.8)
					pas_balonu.text = "ZİNCİR %d" % int(ol["n"])
		"kontrol":
			ses.cal("zip", db - 10.0, 1.3)
		"duvar":
			if ol["guc"] > 4.0:
				ses.cal("duvar", db - 6.0 + minf(ol["guc"], 12.0) * 0.4)
		"direk":
			ses.cal("direk", db)
			ses.cal("oh", db - 4.0)
			if not demo:
				arayuz.olay("DİREK!", "", Color(0.85, 0.9, 1.0), 0.6)
				_kam_sarsinti = 0.3
		"zip":
			ses.cal("zip", db - 8.0)
		"kayma":
			ses.cal("kayma", db - 4.0)
		"dusus":
			ses.cal("duvar", db - 6.0, 0.7)
		"tutus":
			if ol["kurtaris"]:
				ses.cal("oh", db - 2.0)
				if not demo:
					arayuz.olay("KURTARIŞ!", "", Color(0.7, 1.0, 0.7), 0.6)
		"celme":
			ses.cal("vurus", db - 4.0, 1.3)
			ses.cal("oh", db - 2.0)
			if not demo:
				arayuz.olay("KURTARIŞ!", "", Color(0.7, 1.0, 0.7), 0.6)
		"duduk":
			ses.cal("duduk", db - 4.0)
		"uzatma":
			ses.cal("duduk", db)
			market.kullan("uzatma")
			_kayit_yaz()
			arayuz.olay("+30 SANİYE", "uzatma levhası kalktı", Palet.VURGU, 1.5)
		"altin_gol":
			ses.cal("duduk", db)
			if not demo:
				arayuz.olay("ALTIN GOL", "ilk atan kazanır", Color(1, 0.82, 0.25), 1.5)
		"gol":
			_gol(ol)
		"bitis":
			ses.cal("duduk_son", db)
			if not demo:
				_mac_sonu()

func _insan_takimi(t: int) -> bool:
	return t in insan_takim

func _gol(ol: Dictionary) -> void:
	var demo := mod == "demo"
	ses.cal("ag", -12.0 if demo else -2.0)
	ses.cal("gol", -14.0 if demo else 0.0)
	ses.kalabalik_hedef = -4.0
	saha.coskun = 1.0
	saha.ag_salla(1 if mac.top.konum.x > 0.0 else 0, 1.0)
	_kam_sarsinti = 0.5
	if demo:
		return
	var t: int = ol["takim"]
	if t == 0 or mod == "iki_karsi":
		_kutlama(signf(mac.top.konum.x))
	var o: int = ol["oyuncu"]
	var alt := ""
	if o >= 0:
		var oyuncu = mac.oyuncular[o]
		if ol["kendi_kalesine"]:
			alt = "kendi kalesine"
		else:
			var kim := ""
			for i in girdiler.size():
				if girdiler[i].oyuncu == o:
					kim = "  (SEN)" if girdiler.size() == 1 else "  (%dP)" % (i + 1)
			alt = "%s · %d numara%s" % [arayuz.takim_adlari[t], oyuncu.forma_no, kim]
	if mod == "antrenman":
		_antrenman["gol"] += 1
		arayuz.olay("GOL!", alt, Color(1, 0.85, 0.25), 0.8)
		mac.durum_sure = 1.6
		return
	arayuz.olay("ALTIN GOL!" if mac.altin_gol else ("KOR GOL!" if ol.get("kor", false) else "GOL!"), alt, arayuz.takim_renk[t].lightened(0.35), 1.2)
	# kutlama + ağır çekim tekrar: gol durumunu uzat, kısa beklemeden sonra tekrarı başlat
	_hiz_olcek = 0.3
	mac.durum_sure = 1.6
	_gol_kareler = _kayit_halka.duplicate()
	_gol_ek = 40
	_gol_sayac = 1.3
	var tw := create_tween()
	tw.tween_interval(1.3)
	tw.tween_callback(_tekrar_baslat)

# ---------------- tekrar ----------------

func _kaydet_kare() -> void:
	var kare := {"top": mac.top.konum, "donus": mac.top.donus, "isi": _isi_hedef(), "o": []}
	for o in mac.oyuncular:
		kare["o"].append([o.konum, o.yon, o.hiz, o.durum, o.durum_sure, o.kosu_faz, o.vurus_anim, o.vurus_tur, o.atlayis_yon])
	_kayit_halka.append(kare)
	if _kayit_halka.size() > TEKRAR_KARE:
		_kayit_halka.pop_front()
	if _gol_ek > 0:
		_gol_kareler.append(kare)
		_gol_ek -= 1

func _tekrar_baslat() -> void:
	if durum != "mac" or _gol_kareler.is_empty():
		return
	_tekrar = _gol_kareler.duplicate()
	_gol_kareler.clear()
	for g in gorseller:
		g.secili_yap(null)
	for e in etiketler:
		e.visible = false
	pas_balonu.visible = false
	_tekrar_i = 0.0
	arayuz.tekrar_isaret.visible = true

func _tekrar_oynat(delta: float) -> void:
	_tekrar_i += delta / Mac.DT * (0.45 if _tekrar_i > _tekrar.size() - 110 else 1.0)      # yalnız golün kendisi ağır çekim
	var atla := false
	if durum == "mac":
		for i in girdiler.size():
			for e in ["pas", "sut"]:
				if Input.is_action_just_pressed("p%d_%s" % [i + 1, e]):
					atla = true
	if int(_tekrar_i) >= _tekrar.size() - 1 or atla:
		_tekrar.clear()
		arayuz.tekrar_isaret.visible = false
		mac.durum_sure = minf(mac.durum_sure, 0.0)
		return
	var kare: Dictionary = _tekrar[int(_tekrar_i)]
	for i in mac.oyuncular.size():
		var v: Array = kare["o"][i]
		var sahte := Mac.Oyuncu.new()
		sahte.konum = v[0]
		sahte.yon = v[1]
		sahte.hiz = v[2]
		sahte.durum = v[3]
		sahte.durum_sure = v[4]
		sahte.kosu_faz = v[5]
		sahte.vurus_anim = v[6]
		sahte.vurus_tur = v[7]
		sahte.atlayis_yon = v[8]
		gorseller[i].guncelle(sahte, delta, _zaman)
	_isi_goster(kare["isi"], delta)
	_top_goster(kare["top"], kare["donus"], delta)

# ---------------- görseller ve kamera ----------------

func _gorselleri_guncelle(delta: float) -> void:
	for i in mac.oyuncular.size():
		var o = mac.oyuncular[i]
		if not o.aktif:
			continue
		var kutla: bool = mac.durum in ["gol", "bitti"] and o.takim == (mac.son_gol_takim if mac.durum == "gol" else (0 if mac.skor[0] > mac.skor[1] else (1 if mac.skor[1] > mac.skor[0] else -1)))
		gorseller[i].guncelle(o, delta, _zaman, kutla)
		var renk = null
		for j in girdiler.size():
			if girdiler[j].oyuncu == o.no and durum != "menu":
				renk = INSAN_RENK[j]
		gorseller[i].secili_yap(renk)
	for j in etiketler.size():
		var no: int = girdiler[j].oyuncu
		etiketler[j].visible = no >= 0 and _tekrar.is_empty()
		if no >= 0:
			var p: Vector2 = mac.oyuncular[no].konum
			etiketler[j].position = Vector3(p.x, 2.65, p.y)
	if pas_balonu.visible:
		var s: float = pas_balonu.get_meta("sure") - delta
		pas_balonu.set_meta("sure", s)
		var h: int = pas_balonu.get_meta("hedef")
		var p2: Vector2 = mac.oyuncular[h].konum
		pas_balonu.position = Vector3(p2.x, 2.5, p2.y)
		pas_balonu.visible = s > 0.0
	_isi_goster(_isi_hedef(), delta)
	_top_goster(mac.top.konum, mac.top.donus, delta)

func _isi_hedef() -> float:
	if mac.kor_sut:
		return 1.0
	return [0.0, 0.3, 0.55, 1.0][mini(mac.zincir, 3)]

func _isi_goster(hedef: float, delta: float) -> void:
	_isi = move_toward(_isi, hedef, delta * 4.0)
	(top_mesh.material_override as ShaderMaterial).set_shader_parameter("isi", _isi)
	top_iz.emitting = _isi > 0.8

var _top_basis := Basis()
var _onceki_top := Vector3.ZERO

func _top_goster(p: Vector3, _donus: float, _delta: float) -> void:
	var fark := p - _onceki_top
	var yatay := Vector3(fark.x, 0, fark.z)
	if yatay.length() > 1e-4 and yatay.length() < 2.0:
		var eksen := Vector3.UP.cross(yatay.normalized())
		_top_basis = Basis(eksen, yatay.length() / Mac.TOP_R) * _top_basis
		_top_basis = _top_basis.orthonormalized()
	_onceki_top = p
	top_dugum.position = p
	top_mesh.basis = _top_basis.scaled(Vector3.ONE * Mac.TOP_R)
	var yuk := clampf((p.y - Mac.TOP_R) / 4.0, 0.0, 1.0)
	top_golge.position = Vector3(p.x, 0.025, p.z)
	top_golge.scale = Vector3.ONE * (0.7 + yuk * 0.6)
	(top_golge.material_override as ShaderMaterial).set_shader_parameter("koyu", 0.5 * (1.0 - yuk * 0.6))

func _kamera(delta: float) -> void:
	var top: Vector3 = top_dugum.position
	var hedef := Vector3(clampf(top.x, -13.5, 13.5), 0.0, clampf(top.z * 0.45, -3.5, 3.5))
	var konum_ofset := Vector3(0, 17.0, 19.5)
	if durum == "menu":
		hedef = Vector3(clampf(top.x, -10.0, 10.0), 0.0, 0.0)
		konum_ofset = Vector3(0, 13.0, 21.0)
	if _tekrar.size() > 0:
		hedef = Vector3(top.x, 0.5, top.z)
		konum_ofset = Vector3(-signf(top.x) * 5.0, 5.0, 9.0)
	elif mac.durum == "gol" and mod != "antrenman":
		hedef = Vector3(top.x * 0.85, 0.5, top.z * 0.6)
		konum_ofset = Vector3(-signf(top.x) * 3.0, 8.0, 11.0)
	_kam_hedef = _kam_hedef.lerp(hedef, minf(1.0, delta * 3.0))
	var istenen := _kam_hedef + konum_ofset
	kamera.position = kamera.position.lerp(istenen, minf(1.0, delta * 3.0))
	kamera.look_at(_kam_hedef + Vector3(0, 0.5, 0))
	if _kam_sarsinti > 0.0:
		_kam_sarsinti = maxf(_kam_sarsinti - delta, 0.0)
		kamera.position += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * _kam_sarsinti * 0.25

## Oyun sonunda paylaşılacak cümle.
func _paylas_metni() -> String:
	return "Cep Ligi'nde maç bitti: %s %d – %d %s. Rövanşa var mısın?" % [arayuz.takim_adlari[0], mac.skor[0], mac.skor[1], arayuz.takim_adlari[1]] if durum == "sonuc" and not market.acik else ""

## Telefonda ekranda görünecek tuşlar.
func _dokun_duzen() -> Array:
	if durum != "mac":
		return []
	var savun: bool = _tekrar.is_empty() and not insan_takim.is_empty() and Girdi.rakipte(mac, insan_takim[0])      # aynı düğme, topsuzken başka iş; tekrarda "Şut ya da Pas: geç" yazıyor
	return [{"ad": "Kay" if savun else "Şut", "tus": KEY_K}, {"ad": "Değiştir" if savun else "Pas", "tus": KEY_J}, {"ad": "Ara pas", "tus": KEY_L}, {"ad": "Aşırt", "tus": KEY_I}]

# ---------------- menüler ----------------

func _unhandled_input(e: InputEvent) -> void:
	if market.acik:
		return
	if e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START):
		if durum == "mac":
			_duraklat()
		elif durum == "duraklat":
			_devam()
		elif (durum == "menu" and _menu_ekran != "ana") or (durum == "sonuc" and arayuz.menu.visible):
			_ana_menu()
		get_viewport().set_input_as_handled()

func _ana_menu() -> void:
	durum = "menu"
	_menu_ekran = "ana"
	if mod != "demo":
		mac_baslat("demo")
	var z: String = ["kolay", "orta", "zor"][ayar["zorluk"]]
	var k: Array = kayit[z]
	var secenekler: Array = [
		["Bilgisayara Karşı", "cpu"],
		["Cep Kupası  ·  " + _kupa_ozet(), "kupa"],
		["İki Kişi: Karşı Karşıya", "iki_karsi"],
		["İki Kişi: Aynı Takımda", "iki_ayni"],
		["Antrenman", "antrenman"],
		["Market  ·  %d jeton" % market.para(), "market"],
		["Ayarlar", "ayarlar"],
		["Kontroller", "kontroller"],
		["Hikâye", "hikaye"],
	]
	if OS.has_feature("android"):  # iki kişi klavye ister; çıkış geri tuşunda
		secenekler = secenekler.filter(func(x: Array) -> bool: return not str(x[1]).begins_with("iki_"))
	elif not OS.has_feature("web"):  # tarayıcıda sekme oyunun içinden kapatılamaz
		secenekler.append(["Çıkış", "cikis"])
	arayuz.menu_goster("CEP LİGİ", "kafesli sahada 4'e 4 · %s zorlukta %d galibiyet, %d beraberlik, %d mağlubiyet" % [z, k[0], k[1], k[2]], secenekler)

func _ayarlar_menu() -> void:
	_menu_ekran = "ayarlar"
	var z: String = ["Kolay", "Orta", "Zor"][ayar["zorluk"]]
	arayuz.menu_goster("AYARLAR", "Her maç sıradaki stadyumda oynanır" if ayar["stad"] < 0 else Saha.STADLAR[ayar["stad"]]["not"], [
		["Takımın: " + TAKIMLAR[ayar["takim"]]["ad"] + "   (rakip: " + TAKIMLAR[(ayar["takim"] + 1) % TAKIMLAR.size()]["ad"] + ")", "a_takim"],
		["Zorluk: " + z, "a_zorluk"],
		["Maç süresi: %d dakika" % int(ayar["sure"] / 60.0) if int(ayar["sure"]) % 60 == 0 else "Maç süresi: %.1f dakika" % (ayar["sure"] / 60.0), "a_sure"],
		["Stadyum: " + ("Sırayla" if ayar["stad"] < 0 else Saha.STADLAR[ayar["stad"]]["ad"]), "a_stad"],
		["Saat: " + ("Gece (ışıklar açık)" if ayar["gece"] else "Gündüz"), "a_gece"],
		["Ses: " + ("Açık" if ayar["ses"] else "Kapalı"), "a_ses"],
		["Müzik: " + ("Açık" if ayar["muzik"] else "Kapalı"), "a_muzik"],
		["Geri", "geri"],
	])

func _menu_secim(ad: String) -> void:
	ses.cal("tik", -6.0)
	match ad:
		"kupa":
			_kupa_menu()
		"cpu", "iki_karsi", "iki_ayni", "antrenman", "kupa_bas":
			if ad == "kupa_bas":
				ad = "kupa"
			var basla := func() -> void:
				arayuz.menu_gizle()
				mac_baslat(ad)
				durum = "mac"
				if ad == "kupa" and int(kupa["tur"]) == 2 and not sahnesiz and ara.ilk("final"):
					sahneler.final_mac(func() -> void: pass)
			if ad in ["cpu", "kupa"] and not sahnesiz and ara.ilk("giris"):
				sahneler.giris(basla)
			else:
				basla.call()
		"hikaye":
			sahneler.giris(func() -> void:
				mod = ""              # vitrin maçı yeniden kurulsun
				_ana_menu())
		"market":
			arayuz.menu_gizle()
			market.ac()
		"ayarlar":
			_ayarlar_menu()
		"kontroller":
			_menu_ekran = "kontroller"
			arayuz.menu_goster("KONTROLLER", "", [[arayuz.kontrol_metni(), ""], ["Geri", "geri"]])
		"geri":
			_ana_menu()
		"cikis":
			get_tree().quit()
		"a_takim":
			ayar["takim"] = (ayar["takim"] + 1) % TAKIMLAR.size()
			_kayit_yaz()
			_ayarlar_menu()
		"a_zorluk":
			ayar["zorluk"] = (ayar["zorluk"] + 1) % 3
			_kayit_yaz()
			_ayarlar_menu()
		"a_sure":
			var secenek := [90.0, 150.0, 240.0]
			var i := secenek.find(ayar["sure"])
			ayar["sure"] = secenek[(i + 1) % secenek.size()]
			_kayit_yaz()
			_ayarlar_menu()
		"a_stad":
			ayar["stad"] = ayar["stad"] + 1 if ayar["stad"] + 1 < Saha.STADLAR.size() else -1
			_kayit_yaz()
			if mod == "demo":
				mac_baslat("demo")
			_ayarlar_menu()
		"a_gece":
			ayar["gece"] = not ayar["gece"]
			saha.gece_ayarla(ayar["gece"])
			_kayit_yaz()
			_ayarlar_menu()
		"a_ses":
			ayar["ses"] = not ayar["ses"]
			ses.acik = ayar["ses"]
			_kayit_yaz()
			_ayarlar_menu()
		"a_muzik":
			ayar["muzik"] = not ayar["muzik"]
			ses.muzik_acik = ayar["muzik"]
			_kayit_yaz()
			_ayarlar_menu()
		"devam":
			_devam()
		"kolaylas":           # yenilgi ekranından bir kademe kolayda yeni maç
			ayar["zorluk"] = maxi(0, int(ayar["zorluk"]) - 1)
			_kayit_yaz()
			arayuz.menu_gizle()
			mac_baslat(mod)
			durum = "mac"
		"yeniden", "rovans":
			arayuz.menu_gizle()
			mac_baslat(mod, ad == "yeniden")
			durum = "mac"
		"menu":
			_ana_menu()

func _duraklat() -> void:
	durum = "duraklat"
	arayuz.menu_goster("DURAKLATILDI", "%s %d – %d %s" % [arayuz.takim_adlari[0], mac.skor[0], mac.skor[1], arayuz.takim_adlari[1]], [
		["Devam", "devam"], ["Yeniden Başla", "yeniden"], ["Ana Menü", "menu"]])

func _devam() -> void:
	arayuz.menu_gizle()
	durum = "mac"

func _mac_sonu() -> void:
	durum = "sonuc"
	var eski_efsane := _efsaneler()
	var s: Array = mac.skor
	var ist: Dictionary = mac.istatistik
	var baslik := "BERABERE"
	var sonuc := 1
	if s[0] > s[1]:
		baslik = "%s KAZANDI" % arayuz.takim_adlari[0]
		sonuc = 0
	elif s[1] > s[0]:
		baslik = "%s KAZANDI" % arayuz.takim_adlari[1]
		sonuc = 2
	if mod == "cpu" or mod == "iki_ayni":
		var anahtar: String = ["kolay", "orta", "zor"][ayar["zorluk"]]
		kayit[anahtar][sonuc] += 1
	elif mod == "iki_karsi":
		kayit["iki"][sonuc] += 1
	var dugmeler := [["Rövanş", "rovans"], ["Ana Menü", "menu"]]
	var alt := "maç sonu"
	var rakip_z: int = int(kupa["tur"]) if mod == "kupa" else int(ayar["zorluk"])
	var kupa_alindi := mod == "kupa" and sonuc == 0 and int(kupa["tur"]) >= 2
	if mod == "kupa":
		var tur: int = kupa["tur"]
		if sonuc == 0:
			kupa["en_iyi"] = maxi(int(kupa["en_iyi"]), tur + 1)
			if tur >= 2:
				kupa["tur"] = 0
				kupa["hak"] = true
				kupa["kazanilan"] = int(kupa["kazanilan"]) + 1
				baslik = "KUPA SENİN!"
				alt = "%s Cep Kupası'nı kazandı · toplam %d kupa" % [arayuz.takim_adlari[0], kupa["kazanilan"]]
				dugmeler = [["Yeni Kupaya Başla", "kupa"], ["Ana Menü", "menu"]]
			else:
				kupa["tur"] = tur + 1
				baslik = "%s GEÇİLDİ" % KUPA_TURLAR[tur].to_upper()
				alt = "sıradaki: %s · %s" % [KUPA_TURLAR[tur + 1], TAKIMLAR[_kupa_rakip(tur + 1)]["ad"]]
				dugmeler = [["Sıradaki Tur", "kupa"], ["Ana Menü", "menu"]]
		elif tur > 0 and kupa["hak"]:
			kupa["hak"] = false
			baslik = "BİR ŞANS DAHA"
			alt = "%s: %s kazandı · bu kupada bir kez turu yeniden oynayabilirsin" % [KUPA_TURLAR[tur], arayuz.takim_adlari[1]]
			dugmeler = [["Turu Yeniden Oyna", "kupa"], ["Ana Menü", "menu"]]
		elif market.kullan("bilet") > 0:
			baslik = "BİR ŞANS DAHA"
			alt = "%s: %s kazandı · ek tur biletin kullanıldı, turu yeniden oyna" % [KUPA_TURLAR[tur], arayuz.takim_adlari[1]]
			dugmeler = [["Turu Yeniden Oyna", "kupa"], ["Ana Menü", "menu"]]
		else:
			kupa["tur"] = 0
			kupa["hak"] = true
			baslik = "KUPADAN ELENDİN"
			alt = "%s: %s kazandı · kupa baştan başlar" % [KUPA_TURLAR[tur], arayuz.takim_adlari[1]]
			dugmeler = [["Kupaya Baştan Başla", "kupa"], ["Ana Menü", "menu"]]
	var eski_puan: int = market.puan.call()
	var kazanc := Urunler.kazanc(mod, sonuc, rakip_z, s[0] - (1 if "avans" in _maclik else 0), kupa_alindi) if _oynadi else [0, 0]
	market.para_ekle(kazanc[0])
	_depo["puan"] = eski_puan + int(kazanc[1])
	_kayit_yaz()
	arayuz.ipucu.visible = false   # paylaş düğmesi aynı yerde
	var top_sure: float = maxf(ist["topa_sahip"][0] + ist["topa_sahip"][1], 0.01)
	var satirlar := [
		["%d – %d" % [s[0], s[1]], ""],
		["Şut:  %d – %d     İsabetli:  %d – %d" % [ist["sut"][0], ist["sut"][1], ist["isabet"][0], ist["isabet"][1]], ""],
		["Pas (isabetli/toplam):  %d/%d – %d/%d     Kor şut:  %d – %d" % [ist["pas_ok"][0], ist["pas"][0], ist["pas_ok"][1], ist["pas"][1], ist["kor_sut"][0], ist["kor_sut"][1]], ""],
		["Topa sahip olma:  %%%d – %%%d     Kurtarış:  %d – %d" % [int(round(ist["topa_sahip"][0] / top_sure * 100.0)), int(round(ist["topa_sahip"][1] / top_sure * 100.0)), ist["kurtaris"][0], ist["kurtaris"][1]], ""],
	]
	satirlar.append(["+%d jeton (toplam %d)     Seviye %d, +%d puan" % [kazanc[0], market.para(), market.sev(), kazanc[1]], ""])
	var acilan: Array = (_efsaneler().filter(func(a: String) -> bool: return a not in eski_efsane) + market.acilanlar(eski_puan, market.puan.call())).slice(0, 3).map(func(a: String) -> String: return tr(a))
	if not acilan.is_empty():
		satirlar.append(["Markette açıldı: %s" % ", ".join(acilan), ""])
	if sonuc == 2 and mod != "iki_karsi":
		satirlar.append([_hedef(), ""])
		if mod != "kupa" and rakip_z > 0:
			dugmeler.insert(1, [["Kolay'da Dene", "Orta'da Dene"][rakip_z - 1], "kolaylas"])
	dugmeler.insert(dugmeler.size() - 1, ["Market", "market"])
	satirlar.append_array(dugmeler)
	var t := create_tween()
	t.tween_interval(1.2)
	t.tween_callback(func():
		var goster := func() -> void:
			durum = "sonuc"
			mac.durum = "bitti"   # ara sahne maçı "oyun"a çevirir; maç ikinci kez bitmesin
			arayuz.menu_goster(baslik, alt, satirlar)
		var tek := mod in ["cpu", "kupa"] and not sahnesiz
		if tek and baslik == "KUPA SENİN!":
			sahneler.zafer(true, goster)
		elif tek and sonuc == 0 and ara.ilk("galibiyet"):
			sahneler.zafer(false, goster)
		elif tek and sonuc == 2 and ara.ilk("yenilgi"):
			sahneler.yenilgi(goster)
		else:
			goster.call())

## Yenilgi ekranındaki sıradaki hedef: seviyesi açılmış ürünlerden jetonu en yakın olanı.
func _hedef() -> String:
	var ad := ""
	var eksik := 0
	for u: Dictionary in market.urunler:
		var e: String = market.engel(u)
		if e == "":
			return "Markette jetonun yetiyor: %s" % tr(u["ad"])
		var n: int = market.fiyat(u) - market.para()
		if e == "para" and (ad == "" or n < eksik):
			ad = u["ad"]
			eksik = n
	return "Sıradaki hedef: %s, %d jeton kaldı" % [tr(ad), eksik] if ad != "" else "Seviye atla, markette yeni ürün açılsın"

# ---------------- Cep Kupası ----------------

func _kupa_rakip(tur: int) -> int:
	return (int(ayar["takim"]) + 1 + tur) % TAKIMLAR.size()

func _kupa_ozet() -> String:
	if int(kupa["tur"]) > 0:
		return "%s sırada" % KUPA_TURLAR[kupa["tur"]].to_lower()
	if int(kupa["kazanilan"]) > 0:
		return "%d kupa kazandın" % kupa["kazanilan"]
	return "3 tur, zorluk artar"

func _kupa_menu() -> void:
	_menu_ekran = "kupa"
	var tur: int = kupa["tur"]
	var satirlar := []
	for i in 3:
		var isaret := "+" if i < tur else ("»" if i == tur else "·")   # web yazı tipinde ✓ ve ▶ yok
		satirlar.append(["%s  %s  ·  %s  (%s)" % [isaret, KUPA_TURLAR[i], TAKIMLAR[_kupa_rakip(i)]["ad"], ["kolay", "orta", "zor"][i]], ""])
	satirlar.append([KUPA_HIKAYE[tur] + ("" if kupa["hak"] else "  (yeniden oynama hakkı kullanıldı)"), ""])
	satirlar.append(["Maça Çık: " + KUPA_TURLAR[tur], "kupa_bas"])
	satirlar.append(["Geri", "geri"])
	var en_iyi: int = kupa["en_iyi"]
	var alt := "takımın %s · kazanılan kupa %d · en iyi: %s" % [TAKIMLAR[ayar["takim"]]["ad"], kupa["kazanilan"],
		"—" if en_iyi == 0 else ("kupa" if en_iyi >= 3 else KUPA_TURLAR[en_iyi].to_lower())]
	arayuz.menu_goster("CEP KUPASI", alt, satirlar)

# ---------------- kayıt ----------------

func _kayit_yukle() -> void:
	if not FileAccess.file_exists(kayit_yolu):
		return
	var f := FileAccess.open(kayit_yolu, FileAccess.READ)
	if f == null:
		return
	var j := JSON.new()
	if j.parse(f.get_as_text()) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return
	var d: Dictionary = j.data
	if typeof(d.get("ayar")) == TYPE_DICTIONARY:
		var a: Dictionary = d["ayar"]
		if typeof(a.get("zorluk")) in [TYPE_INT, TYPE_FLOAT]:
			ayar["zorluk"] = clampi(int(a["zorluk"]), 0, 2)
		if typeof(a.get("sure")) in [TYPE_INT, TYPE_FLOAT] and float(a["sure"]) in [90.0, 150.0, 240.0]:
			ayar["sure"] = float(a["sure"])
		if typeof(a.get("stad")) in [TYPE_INT, TYPE_FLOAT]:
			ayar["stad"] = clampi(int(a["stad"]), -1, Saha.STADLAR.size() - 1)
		if typeof(d.get("stad_sira")) in [TYPE_INT, TYPE_FLOAT]:
			_stad_sira = maxi(0, int(d["stad_sira"]))
		if typeof(a.get("gece")) == TYPE_BOOL:
			ayar["gece"] = a["gece"]
		if typeof(a.get("ses")) == TYPE_BOOL:
			ayar["ses"] = a["ses"]
		if typeof(a.get("muzik")) == TYPE_BOOL:
			ayar["muzik"] = a["muzik"]
		if typeof(a.get("takim")) in [TYPE_INT, TYPE_FLOAT]:
			ayar["takim"] = clampi(int(a["takim"]), 0, TAKIMLAR.size() - 1)
	if typeof(d.get("kayit")) == TYPE_DICTIONARY:
		for k in kayit:
			var v = d["kayit"].get(k)
			if typeof(v) == TYPE_ARRAY and v.size() == 3:
				var tamam := true
				for x in v:
					if not typeof(x) in [TYPE_INT, TYPE_FLOAT]:
						tamam = false
				if tamam:
					kayit[k] = [int(v[0]), int(v[1]), int(v[2])]
	if typeof(d.get("kupa")) == TYPE_DICTIONARY:
		var kp: Dictionary = d["kupa"]
		if typeof(kp.get("tur")) in [TYPE_INT, TYPE_FLOAT]:
			kupa["tur"] = clampi(int(kp["tur"]), 0, 2)
		if typeof(kp.get("kazanilan")) in [TYPE_INT, TYPE_FLOAT]:
			kupa["kazanilan"] = maxi(int(kp["kazanilan"]), 0)
		if typeof(kp.get("en_iyi")) in [TYPE_INT, TYPE_FLOAT]:
			kupa["en_iyi"] = clampi(int(kp["en_iyi"]), 0, 3)
		if typeof(kp.get("hak")) == TYPE_BOOL:
			kupa["hak"] = kp["hak"]
	if typeof(d.get("market")) == TYPE_DICTIONARY:
		_depo.merge(d["market"], true)
	if not _depo.has("puan"):
		_depo["puan"] = Urunler.eski_puan(kayit, kupa)   # marketten önceki maçlar da sayılır

func _kayit_yaz() -> void:
	var f := FileAccess.open(kayit_yolu, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"ayar": ayar, "kayit": kayit, "kupa": kupa, "stad_sira": _stad_sira, "market": _depo}))
