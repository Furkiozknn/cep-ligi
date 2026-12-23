extends Node
## Otomatik oynatma: gerçek girdi eylemleriyle (Input.action_press) maç oynar, kare hızını ölçer, ekran görüntüsü alır.
## godot --path . -- --oto=mac   (diğer: boyut, antrenman, iki)

const Mac = preload("res://scripts/sim/mac.gd")

var ana
var senaryo := "mac"
var _kare_ms := []
var _basili := {}
var _sayac := 0.0

func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://araclar/ekran"))
	_calis.call_deferred()

func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, true, false, true).timeout

func _goruntu(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://araclar/ekran/%s.png" % ad))
	print("OTO: goruntu ", ad, " ", img.get_size())

func _bas(e: String, acik: bool) -> void:
	if acik and not _basili.get(e, false):
		Input.action_press(e)
	elif not acik and _basili.get(e, false):
		Input.action_release(e)
	_basili[e] = acik

func _birak_hepsi() -> void:
	for e in _basili.keys():
		_bas(e, false)

## Basit insan taklidi: 1. oyuncu için tuşlara basar.
func _bot(n: int, takim: int, dt: float) -> void:
	var g = ana.girdiler[n - 1]
	if g.oyuncu < 0 or ana.durum != "mac":
		_birak_hepsi()
		return
	var mac = ana.mac
	var o = mac.oyuncular[g.oyuncu]
	var s := Mac.hucum_yonu(takim)
	var hedef: Vector2
	var sahip: bool = mac.top.sahip == o.no
	if sahip:
		hedef = Mac.rakip_kale(takim)
	else:
		hedef = mac.top_yer()
	var yon: Vector2 = (hedef - o.konum).normalized()
	var p := "p%d_" % n
	_bas(p + "sag", yon.x > 0.35)
	_bas(p + "sol", yon.x < -0.35)
	_bas(p + "asagi", yon.y > 0.35)
	_bas(p + "yukari", yon.y < -0.35)
	_bas(p + "kos", not sahip)
	_sayac -= dt
	if sahip:
		var dk: float = o.konum.distance_to(Mac.rakip_kale(takim))
		if dk < 11.0 and g.sarj < 0.0 and not _basili.get(p + "sut", false):
			_bas(p + "sut", true)
		elif _basili.get(p + "sut", false) and g.sarj > 0.45:
			_bas(p + "sut", false)
		elif _sayac <= 0.0 and randf() < 0.25:
			_sayac = 0.8
			_bas(p + "pas", true)
		else:
			_bas(p + "pas", false)
	else:
		_bas(p + "pas", false)
		var d: float = o.konum.distance_to(mac.top_yer())
		_bas(p + "sut", d < 1.6 and mac.sahip_takim() == 1 - takim and randf() < 0.03)

func _process(delta: float) -> void:
	if ana != null and ana.durum == "mac":
		_kare_ms.append(delta * 1000.0)
		if senaryo in ["mac", "antrenman", "boyut"]:
			_bot(1, 0, delta)
		elif senaryo == "iki":
			_bot(1, 0, delta)

func _olc(ad: String) -> void:
	if _kare_ms.is_empty():
		return
	var s := _kare_ms.duplicate()
	s.sort()
	var top := 0.0
	for x in s:
		top += x
	var ort: float = top / s.size()
	print("OTO: %s kare: %d, ort %.1f ms (%.0f FPS), %%95 %.1f ms, en kotu %.1f ms, bellek %.0f MB, cizim %d" % [
		ad, s.size(), ort, 1000.0 / ort, s[int(s.size() * 0.95)], s[-1],
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("OTO:   islem %.1f ms, fizik %.1f ms, gpu kare %.1f ms" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
	_kare_ms.clear()

func _calis() -> void:
	ana.kayit_yolu = "user://oto.json"    # denemeler oyuncunun kaydına yazmasın
	await _bekle(2.5)
	await _goruntu("01_menu")
	match senaryo:
		"mac":
			ana.ayar["sure"] = 90.0
			ana._menu_secim("cpu")
			await _bekle(1.0)
			await _goruntu("02_santra")
			await _bekle(12.0)
			await _goruntu("03_oyun")
			_olc("ilk 13 sn")
			# gol olana dek bekle (en fazla 70 sn), sonra tekrarın görüntüsü
			var t := 0.0
			var gol_goruntu := false
			while ana.durum == "mac" and t < 90.0:
				await _bekle(0.25)
				t += 0.25
				if not gol_goruntu and ana._tekrar.size() > 0:
					gol_goruntu = true
					await _bekle(1.2)
					await _goruntu("04_tekrar")
			_olc("mac")
			print("OTO: skor ", ana.mac.skor, " durum ", ana.durum, " ist ", ana.mac.istatistik)
			await _bekle(2.0)
			await _goruntu("05_sonuc")
		"antrenman":
			ana._menu_secim("antrenman")
			await _bekle(15.0)
			await _goruntu("06_antrenman")
			_olc("antrenman")
			_birak_hepsi()
			Input.action_press("ui_cancel")
			await _bekle(0.1)
			Input.action_release("ui_cancel")
			var ev := InputEventAction.new()
			ev.action = "ui_cancel"
			ev.pressed = true
			Input.parse_input_event(ev)
			await _bekle(0.5)
			await _goruntu("07_duraklat")
			print("OTO: duraklat durum=", ana.durum)
		"stad":
			for n in ana.saha.STADLAR.size():
				ana.ayar["stad"] = n
				ana._menu_secim("cpu")
				await _bekle(3.5)
				await _goruntu("stad_%d" % n)
				ana.saha.gece_ayarla(true)
				await _bekle(0.3)
				await _goruntu("stad_%d_gece" % n)
				ana.saha.gece_ayarla(false)
				_kare_ms.clear()
				await _bekle(3.0)
				_olc("stadyum %d" % n)
		"boyut":
			ana._menu_secim("cpu")
			get_window().size = Vector2i(960, 540)
			await _bekle(6.0)
			await _goruntu("08_960x540")
			get_window().size = Vector2i(640, 360)
			await _bekle(3.0)
			await _goruntu("09_640x360")
			_olc("kucuk pencere")
			ana.saha.gece_ayarla(true)
			get_window().size = Vector2i(1280, 720)
			await _bekle(4.0)
			await _goruntu("10_gece")
		"perf":
			print("OTO: ekran yenileme %.1f Hz, vsync %d" % [DisplayServer.screen_get_refresh_rate(), DisplayServer.window_get_vsync_mode()])
			ana.ayar["sure"] = 240.0
			ana._menu_secim("cpu")
			await _bekle(2.0)
			_kare_ms.clear()
			await _bekle(4.0)
			_olc("temel")
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
			await _bekle(4.0)
			_olc("msaa kapali")
			var env: Environment = ana.saha.cevre.environment
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.5, 0.7, 0.95)
			await _bekle(4.0)
			_olc("gok yerine duz renk")
			for c in ana.saha.get_children():
				if c is MeshInstance3D and c.material_override == ana.saha.seyirci_mat:
					c.visible = false
			await _bekle(4.0)
			_olc("tribun gizli")
			for g in ana.gorseller:
				g.visible = false
			await _bekle(4.0)
			_olc("oyuncular gizli")
			ana.saha.visible = false
			await _bekle(4.0)
			_olc("saha gizli")
			ana.arayuz.visible = false
			await _bekle(4.0)
			_olc("arayuz gizli")
			ana.set_process(false)
			await _bekle(4.0)
			_olc("ana islem durdu")
			for adim in ["saha", "ses", "oto", "kamera"]:
				match adim:
					"saha": ana.saha.set_process(false)
					"ses":
						ana.ses.set_process(false)
						for c in ana.ses.get_children():
							c.stop()
					"oto": set_process(false)
					"kamera": ana.kamera.current = false
					"vsync": DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
				var f0 := Engine.get_process_frames()
				var t0 := Time.get_ticks_msec()
				await _bekle(3.0)
				var n := Engine.get_process_frames() - f0
				print("OTO: %s kapali: %.1f FPS, islem %.1f ms" % [adim, n * 1000.0 / (Time.get_ticks_msec() - t0), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
		"market":
			for d: Dictionary in [{"para": 37, "puan": 236, "gor": 3, "al": {"limonata": 2, "krampon": 1, "bant": 1, "karpuz": 1, "konfeti": 1}, "sec": {"bas": "bant", "top": "karpuz", "kutlama": "konfeti"}},
					{"para": 90, "puan": 1300, "gor": 8, "al": {"pudra": 1, "limonata": 1, "avans": 1, "disko": 1, "tac": 1, "altin": 1, "fiskiye": 1}, "sec": {"bas": "tac", "top": "disko", "forma": "altin", "kutlama": "fiskiye"}}]:
				ana._depo.clear()
				ana._depo.merge(d)
				ana._ana_menu()
				var no: int = int(d["gor"])
				for i in 2:
					ana.market.ac(i)
					await _bekle(0.5)
					await _goruntu("market_%d_%d" % [no, i])
					ana.market.kapat()
				ana.ayar["stad"] = 0
				ana.ayar["sure"] = 90.0
				ana._menu_secim("cpu")
				await _bekle(0.8)
				await _goruntu("market_%d_santra" % no)
				await _bekle(1.5)
				ana.kamera.fov = 20.0
				await _goruntu("market_%d_yakin" % no)
				ana.kamera.fov = 42.0
				ana.mac.top.sahip = -1
				ana.mac.top.son_dokunan = 3
				ana.mac.top.konum = Vector3(19.0, 0.6, 0.5)
				ana.mac.top.hiz = Vector3(16, 0, 0)
				await _bekle(0.9)
				await _goruntu("market_%d_gol" % no)
				await _bekle(1.6)
				await _goruntu("market_%d_tekrar" % no)
				ana._tekrar.clear()
				ana.mac.durum = "oyun"
				ana.mac.sure = 89.9
				await _bekle(3.0)
				await _goruntu("market_%d_sonuc" % no)
		"iki":
			ana._menu_secim("iki_karsi")
			await _bekle(8.0)
			await _goruntu("11_iki_kisi")
	print("OTO: bitti")
	get_tree().quit()
