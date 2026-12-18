extends Node
## Yayın görselleri (kapak, ikon, afiş): oyunun kendi sahnesinde kurgulanmış bir şut anı + başlık yazısı.
## godot --path . res://araclar/yayin_uret.tscn

const Mac = preload("res://scripts/sim/mac.gd")
const P = preload("res://scripts/oyun/palet.gd")

var ana
var katman: CanvasLayer

func _ready() -> void:
	ana = load("res://ana.tscn").instantiate()
	add_child(ana)
	katman = CanvasLayer.new()
	katman.layer = 20
	add_child(katman)
	_calis.call_deferred()

func _kare(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _yazi(metin: String, boyut: int, renk: Color, konum: Vector2, gen: float, kenar: int) -> void:
	var e := Label.new()
	e.text = metin
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Segoe UI", "Arial"])
	f.font_weight = 900
	e.add_theme_font_override("font", f)
	e.add_theme_font_size_override("font_size", boyut)
	e.add_theme_color_override("font_color", renk)
	e.add_theme_constant_override("outline_size", kenar)
	e.add_theme_color_override("font_outline_color", P.LACIVERT.darkened(0.3))
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.position = konum
	e.size = Vector2(gen, boyut * 1.3)
	katman.add_child(e)

## Şut anı: forvet vurmuş, top kaleye uçuyor, kaleci uzanıyor.
func _sahne() -> void:
	var m = ana.mac
	m.durum = "oyun"
	var yer := {
		3: [Vector2(12.6, 1.4), Vector2(1, -0.1), "sut"], 2: [Vector2(9.0, -4.5), Vector2(1, 0.3), ""], 1: [Vector2(4.0, 3.0), Vector2(1, 0), ""],
		0: [Vector2(-18.5, 0), Vector2(1, 0), ""], 4: [Vector2(19.0, -0.2), Vector2(-1, 0), ""], 5: [Vector2(15.0, 3.2), Vector2(-1, -0.3), ""],
		6: [Vector2(14.2, -1.8), Vector2(-0.8, 0.6), ""], 7: [Vector2(10.5, 5.5), Vector2(-1, 0), ""]}
	for no in yer:
		var o = m.oyuncular[no]
		o.konum = yer[no][0]
		o.yon = yer[no][1].normalized()
		o.hiz = o.yon * (5.0 if no != 3 else 2.0)
		o.durum = "normal"
		o.vurus_anim = 0.0
		o.kosu_faz = float(no) * 0.7
	var f = m.oyuncular[3]
	f.vurus_anim = 0.45
	f.vurus_tur = "sut"
	var k = m.oyuncular[4]
	k.durum = "atlayis"
	k.durum_sure = 0.25
	k.atlayis_yon = 1.0
	m.top.konum = Vector3(16.6, 1.15, 1.25)
	m.top.sahip = -1
	ana.set_process(false)
	for i in 30:
		ana._gorselleri_guncelle(1.0 / 60.0)
		await get_tree().process_frame
	for g in ana.gorseller:
		g.secili_yap(null)
	for e in ana.etiketler:
		e.visible = false
	ana.pas_balonu.visible = false

func _cek(ad: String, boyut: Vector2i) -> void:
	get_window().size = boyut
	await _kare(12)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.get_size() != boyut:
		img.resize(boyut.x, boyut.y, Image.INTERPOLATE_LANCZOS)
	img.save_png(ProjectSettings.globalize_path("res://yayin-gorsel/%s.png" % ad))
	print("YAYIN: ", ad, " ", img.get_size())

func _temizle() -> void:
	for c in katman.get_children():
		c.queue_free()

func _calis() -> void:
	await _kare(30)
	get_viewport().size_changed.disconnect(ana._boyut_degisti)
	ana.arayuz.menu_gizle()
	ana.arayuz.oyun_hud(false)
	ana.durum = "sonuc"
	await _sahne()
	var kam: Camera3D = ana.kamera
	# kapak 630x500
	kam.fov = 50.0
	kam.position = Vector3(6.5, 3.6, 6.0)
	kam.look_at(Vector3(17.0, 0.6, 0.6))
	# pencere 630 genişlikte; tuval 1280 genişliğe ölçeklenir (x0.49), yazılar buna göre büyük
	_yazi("CEP LİGİ", 200, P.VURGU, Vector2(0, 10), 1280, 44)
	_yazi("kafesli sahada 4'e 4 futbol", 60, P.KREM, Vector2(0, 262), 1280, 18)
	await _cek("kapak", Vector2i(630, 500))
	_temizle()
	# afiş 1280x640
	kam.fov = 40.0
	kam.position = Vector3(5.0, 3.0, 8.5)
	kam.look_at(Vector3(15.5, 1.2, -1.5))
	_yazi("CEP LİGİ", 120, P.VURGU, Vector2(40, 60), 620, 26)
	_yazi("Pas, ara pası, aşırtma, röveşata.", 34, P.KREM, Vector2(40, 220), 620, 10)
	_yazi("Bilgisayara karşı ya da iki kişi aynı klavyede.", 28, P.SOLUK, Vector2(40, 272), 620, 9)
	await _cek("afis", Vector2i(1280, 640))
	_temizle()
	# ikon 512x512: kale ağzına uçan top yakın plan
	kam.fov = 34.0
	ana.top_dugum.position = Vector3(17.2, 1.0, 0.6)
	ana.top_golge.position = Vector3(17.2, 0.025, 0.6)
	kam.position = Vector3(15.9, 1.15, 1.25)
	kam.look_at(Vector3(17.3, 1.0, 0.5))
	await _cek("ikon", Vector2i(512, 512))
	get_tree().quit()
