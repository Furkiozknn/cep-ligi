extends Node
## Değerlendirme: sekiz oyuncu profilini gerçek oyun ekranlarında oynatır (menü seçimi, insan oyuncunun komutları).
## İnsanın kararlarını profil ayarlı bir "beyin" verir; tepki süresi, isabet, sabır ve tercihleri profile göre değişir.
## godot --path . -- --profil=siradan,acemi --etiket=ilk

const Mac = preload("res://scripts/sim/mac.gd")
const Yz = preload("res://scripts/sim/yz.gd")

var ana
var liste: PackedStringArray
var etiket := "deneme"
var olcum := {}
var p := {}                      # etkin profil ayarı
var beyinler := []               # her insan girdisi için Yz
var _karar := [0.0, 0.0]
var _sacma := [0.0, 0.0]          # acemi: rastgele hareket süresi
var _sacma_yon := [Vector2.ZERO, Vector2.ZERO]
var _kare_ms := []
var _rng := RandomNumberGenerator.new()
var _mac_sayac := {}
var takim_guclu := false          # 2b: "takım güçlendirme" alındıysa takım arkadaşları zor seviyede oynar

const PROFILLER := {
	# tepki: karar aralığı (sn), hata: yön sapması (rad), uzak_sut: şut mesafesine eklenen, pas: pas isteği çarpanı
	"siradan": {"zorluk": 1, "tepki": 0.3, "hata": 0.25, "uzak_sut": 1.0, "pas": 0.8, "ara": 0.5, "asirt": 0.3, "kayma": 0.08, "kos": 0.7, "sacma": 0.0},
	"acemi": {"zorluk": 0, "tepki": 0.55, "hata": 0.7, "uzak_sut": 6.0, "pas": 0.3, "ara": 0.0, "asirt": 0.0, "kayma": 0.25, "kos": 0.9, "sacma": 0.35},
	"hirsli": {"zorluk": 2, "tepki": 0.14, "hata": 0.08, "uzak_sut": -1.0, "pas": 1.0, "ara": 1.0, "asirt": 0.8, "kayma": 0.12, "kos": 0.8, "sacma": 0.0},
	"hikaye": {"zorluk": 0, "tepki": 0.35, "hata": 0.3, "uzak_sut": 0.0, "pas": 1.0, "ara": 0.6, "asirt": 0.2, "kayma": 0.03, "kos": 0.4, "sacma": 0.0},
	"kesifci": {"zorluk": 1, "tepki": 0.25, "hata": 0.2, "uzak_sut": 2.0, "pas": 0.6, "ara": 0.8, "asirt": 1.0, "kayma": 0.15, "kos": 0.7, "sacma": 0.05},
	"harcayan": {"zorluk": 1, "tepki": 0.22, "hata": 0.18, "uzak_sut": 4.0, "pas": 0.4, "ara": 0.4, "asirt": 0.4, "kayma": 0.3, "kos": 1.0, "sacma": 0.0},
	"idareli": {"zorluk": 1, "tepki": 0.28, "hata": 0.15, "uzak_sut": -2.0, "pas": 1.2, "ara": 0.6, "asirt": 0.1, "kayma": 0.05, "kos": 0.3, "sacma": 0.0},
	"yayinci": {"zorluk": 1, "tepki": 0.2, "hata": 0.15, "uzak_sut": 3.0, "pas": 0.6, "ara": 0.7, "asirt": 1.0, "kayma": 0.2, "kos": 0.8, "sacma": 0.0},
	# 2b varsayımsal harcama: üçü de aynı beceri (sıradan), yalnız "satın alınan" şey farklı
	"harcama_bedava": {"zorluk": 1, "tepki": 0.3, "hata": 0.25, "uzak_sut": 1.0, "pas": 0.8, "ara": 0.5, "asirt": 0.3, "kayma": 0.08, "kos": 0.7, "sacma": 0.0},
	"harcama_az": {"zorluk": 1, "tepki": 0.3, "hata": 0.25, "uzak_sut": 1.0, "pas": 0.8, "ara": 0.5, "asirt": 0.3, "kayma": 0.08, "kos": 0.7, "sacma": 0.0},
	"harcama_bol": {"zorluk": 1, "tepki": 0.3, "hata": 0.25, "uzak_sut": 1.0, "pas": 0.8, "ara": 0.5, "asirt": 0.3, "kayma": 0.08, "kos": 0.7, "sacma": 0.0},
	"saglamlik": {"zorluk": 1, "tepki": 0.3, "hata": 0.2, "uzak_sut": 0.0, "pas": 0.8, "ara": 0.5, "asirt": 0.3, "kayma": 0.1, "kos": 0.7, "sacma": 0.0},
}

func _ready() -> void:
	_rng.seed = 4242
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://araclar/profil"))
	ana.olay_oldu.connect(_olay)
	_calis.call_deferred()

func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, true, false, true).timeout

func _goruntu(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://araclar/profil/%s_%s.png" % [ad, etiket]))

func _process(delta: float) -> void:
	if ana.durum == "mac":
		_kare_ms.append(delta * 1000.0 / maxf(Engine.time_scale, 0.01))

func _calis() -> void:
	await _bekle(1.0)
	for ad in liste:
		olcum = {"profil": ad, "maclar": [], "notlar": []}
		p = PROFILLER[ad]
		ana.kayit_yolu = "user://profil_%s.json" % ad
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ana.kayit_yolu))
		ana.kayit = {"kolay": [0, 0, 0], "orta": [0, 0, 0], "zor": [0, 0, 0], "iki": [0, 0, 0]}
		ana.kupa = {"tur": 0, "kazanilan": 0, "en_iyi": 0, "hak": true}
		ana._depo.clear()
		takim_guclu = false
		ana.ayar = {"zorluk": p["zorluk"], "sure": 90.0, "gece": false, "ses": false, "takim": 0}
		ana.ses.acik = false
		ana.oto_beyin = _komut
		Engine.time_scale = 3.0
		await call("p_" + ad)
		Engine.time_scale = 1.0
		ana.oto_beyin = Callable()
		if ana.durum != "menu":
			ana._ana_menu()
		await _bekle(0.5)
		var kisa := olcum.duplicate(true)
		print("PROFIL ", ad, " ", JSON.stringify(kisa))
		var f := FileAccess.open(ProjectSettings.globalize_path("res://araclar/profil/%s_%s.json" % [ad, etiket]), FileAccess.WRITE)
		f.store_string(JSON.stringify(olcum, "  "))
		f.close()
	print("PROFIL: bitti")
	get_tree().quit()

# ---------------- insan beyni ----------------

func _beyin_kur() -> void:
	beyinler.clear()
	for i in ana.girdiler.size():
		var b := Yz.new(ana.mac, ana.insan_takim[i], 2, 900 + i)
		var a: Dictionary = b.ayar.duplicate()
		a["sut_mesafe"] = a["sut_mesafe"] + p["uzak_sut"]
		a["pas_akli"] = p["ara"]
		a["kayma"] = p["kayma"]
		a["kos"] = p["kos"]
		a["hiz"] = 1.0
		b.ayar = a
		beyinler.append(b)
	_karar = [0.0, 0.0]

func _komut(i: int, no: int) -> Mac.Komut:
	var mac = ana.mac
	var k := Mac.Komut.new()
	if i >= beyinler.size():
		return k
	var b: Yz = beyinler[i]
	var o = mac.oyuncular[no]
	_karar[i] -= Mac.DT
	var karar: bool = _karar[i] <= 0.0
	if karar:
		_karar[i] = p["tepki"] * _rng.randf_range(0.7, 1.3)
	# acemi: ara sıra ne yaptığını bilmeden rastgele yöne koşar
	if _sacma[i] > 0.0:
		_sacma[i] -= Mac.DT
		k.hareket = _sacma_yon[i]
		return k
	if karar and _rng.randf() < p["sacma"] * 0.25:
		_sacma[i] = _rng.randf_range(0.4, 1.0)
		_sacma_yon[i] = Vector2.RIGHT.rotated(_rng.randf() * TAU)
		olcum["bos_eylem"] = int(olcum.get("bos_eylem", 0)) + 1
	if mac.top.sahip == no:
		b._topla(o, k, karar)
		if k.pas or k.ara:
			if _rng.randf() > p["pas"]:
				k.pas = false
				k.ara = false
		if k.asirt and _rng.randf() > p["asirt"]:
			k.asirt = false
		if k.sut_guc > 0.0 and _rng.randf() < p["hata"]:
			k.nisan.y = -k.nisan.y
	elif mac.sahip_takim() == o.takim:
		b._destek(o, k)
	else:
		b._kovala(o, k, karar)
	k.hareket = k.hareket.rotated(_rng.randfn(0.0, p["hata"] * 0.3))
	return k

func _olay(ol: Dictionary) -> void:
	if olcum.is_empty() or not ol.has("oyuncu") or ana.mod == "demo":
		return
	var insan := false
	for g in ana.girdiler:
		if g.oyuncu == ol["oyuncu"]:
			insan = true
	var m: Dictionary = _mac_sayac
	if m.is_empty():
		return
	var tur: String = ol["tur"]
	if insan:
		m["insan_" + tur] = int(m.get("insan_" + tur, 0)) + 1
		if tur in ["sut", "vole", "rovesata"] and not m.has("ilk_sut_sn"):
			m["ilk_sut_sn"] = snappedf(ana.mac.sure, 0.1)
	if tur == "gol":
		m["gol_olaylari"] = int(m.get("gol_olaylari", 0)) + 1
	if tur in ["rovesata", "direk", "celme"]:
		m["gosteri"] = int(m.get("gosteri", 0)) + 1

## Bir maçı baştan sona oynatır ve özetini olcum["maclar"]'a ekler.
func _mac(mod: String, sure: float = 90.0, sinir_sn: float = 400.0) -> Dictionary:
	ana.ayar["sure"] = sure
	_mac_sayac = {"mod": mod, "zorluk": ["kolay", "orta", "zor"][ana.ayar["zorluk"]]}
	_kare_ms.clear()
	var tekrar := 0
	ana._menu_secim(mod)
	if takim_guclu:
		ana.yzler[0] = Yz.new(ana.mac, 0, 2, _rng.randi())
	_beyin_kur()
	var t := 0.0
	var tekrarda := false
	while ana.durum == "mac" or ana.durum == "duraklat":
		await _bekle(0.25)
		t += 0.25
		if ana._tekrar.size() > 0 and not tekrarda:
			tekrar += 1
		tekrarda = ana._tekrar.size() > 0
		if t > sinir_sn:
			olcum["notlar"].append("maç süre sınırında kesildi")
			break
	var m: Dictionary = _mac_sayac
	var ist: Dictionary = ana.mac.istatistik
	var ts: float = maxf(ist["topa_sahip"][0] + ist["topa_sahip"][1], 0.01)
	m["skor"] = ana.mac.skor.duplicate()
	m["sonuc"] = ana.durum
	m["sut"] = ist["sut"].duplicate()
	m["isabet"] = ist["isabet"].duplicate()
	m["pas"] = ist["pas"].duplicate()
	m["pas_ok"] = ist["pas_ok"].duplicate()
	m["topa_sahip"] = int(round(ist["topa_sahip"][0] / ts * 100.0))
	m["tekrar"] = tekrar
	m["altin_gol"] = ana.mac.altin_gol
	m["oyun_sn"] = snappedf(ana.mac.sure, 0.1)
	if _kare_ms.size() > 0:
		var s := _kare_ms.duplicate()
		s.sort()
		var top := 0.0
		for x in s:
			top += x
		m["kare_ms_ort"] = snappedf(top / s.size(), 0.1)
		m["kare_ms_95"] = snappedf(s[int(s.size() * 0.95)], 0.1)
	olcum["maclar"].append(m)
	_mac_sayac = {}
	await _bekle(0.3)
	return m

func _menuye() -> void:
	if ana.durum != "menu":
		ana._ana_menu()
	await _bekle(0.3)

func _ozetle() -> void:
	var g := 0
	var y := 0
	var gal := 0
	for m in olcum["maclar"]:
		if m["mod"] in ["cpu", "iki_ayni", "kupa_bas"]:
			g += m["skor"][0]
			y += m["skor"][1]
			if m["skor"][0] > m["skor"][1]:
				gal += 1
	olcum["atilan"] = g
	olcum["yenilen"] = y
	olcum["galibiyet"] = gal
	olcum["mac_sayisi"] = olcum["maclar"].size()

# ---------------- profiller ----------------

func p_siradan() -> void:
	await _mac("cpu")
	olcum["menu_kayit"] = ana.kayit["orta"].duplicate()
	_ozetle()

func p_acemi() -> void:
	# kontrolleri okumadan doğrudan maça girer; ilk maç kolayda
	await _mac("cpu")
	await _menuye()
	# yenildiyse antrenmana gider
	ana._menu_secim("antrenman")
	_beyin_kur()
	_mac_sayac = {"mod": "antrenman"}
	await _bekle(20.0)
	olcum["antrenman"] = ana._antrenman.duplicate()
	olcum["antrenman_bilgi"] = ana.arayuz.antrenman_yazi.text
	_mac_sayac = {}
	await _menuye()
	olcum["ipucu_metni_var"] = ana._ipucu_metni().length() > 20
	_ozetle()

func p_hirsli() -> void:
	for z in [2, 2, 2]:
		ana.ayar["zorluk"] = z
		await _mac("cpu")
		await _menuye()
	olcum["kayit_zor"] = ana.kayit["zor"].duplicate()
	await _kupa_oyna("hirsli")
	olcum["kilit_acilan"] = ana.kupa["kazanilan"]
	olcum["zorluk_sayisi"] = 3
	_ozetle()

func p_hikaye() -> void:
	ana._menu_secim("ayarlar")
	await _bekle(0.5)
	ana._menu_secim("a_takim")
	ana._menu_secim("a_takim")
	await _goruntu("hikaye_ayarlar")
	ana._menu_secim("geri")
	await _kupa_oyna("hikaye")
	olcum["takim_sayisi"] = ana.TAKIMLAR.size()
	olcum["oyuncu_adi"] = 0
	_ozetle()

## Cep Kupası: elenene ya da kupayı kazanana dek tur oyna.
func _kupa_oyna(etiket: String) -> void:
	var turlar := []
	var hikayeler := {}
	ana._menu_secim("kupa")
	await _bekle(0.5)
	await _goruntu(etiket + "_kupa_menu")
	for i in 3:
		var tur: int = ana.kupa["tur"]
		hikayeler[tur] = true
		var m := await _mac("kupa_bas")
		await _bekle(1.6)
		if i == 0:
			await _goruntu(etiket + "_kupa_sonuc")
		var kazandi: bool = m["skor"][0] > m["skor"][1]
		turlar.append("%s %d-%d" % [ana.KUPA_TURLAR[tur], m["skor"][0], m["skor"][1]])
		if not kazandi or ana.kupa["tur"] == 0:
			break
	await _menuye()
	olcum["kupa_turlari"] = turlar
	olcum["kupa_kazanilan"] = ana.kupa["kazanilan"]
	olcum["anlati_ogesi"] = hikayeler.size()
	olcum["kariyer_ligi"] = ana.has_method("_kupa_menu")

## 2b: kupa oynanır; elenince "devam hakkı" (varsa) kupayı kaldığı turdan sürdürür. En çok 7 maç.
func _harcama(devam_hakki: int, guclu: bool) -> void:
	takim_guclu = guclu
	var yol := []
	var devam_kullanilan := 0
	var elenme := 0
	var oyun_sn := 0.0
	var ilk_kupa_mac := -1
	var ilk_kupa_dk := -1.0
	var ilk_yari_final_mac := -1
	var son_ilerleme := 0
	var en_uzun_ilerlemesiz := 0
	var en_iyi := 0
	for i in 7:
		var tur: int = ana.kupa["tur"]
		var m := await _mac("kupa_bas")
		await _bekle(0.5)
		oyun_sn += float(m["oyun_sn"])
		var kazandi: bool = m["skor"][0] > m["skor"][1]
		var not_ := "%s %d-%d" % [["ÇF", "YF", "F"][tur], m["skor"][0], m["skor"][1]]
		if kazandi:
			if tur + 1 > en_iyi:
				en_iyi = tur + 1
				son_ilerleme = i + 1
			if tur == 0 and ilk_yari_final_mac < 0:
				ilk_yari_final_mac = i + 1
			if tur == 2 and ilk_kupa_mac < 0:
				ilk_kupa_mac = i + 1
				ilk_kupa_dk = snappedf(oyun_sn / 60.0, 0.1)
		elif ana.kupa["tur"] == tur and tur > 0:
			not_ += " (bedava tekrar hakkı)"
		else:
			elenme += 1
			if devam_hakki > 0 and tur > 0:
				# en çok sıkan an: yarı final ya da finalde elenip baştan başlamak
				devam_hakki -= 1
				devam_kullanilan += 1
				ana.kupa["tur"] = tur
				ana._kayit_yaz()
				not_ += " (devam alındı)"
		en_uzun_ilerlemesiz = maxi(en_uzun_ilerlemesiz, i + 1 - son_ilerleme)
		yol.append(not_)
		await _menuye()
	olcum["kupa_yolu"] = yol
	olcum["kupa_kazanilan"] = ana.kupa["kazanilan"]
	olcum["elenme"] = elenme
	olcum["devam_kullanilan"] = devam_kullanilan
	olcum["ilk_yari_final_mac"] = ilk_yari_final_mac
	olcum["ilk_kupa_mac"] = ilk_kupa_mac
	olcum["ilk_kupa_oyun_dk"] = ilk_kupa_dk
	olcum["en_uzun_ilerlemesiz_mac"] = en_uzun_ilerlemesiz
	olcum["oyun_dk"] = snappedf(oyun_sn / 60.0, 0.1)
	takim_guclu = false
	_ozetle()

func p_harcama_bedava() -> void:
	await _harcama(0, false)

func p_harcama_az() -> void:
	await _harcama(1, false)

func p_harcama_bol() -> void:
	await _harcama(99, true)

func p_kesifci() -> void:
	var bulunan := []
	ana._menu_secim("kontroller")
	await _bekle(0.4)
	bulunan.append("kontroller")
	ana._menu_secim("geri")
	ana._menu_secim("ayarlar")
	for a in ["a_takim", "a_zorluk", "a_sure", "a_gece", "a_ses"]:
		ana._menu_secim(a)
		await _bekle(0.2)
		bulunan.append(a)
	await _goruntu("kesifci_gece")
	ana._menu_secim("a_gece")
	ana._menu_secim("a_sure")
	ana._menu_secim("a_sure")
	ana._menu_secim("geri")
	await _bekle(0.3)
	# antrenman: aşırtma ve röveşata dener
	ana._menu_secim("antrenman")
	_beyin_kur()
	_mac_sayac = {"mod": "antrenman"}
	await _bekle(25.0)
	olcum["antrenman"] = ana._antrenman.duplicate()
	olcum["antrenman_olay"] = _mac_sayac.duplicate()
	_mac_sayac = {}
	bulunan.append("antrenman")
	# duraklatma menüsü
	ana._duraklat()
	await _bekle(0.3)
	bulunan.append("duraklat:" + ana.durum)
	ana._menu_secim("menu")
	await _bekle(0.3)
	for m in ["iki_karsi", "iki_ayni"]:
		ana._menu_secim(m)
		_beyin_kur()
		await _bekle(10.0)
		bulunan.append(m + ":" + str(ana.girdiler.size()) + " insan")
		await _goruntu("kesifci_" + m)
		await _menuye()
	olcum["bulunan"] = bulunan
	olcum["gizli_icerik"] = 0
	_ozetle()

func p_harcayan() -> void:
	var t0 := Time.get_ticks_msec()
	for i in 3:
		ana.ayar["takim"] = i % 4
		await _mac("cpu")
		await _menuye()
	olcum["gercek_sn"] = (Time.get_ticks_msec() - t0) / 1000.0 * 3.0
	olcum["harcanacak_sey"] = 0
	olcum["acilan_icerik"] = 0
	_ozetle()

func p_idareli() -> void:
	await _mac("cpu")
	await _menuye()
	olcum["kilitli_icerik"] = 0
	olcum["reklam"] = 0
	_ozetle()

func p_yayinci() -> void:
	get_window().size = Vector2i(960, 540)
	await _bekle(0.5)
	ana.ayar["gece"] = true
	ana.saha.gece_ayarla(true)
	var m := await _mac("cpu")
	await _goruntu("yayinci_960")
	await _menuye()
	await _goruntu("yayinci_menu_960")
	get_window().size = Vector2i(1280, 720)
	ana.saha.gece_ayarla(false)
	olcum["paylas_dugmesi"] = false
	olcum["tekrar_var"] = m["tekrar"] > 0
	_ozetle()

func p_saglamlik() -> void:
	var s := {}
	# bozuk kayıtlar
	var ornekler := ["{{{", "", "[1,2]", "{\"ayar\":\"x\",\"kayit\":5}", "{\"ayar\":{\"zorluk\":99,\"sure\":-5,\"takim\":\"a\"},\"kayit\":{\"zor\":[1,\"x\",3]}}"]
	var tamam := true
	for o in ornekler:
		var f := FileAccess.open(ana.kayit_yolu, FileAccess.WRITE)
		f.store_string(o)
		f.close()
		ana._kayit_yukle()
		if not (ana.ayar["zorluk"] in [0, 1, 2] and ana.ayar["sure"] in [90.0, 150.0, 240.0] and ana.ayar["takim"] in [0, 1, 2, 3]):
			tamam = false
	s["bozuk_kayit"] = tamam
	ana.ayar["sure"] = 90.0
	# hızlı art arda menü seçimi
	for i in 8:
		ana._menu_secim("cpu")
	await _bekle(0.5)
	s["hizli_mac_secimi_tek_mac"] = ana.gorseller.size() == 8 and ana.durum == "mac"
	# duraklatma yağmuru
	for i in 20:
		if ana.durum == "mac":
			ana._duraklat()
		else:
			ana._devam()
	await _bekle(0.3)
	s["duraklat_yagmuru"] = ana.durum in ["mac", "duraklat"]
	if ana.durum == "duraklat":
		ana._devam()
	# pencere boyutları
	for b in [Vector2i(960, 540), Vector2i(640, 360), Vector2i(1600, 900), Vector2i(1280, 720)]:
		get_window().size = b
		await _bekle(0.4)
	s["pencere"] = true
	await _menuye()
	# uzun oturum: 4 maç, bellek ve düğüm sayısı
	var bellek0 := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var dugum0 := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for i in 4:
		await _mac("cpu")
		await _menuye()
	await _bekle(1.0)
	s["bellek_MB_once"] = snappedf(bellek0, 0.1)
	s["bellek_MB_sonra"] = snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1)
	s["dugum_once"] = dugum0
	s["dugum_sonra"] = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	olcum["saglamlik"] = s
	_ozetle()
