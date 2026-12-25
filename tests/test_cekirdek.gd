extends SceneTree
## Pencere açmadan çekirdek denetimleri: top fiziği, gol, pas, şut, kaleci, yapay zekâ maçları.
## godot --headless --path . --script res://tests/test_cekirdek.gd [-- test_maclar test_zor_kolay]   (adlar verilirse yalnız onlar; ayrı süreçlerde yan yana koşabilir)

const Mac = preload("res://scripts/sim/mac.gd")
const Yz = preload("res://scripts/sim/yz.gd")

var gecen := 0
var kalan := 0
var _bitti := false

func _process(_d: float) -> bool:
	if _bitti:
		return true
	_bitti = true
	var secili := OS.get_cmdline_user_args()
	for f in ["test_top", "test_gol", "test_pas", "test_sut", "test_kaleci", "test_santra", "test_zincir", "test_takviye", "test_market", "test_stadyumlar", "test_parmak_menu", "test_girdi", "test_maclar", "test_zor_kolay"]:
		if not secili.is_empty() and not f in secili:
			continue
		print("# ", f)
		call(f)
	print("SONUC: %d gecti, %d kaldi" % [gecen, kalan])
	quit(0 if kalan == 0 else 1)
	return true

func bekle(kosul: bool, ad: String, ayrinti: String = "") -> void:
	if kosul:
		gecen += 1
	else:
		kalan += 1
		print("  KALDI: ", ad, "  ", ayrinti)

func _bos_mac() -> Mac:
	var m := Mac.new(3)
	m.durum = "oyun"
	m.sure_sinir = 0.0
	for o in m.oyuncular:
		o.konum = Vector2(0, -11 + o.no * 0.9)   # kenarda, oyunu etkilemesin
	return m

func _kos(m: Mac, sn: float) -> void:
	for i in int(sn / Mac.DT):
		m.adim({})

func test_top() -> void:
	var m := _bos_mac()
	for o in m.oyuncular:
		o.konum = Vector2(-15, 11)
	m.top.konum = Vector3(-10, Mac.TOP_R, 0)
	m.top.hiz = Vector3(10, 0, 0)
	_kos(m, 6.0)
	var x := m.top.konum.x + 10.0
	bekle(m.top.hiz.length() < 0.01, "yerdeki top durur", str(m.top.hiz))
	bekle(x > 8.0 and x < 25.0, "10 m/s top makul mesafe gider", "%.1f m" % x)
	# yerden sekme her seferinde azalır
	m.top.konum = Vector3(0, 3.0, 0)
	m.top.hiz = Vector3.ZERO
	var tepe := []
	var once_y := 3.0
	var cikiyor := false
	for i in 400:
		m.adim({})
		var y := m.top.konum.y
		if cikiyor and y < once_y:
			tepe.append(once_y)
		cikiyor = y > once_y
		once_y = y
	bekle(tepe.size() >= 2 and tepe[1] < tepe[0] and tepe[0] < 3.0, "sekmeler azalır", str(tepe))
	bekle(m.top.konum.y <= Mac.TOP_R + 0.001 and absf(m.top.hiz.y) < 0.01, "top yerde durulur")
	# yan duvar sekmesi
	m.top.konum = Vector3(0, Mac.TOP_R, 10)
	m.top.hiz = Vector3(0, 0, 12)
	_kos(m, 0.5)
	bekle(m.top.hiz.z < 0.0 and absf(m.top.konum.z) <= Mac.SAHA_Z, "yan duvardan seker", str(m.top.konum))
	# kale yanındaki arka duvar
	m.top.konum = Vector3(17, Mac.TOP_R, 6)
	m.top.hiz = Vector3(12, 0, 0)
	_kos(m, 0.6)
	bekle(m.top.hiz.x < 0.0 and m.skor == [0, 0], "kale dışındaki arka duvardan seker", str(m.top.konum))
	# direk
	m.top.konum = Vector3(15, 0.6, Mac.KALE_Z)
	m.top.hiz = Vector3(15, 2.0, 0)
	m.top.hiz.y = 0.0
	m.top.konum.y = Mac.TOP_R
	_kos(m, 0.5)
	bekle(m.skor == [0, 0] and m.top.konum.x < Mac.SAHA_X, "direğe çarpan top içeri girmez ya da döner", str(m.top.konum))
	# yer hızı hesabı
	for d in [5.0, 12.0, 20.0]:
		var v := Mac.yer_hizi_bul(d, 5.0)
		m.top.konum = Vector3(-15, Mac.TOP_R, -5)
		m.top.hiz = Vector3(v, 0, 0)
		var hiz_varis := -1.0
		for i in 600:
			m.adim({})
			if m.top.konum.x >= -15.0 + d and hiz_varis < 0.0:
				hiz_varis = m.top.hiz.x
		bekle(absf(hiz_varis - 5.0) < 0.6, "yer_hizi_bul %.0f m" % d, "varis hizi %.2f" % hiz_varis)

func test_gol() -> void:
	var m := _bos_mac()
	m.top.konum = Vector3(14, Mac.TOP_R, 0)
	m.top.hiz = Vector3(18, 0, 0.5)
	var gol := false
	for i in 120:
		m.adim({})
		for ol in m.olaylar:
			if ol["tur"] == "gol":
				gol = true
	bekle(gol and m.skor == [1, 0], "+x kalesine giren top takım 0'a gol", str(m.skor))
	bekle(m.top.konum.x <= Mac.SAHA_X + Mac.KALE_DERIN, "top ağda kalır", str(m.top.konum))
	m = _bos_mac()
	m.top.konum = Vector3(-14, Mac.TOP_R, 1)
	m.top.hiz = Vector3(-20, 0, 0)
	_kos(m, 1.0)
	bekle(m.skor == [0, 1], "-x kalesine giren top takım 1'e gol", str(m.skor))
	m = _bos_mac()
	m.top.konum = Vector3(14, 3.5, 0)
	m.top.hiz = Vector3(20, 0.5, 0)
	_kos(m, 1.0)
	bekle(m.skor == [0, 0], "üst direk üstünden geçen gol değil", str(m.top.konum))
	m = _bos_mac()
	m.top.konum = Vector3(14, Mac.TOP_R, 4.0)
	m.top.hiz = Vector3(20, 0, 0)
	_kos(m, 1.0)
	bekle(m.skor == [0, 0], "kale yanından giden gol değil")

func test_pas() -> void:
	var m := _bos_mac()
	var a: Mac.Oyuncu = m.oyuncular[1]
	var b: Mac.Oyuncu = m.oyuncular[2]
	a.konum = Vector2(-5, 0)
	b.konum = Vector2(5, 3)
	m.topu_ver(a)
	var k := Mac.Komut.new()
	k.pas = true
	k.nisan = Vector2(1, 0.3)
	m.adim({a.no: k})
	var aldi := -1.0
	for i in 240:
		m.adim({})
		if m.top.sahip == b.no:
			aldi = i * Mac.DT
			break
	bekle(aldi > 0.0 and aldi < 2.0, "boş sahada pas arkadaşa ulaşır", "sure %.2f" % aldi)
	bekle(m.istatistik["pas_ok"][0] == 1, "isabetli pas sayılır")
	# ara pası koşu yoluna atılır
	m = _bos_mac()
	a = m.oyuncular[1]
	b = m.oyuncular[3]
	a.konum = Vector2(-5, 0)
	b.konum = Vector2(2, -4)
	m.topu_ver(a)
	var h := m.pas_hedefi(a, Vector2(1, 0), true)
	bekle(h["hedef"] != null and h["nokta"].x > b.konum.x + 2.0, "ara pası oyuncunun önüne", str(h["nokta"]))
	# rakip araya girerse pas puanı düşer
	var r: Mac.Oyuncu = m.oyuncular[5]
	var once: float = m.pas_hedefi(a, Vector2(1, -0.5), false)["puan"]
	r.konum = a.konum.lerp(b.konum, 0.5)
	var sonra: float = 0.0
	var h2 := m.pas_hedefi(a, Vector2(1, -0.5), false)
	if h2["hedef"] == b:
		sonra = h2["puan"]
	bekle(h2["hedef"] != b or sonra < once - 0.3, "kapalı pas yolu cezalanır", "%.2f -> %.2f" % [once, sonra])

func test_sut() -> void:
	# boş kaleye 10 m'den 40 şut: çoğu girmeli; 16 m tam güç daha dağınık
	var oran := []
	for ayar in [[10.0, 0.6], [16.0, 1.0]]:
		var gol := 0
		for i in 40:
			var m := Mac.new(100 + i)
			m.durum = "oyun"
			m.sure_sinir = 0.0
			for o in m.oyuncular:
				o.konum = Vector2(-18, -11 + o.no * 0.5)
			var a: Mac.Oyuncu = m.oyuncular[3]
			a.konum = Vector2(Mac.SAHA_X - ayar[0], [-3.0, 0.0, 3.0][i % 3])
			a.yon = Vector2.RIGHT
			m.topu_ver(a)
			var k := Mac.Komut.new()
			k.sut_guc = ayar[1]
			m.adim({a.no: k})
			_kos(m, 2.0)
			if m.skor[0] == 1:
				gol += 1
		oran.append(gol / 40.0)
	bekle(oran[0] > 0.7, "boş kaleye 10 m şutların çoğu gol", str(oran))
	bekle(oran[1] < oran[0] + 0.01 and oran[1] > 0.3, "uzak tam güç şut daha az isabetli", str(oran))

func test_kaleci() -> void:
	# kalecinin üstüne gelen orta hızlı şutu tutar
	var m := Mac.new(5)
	m.durum = "oyun"
	m.sure_sinir = 0.0
	var k1: Mac.Oyuncu = m.kaleci_of(1)
	for o in m.oyuncular:
		if o != k1:
			o.konum = Vector2(-18, -11 + o.no * 0.5)
	k1.konum = Vector2(Mac.SAHA_X - 1.0, 0)
	m.top.konum = Vector3(8, Mac.TOP_R, 0)
	m.top.hiz = Vector3(16, 0, 0)
	m.top.son_dokunan = 3
	_kos(m, 1.5)
	bekle(m.skor == [0, 0] and m.istatistik["kurtaris"][1] == 1, "kaleci düz şutu tutar", str(m.skor))
	# yapay zekâ kalecisi köşeye giden şutların bir kısmını kurtarır
	var kurtaris := 0
	var kacan := 0
	var n := 40
	for i in n:
		m = Mac.new(200 + i)
		m.durum = "oyun"
		m.sure_sinir = 0.0
		var yz := Yz.new(m, 1, 2, 300 + i)
		var kal: Mac.Oyuncu = m.kaleci_of(1)
		for o in m.oyuncular:
			if o != kal:
				o.konum = Vector2(-18, -11 + o.no * 0.5)
		kal.konum = Vector2(Mac.SAHA_X - 1.5, 0)
		var a: Mac.Oyuncu = m.oyuncular[3]
		a.konum = Vector2(Mac.SAHA_X - 11.0, [-4.0, 0.0, 4.0][i % 3])
		m.topu_ver(a)
		var komut := Mac.Komut.new()
		komut.sut_guc = 0.75
		komut.nisan = Vector2(0, 1 if i % 2 == 0 else -1)
		m.adim({a.no: komut})
		for j in 120:
			m.adim(yz.komutlar(Mac.DT))
		if m.skor[0] == 0:
			kurtaris += 1
		if m.istatistik["kurtaris"][1] == 0 and m.skor[0] == 0:
			kacan += 1
	print("  kaleci testi: %d/%d gol olmadi, %d tanesi kaleciye ugramadan disari" % [kurtaris, n, kacan])
	kurtaris -= kacan
	var o_ := float(kurtaris) / maxf(n - kacan, 1)
	bekle(o_ > 0.2 and o_ < 0.85, "zor kaleci 11 m köşe şutlarının bir kısmını kurtarır (ne hepsi ne hiçbiri)", "%.2f" % o_)

func test_santra() -> void:
	var m := Mac.new(1)
	m.santra_kur(1)
	var cakisma := false
	for a in m.oyuncular:
		for b in m.oyuncular:
			if a.no < b.no and a.konum.distance_to(b.konum) < Mac.OYUNCU_R * 2.0:
				cakisma = true
		if a.takim == 0 and a.konum.x > 0.01 or a.takim == 1 and a.konum.x < -0.6:
			cakisma = true
	bekle(not cakisma, "santrada herkes kendi yarısında, çakışma yok")
	_kos(m, 2.0)
	bekle(m.durum == "oyun" and m.sahip_takim() == 1, "santrayı yapan takım topla başlar")
	# aynı tohum aynı maç
	var s1 := _yz_mac(42, 1, 1, 60.0)
	var s2 := _yz_mac(42, 1, 1, 60.0)
	bekle(s1["iz"] == s2["iz"], "aynı tohum aynı sonuç (belirlenimci)")

## Takım 0'ın saha oyuncuları (1, 2, 3) üçgende; rakipler uzakta.
func _zincir_mac() -> Mac:
	var m := _bos_mac()
	for o in m.oyuncular:
		if o.takim == 1:
			o.konum = Vector2(-18, -11 + (o.no - 4) * 1.0)
	m.oyuncular[1].konum = Vector2(0, -4)
	m.oyuncular[2].konum = Vector2(8, 0)
	m.oyuncular[3].konum = Vector2(0, 5)
	m.topu_ver(m.oyuncular[1])
	return m

func _pas_ver(m: Mac, hedef: int) -> void:
	var o = m.oyuncular[m.top.sahip]
	m.pas_at(o, (m.oyuncular[hedef].konum - o.konum).normalized(), false)
	for i in 180:
		m.adim({})
		if m.top.sahip == hedef:
			return

func test_zincir() -> void:
	var m := _zincir_mac()
	bekle(m.zincir == 0, "zincir sıfırdan başlar")
	_pas_ver(m, 2)
	bekle(m.zincir == 1 and m.zincir_takim == 0, "isabetli pas zinciri başlatır", str(m.zincir))
	_pas_ver(m, 3)
	_pas_ver(m, 1)
	bekle(m.zincir == Mac.ZINCIR_KOR, "üç pas topu kor yapar", str(m.zincir))
	# kor şut aynı tohumda düz şuttan serttir ve zinciri harcar
	var o = m.oyuncular[1]
	m.sut(o, 0.6, Vector2.ZERO)
	var kor_hiz := Vector2(m.top.hiz.x, m.top.hiz.z).length()
	bekle(m.kor_sut and m.zincir == 0 and m.istatistik["kor_sut"][0] == 1, "kor şut zinciri harcar")
	var d := _zincir_mac()
	d.sut(d.oyuncular[1], 0.6, Vector2.ZERO)
	var duz_hiz := Vector2(d.top.hiz.x, d.top.hiz.z).length()
	bekle(not d.kor_sut and kor_hiz > duz_hiz * 1.1, "kor şut daha sert", "%.1f / %.1f" % [kor_hiz, duz_hiz])
	# rakip kapınca zincir biter
	m = _zincir_mac()
	_pas_ver(m, 2)
	m._sahiplen(m.oyuncular[5])
	bekle(m.zincir == 0 and m.zincir_takim == 1, "rakip kapınca zincir biter")
	# kısa pas sayılmaz
	m = _zincir_mac()
	m.oyuncular[2].konum = Vector2(2.6, -4)
	_pas_ver(m, 2)
	bekle(m.zincir == 0 and m.istatistik["pas_ok"][0] == 1, "kısa pas zinciri uzatmaz")
	# pas gelmezse soğur
	m = _zincir_mac()
	_pas_ver(m, 2)
	_kos(m, Mac.ZINCIR_SURE + 0.5)
	bekle(m.zincir == 0, "beklenirse top soğur", str(m.zincir))
	# kaleci kor şutu tutamaz, çeler
	m = _zincir_mac()
	var k = m.kaleci_of(1)
	k.konum = Vector2(19, 0)
	m.kor_sut = true
	m.top.sahip = -1
	m.top.son_dokunan = 1
	m.top.konum = Vector3(17, 0.8, 0)
	m.top.hiz = Vector3(18, 1.0, 0)
	var ne := ""
	for i in 20:
		m.adim({})
		for ol in m.olaylar:
			if ol["tur"] in ["tutus", "celme"] and ne == "":
				ne = ol["tur"]
	bekle(ne == "celme", "kaleci kor şutu tutamaz, çeler", ne)

## Market ürünlerinin maça etkisi; takviyesiz maç eskisiyle aynı kalır.
func test_takviye() -> void:
	var yol := []
	for g: Dictionary in [{}, {"kos": 1.11}]:
		var m := _bos_mac()
		m.takviye[0] = g
		var k := Mac.Komut.new()
		k.hareket = Vector2.RIGHT
		k.kos = true
		m.oyuncular[1].konum = Vector2(-15, 5)
		for i in 120:
			m.adim({1: k})
		yol.append(m.oyuncular[1].konum.x + 15.0)
	bekle(yol[1] > yol[0] * 1.08 and yol[1] < yol[0] * 1.14, "krampon ve limonata koşuyu hızlandırır", str(yol))
	var hiz := []
	for g: Dictionary in [{}, {"sut": 1.12}]:
		var m := _zincir_mac()
		m.takviye[0] = g
		m.sut(m.oyuncular[1], 0.6, Vector2.ZERO)
		hiz.append(Vector2(m.top.hiz.x, m.top.hiz.z).length())
	bekle(absf(hiz[1] / hiz[0] - 1.12) < 0.01, "şut idmanı şutu sertleştirir", str(hiz))
	var f := _zincir_mac()
	f.takviye[0] = {"fitil": true, "mangal": true}
	_pas_ver(f, 2)
	bekle(f.zincir == 2, "kor fitili ilk pasta iki kademe ısıtır", str(f.zincir))
	_pas_ver(f, 3)
	bekle(f.zincir == Mac.ZINCIR_KOR, "iki pas topu kor yapar", str(f.zincir))
	_kos(f, Mac.ZINCIR_SURE + 0.5)
	bekle(f.zincir == Mac.ZINCIR_KOR, "mangal kömürü zinciri sıcak tutar", str(f.zincir))
	# uzatma levhası: geride biten maça bir kez 30 saniye
	var u := _bos_mac()
	u.takviye[0] = {"uzatma": 30.0}
	u.sure_sinir = 1.0
	u.skor = [0, 1]
	_kos(u, 2.0)
	bekle(u.durum == "oyun" and u.sure_sinir == 31.0 and not u.takviye[0].has("uzatma"), "gerideyken süre uzar", u.durum)
	_kos(u, 32.0)
	bekle(u.durum == "bitti", "uzatma bir kez işler", u.durum)
	var o := _bos_mac()
	o.takviye[0] = {"uzatma": 30.0}
	o.sure_sinir = 1.0
	o.skor = [1, 0]
	_kos(o, 2.0)
	bekle(o.durum == "bitti" and o.takviye[0].has("uzatma"), "öndeyken levha harcanmaz", o.durum)

func test_market() -> void:
	var U = load("res://scripts/oyun/urunler.gd")
	var m = load("res://scripts/oyun/market.gd").new()
	m.urunler = U.LISTE
	m.esikler = U.ESIK
	m.depo = {"para": 30, "puan": 0}
	m.puan = func() -> int: return int(m.depo["puan"])
	var gor := {}
	for u: Dictionary in U.LISTE:
		gor[u["id"]] = true
		var s: Array = u["sev"] if u["sev"] is Array else [u["sev"]]
		bekle(s.max() <= U.ESIK.size() + 1 and u["sinir"] >= 1 and (not u["fiyat"] is Array or u["fiyat"].size() == u["sinir"]), "ürün geçerli", u["id"])
	bekle(gor.size() == U.LISTE.size(), "ürün adları tek")
	bekle(not m.al("sut") and m.engel(m.urun("sut")) == "sev" and m.para() == 30, "para yetse de seviye kilidi durdurur")
	bekle(m.al("limonata") and m.al("limonata") and not m.al("limonata") and m.para() == 20, "alım sınırı iki limonata", str(m.para()))
	bekle(m.kullan("limonata", 1) == 1 and m.adet("limonata") == 1, "maç başına bir limonata harcanır")
	bekle(m.al("krampon") and not m.al("krampon") and m.engel(m.urun("krampon")) == "sev", "ikinci kademe daha yüksek seviye ister")
	var g: Dictionary = U.takviye(m.adet, ["limonata"])
	bekle(absf(g["kos"] - 1.07) < 0.001 and not g.has("fitil") and not g.has("uzatma"), "takviye alınanlardan hesaplanır", str(g))
	# efsane ürün parayla değil başarıyla açılır
	var kyt := {"kolay": [0, 0, 0], "orta": [0, 0, 0], "zor": [0, 0, 0], "iki": [0, 0, 0]}
	var kp := {"kazanilan": 0}
	m.basari = func(id: String) -> bool: return U.basari(id, kyt, kp)
	bekle(m.engel(m.urun("disko")) == "kosul" and not m.al("disko") and not m.al("tac"), "efsane ürün parayla alınmaz")
	kyt["zor"][0] = 1
	bekle(m.al("disko") and m.secili("top") == "disko" and m.para() == 6 and not m.al("tac"), "zor rakibi yenince disko topu parasız gelir")
	kp["kazanilan"] = 1
	bekle(m.al("tac"), "kupayı kazanınca taç gelir")
	bekle(U.LISTE.all(func(u: Dictionary) -> bool: return m.KD.has(u.get("kd", "")) and (u.get("kd", "") == "e") == u.has("kosul") and u.has("kd") == u.get("ozel", false)), "kademeler geçerli")
	# kayıt JSON'dan ondalıklı döner
	m.depo = JSON.parse_string(JSON.stringify(m.depo))
	bekle(m.adet("krampon") == 1 and m.para() == 6 and m.sev() == 1, "market kaydı geri yüklenir", str(m.depo))
	bekle(U.kazanc("cpu", 0, 2, 9, false) == [18, 40] and U.kazanc("kupa", 0, 2, 2, true) == [30, 84] and U.kazanc("iki_karsi", 0, 1, 5, false) == [3, 6], "maç kazancı", str(U.kazanc("cpu", 0, 2, 9, false)))
	bekle(U.eski_puan({"kolay": [1, 0, 0], "orta": [2, 1, 1], "zor": [0, 0, 0], "iki": [1, 0, 0]}, {"kazanilan": 1}) == 192, "eski maçlar seviyeye sayılır")
	m.free()

## takviye: takım 0'ın market güçleri.
func _yz_mac(tohum: int, z0: int, z1: int, sn: float, stad: int = 0, takviye: Dictionary = {}) -> Dictionary:
	var m := Mac.new(tohum)
	m.takviye[0] = takviye.duplicate()
	m.zemin = Mac.ZEMINLER[stad]
	m.sure_sinir = sn
	var y0 := Yz.new(m, 0, z0, tohum)
	var y1 := Yz.new(m, 1, z1, tohum + 1)
	var takili := 0.0
	var en_takili := 0.0
	var disari := 0
	var nan := false
	var iz := 0.0
	var adim := 0
	while m.durum != "bitti" and adim < int((sn + 240.0) / Mac.DT):
		var k := y0.komutlar(Mac.DT)
		k.merge(y1.komutlar(Mac.DT))
		m.adim(k)
		adim += 1
		var p := m.top.konum
		if is_nan(p.x) or is_nan(p.y) or is_nan(p.z):
			nan = true
			break
		if absf(p.z) > Mac.SAHA_Z + 0.01 or absf(p.x) > Mac.SAHA_X + Mac.KALE_DERIN + 0.01 or p.y < 0.0:
			disari += 1
		if m.durum == "oyun" and m.top.sahip < 0 and m.top.hiz.length() < 0.3:
			takili += Mac.DT
			en_takili = maxf(en_takili, takili)
		else:
			takili = 0.0
		iz += p.x * 0.001
	return {"altin": m.altin_gol, "skor": m.skor, "ist": m.istatistik, "takili": en_takili, "disari": disari, "nan": nan, "iz": snappedf(iz, 0.0001), "sure": m.sure, "durum": m.durum}

## Her stadyum zemininde maç akar: gol olur, top takılmaz, dışarı kaçmaz.
func test_stadyumlar() -> void:
	for s in Mac.ZEMINLER.size():
		var gol := 0
		var takili := 0.0
		var disari := 0
		var sut := 0
		for i in 8:
			var r := _yz_mac(500 + i, 1, 1, 150.0, s)
			gol += r["skor"][0] + r["skor"][1]
			sut += r["ist"]["sut"][0] + r["ist"]["sut"][1]
			takili = maxf(takili, r["takili"])
			disari += r["disari"]
		print("  stadyum %d: %.1f gol/mac, %.1f sut/mac, en uzun takilma %.1f sn" % [s, gol / 8.0, sut / 8.0, takili])
		bekle(gol >= 8 and gol <= 64 and takili < 6.0 and disari == 0, "stadyum %d" % s, "gol %d takili %.1f disari %d" % [gol, takili, disari])

func test_maclar() -> void:
	var t0 := Time.get_ticks_msec()
	var toplam_gol := 0
	var gol_say := []
	var en_takili := 0.0
	var disari := 0
	var nan := false
	var biten := 0
	var sut := [0, 0]
	var pas := [0, 0]
	var pas_ok := [0, 0]
	var n := 12
	var gol_t := [0, 0]
	var kurt := [0, 0]
	var kor := [0, 0]
	for i in n:
		var r := _yz_mac(1000 + i, 1, 1, 150.0)
		toplam_gol += r["skor"][0] + r["skor"][1]
		gol_say.append(("%d-%d" % r["skor"]) + ("*" if r["altin"] else ""))
		en_takili = maxf(en_takili, r["takili"])
		disari += r["disari"]
		nan = nan or r["nan"]
		if r["durum"] == "bitti":
			biten += 1
		for t in 2:
			gol_t[t] += r["skor"][t]
			kurt[t] += r["ist"]["kurtaris"][t]
			kor[0] += r["ist"]["kor_sut"][t]
			kor[1] += r["ist"]["kor_gol"][t]
			sut[t] += r["ist"]["sut"][t]
			pas[t] += r["ist"]["pas"][t]
			pas_ok[t] += r["ist"]["pas_ok"][t]
	var ms := Time.get_ticks_msec() - t0
	print("  orta-orta %d mac: %s  gol/mac %.1f  sut %s pas %s isabetli %s  en uzun durgun top %.1f sn  (%d ms)  takim gol %s kurtaris %s" % [n, gol_say, float(toplam_gol) / n, sut, pas, pas_ok, en_takili, ms, gol_t, kurt])
	print("  kor sut/gol: ", kor)
	bekle(kor[0] * 2 >= n, "yapay zekâ en az iki maçta bir kor şut çeker", str(kor))
	bekle(kor[1] * 2 <= toplam_gol, "kor goller bütün gollerin yarısını geçmez", "%d/%d" % [kor[1], toplam_gol])
	bekle(not nan, "NaN yok")
	bekle(disari == 0, "top sahadan çıkmaz", str(disari))
	bekle(biten == n, "her maç biter (süre + altın gol)", "%d/%d" % [biten, n])
	var ort := float(toplam_gol) / n
	bekle(ort > 2.0 and ort < 12.0, "maç başına gol makul (2-12)", "%.1f" % ort)
	bekle(en_takili < 4.0, "top 4 sn'den uzun sahipsiz durmaz", "%.1f" % en_takili)
	bekle(pas[0] + pas[1] > n * 20, "takımlar pas yapıyor", str(pas))
	bekle(float(pas_ok[0] + pas_ok[1]) / maxf(pas[0] + pas[1], 1) > 0.45, "pasların yarıya yakını isabetli", "%d/%d" % [pas_ok[0] + pas_ok[1], pas[0] + pas[1]])

## Zorluk farkı: zor, kolayı yenmeli.
func test_zor_kolay() -> void:
	var zor_gol := 0
	var kolay_gol := 0
	for i in 8:
		var r := _yz_mac(2000 + i, 2, 0, 150.0)
		zor_gol += r["skor"][0]
		kolay_gol += r["skor"][1]
	print("  zor-kolay 8 mac: zor %d gol, kolay %d gol" % [zor_gol, kolay_gol])
	bekle(zor_gol > kolay_gol * 1.5, "zor yapay zekâ kolayı açık farkla yener", "%d-%d" % [zor_gol, kolay_gol])

## Şut tuşu yalnız top rakipteyken ve yakınken kaydırır; top bizdeyken ya da yoldayken bekler, gelince vurur.
func test_girdi() -> void:
	var Girdi = load("res://scripts/oyun/girdi.gd")
	Girdi.eylemleri_kur()
	var m := _bos_mac()
	var g = Girdi.new(1)
	g.oyuncu = 3
	var o = m.oyuncular[3]
	o.konum = Vector2(8, 0)
	m.top.konum = Vector3(10, Mac.TOP_R, 0)
	m.top.sahip = 5
	Input.action_press("p1_sut")
	bekle(g.komut(m, Mac.DT).mudahale, "top yakın rakipteyken kayar")
	m.oyuncular[5].konum = Vector2(18, 0)
	m.top.konum = Vector3(18, Mac.TOP_R, 0)
	bekle(not g.komut(m, Mac.DT).mudahale, "top uzaktayken yere yatmaz")
	m.top.sahip = -1
	m.top.son_dokunan = 2
	m.top.konum = Vector3(10, Mac.TOP_R, 0)
	bekle(not g.komut(m, Mac.DT).mudahale and g.erken > 0.0, "kendi pasımız yoldayken kaymaz, şutu bekletir")
	m.top.sahip = 3
	bekle(g.komut(m, Mac.DT).sut_guc > 0.0, "bekleyen şut top gelince çekilir")
	g.erken = 0.5
	o.konum = Vector2(-8, 0)
	bekle(g.komut(m, Mac.DT).sut_guc == 0.0, "kendi yarısında bekleyen şut çekilmez")
	Input.action_release("p1_sut")

func test_parmak_menu() -> void:
	var a = preload("res://scripts/oyun/arayuz.gd").new()
	root.add_child(a)
	var sec := [["Metin", ""], ["Takım", "t"], ["Zorluk", "z"], ["Süre", "s"], ["Geri", "geri"]]
	a.menu_goster("AYARLAR", "", sec)
	for p: bool in [false, true, false]:
		a.parmak_sec(p)
		var d: Array = a._menu_kutu.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return not b.is_queued_for_deletion() and not b.get_parent().is_queued_for_deletion())
		var boy: float = d.map(func(b: Button) -> float: return b.custom_minimum_size.y).min()
		var yan: int = d.filter(func(b: Button) -> bool: return b.get_parent() is HBoxContainer).size()
		bekle(d.size() == 4 and a.menu.visible and (boy >= 70.0) == p and yan == (2 if p else 0), "menü, parmak %s" % p, "düğme %d, boy %d, yan yana %d" % [d.size(), boy, yan])
	a.menu_gizle()
	a.parmak_sec(true)
	bekle(not a.menu.visible, "gizli menü düzen değişince açılmaz")
	a.free()
