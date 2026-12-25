extends CanvasLayer
## Skor tablosu, olay yazıları, şut gücü çubukları, menüler. Hepsi kodla kurulur; çapalarla her boyuta uyar.

signal secim(ad: String)

const Girdi = preload("res://scripts/oyun/girdi.gd")
const P = preload("res://scripts/oyun/palet.gd")

var yazi_tipi: SystemFont
var kok: Control
var skor_kutu: PanelContainer
var skor_yazi: Label
var sure_yazi: Label
var takim_adlari := ["NARLAR", "MARTILAR"]
var takim_renk := [Color(0.86, 0.2, 0.2), Color(0.2, 0.45, 0.9)]
var olay_yazi: Label
var alt_yazi: Label
var guc_cubuk := []          # [Control, ProgressBar] her insan için
var tekrar_isaret: Label
var ipucu: Label
var antrenman_yazi: Label
var menu: Control
var _menu_kutu: VBoxContainer
var _menu_baslik: Label
var _menu_alt: Label
var _son_menu: Array = []
var parmak := false          # dokunarak oynanıyor: menü iki sütun, düğmeler büyük
var ayarlar := {}
var _olay_tw: Tween
var _cipler := []
var _korlar := [[], []]      # takım başına pas zinciri noktaları

func renkleri_yenile() -> void:
	for i in _cipler.size():
		_cipler[i].color = takim_renk[i]

func _ready() -> void:
	layer = 5
	yazi_tipi = SystemFont.new()
	yazi_tipi.font_names = PackedStringArray(["Segoe UI", "Arial", "sans-serif"])
	yazi_tipi.font_weight = 700
	kok = Control.new()
	kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kok)
	var tema := Theme.new()
	tema.default_font = yazi_tipi
	tema.default_font_size = 22
	kok.theme = tema
	_skor_kur()
	olay_yazi = _etiket("", 86, Color.WHITE)
	olay_yazi.set_anchors_preset(Control.PRESET_CENTER)
	olay_yazi.position = Vector2(-500, -222)      # ortadaki oyuncuyu örtmesin
	olay_yazi.size = Vector2(1000, 120)
	olay_yazi.pivot_offset = Vector2(500, 60)
	olay_yazi.add_theme_constant_override("outline_size", 14)
	olay_yazi.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15, 0.9))
	kok.add_child(olay_yazi)
	alt_yazi = _etiket("", 28, Color(1, 1, 1, 0.95))
	alt_yazi.set_anchors_preset(Control.PRESET_CENTER)
	alt_yazi.position = Vector2(-500, -112)
	alt_yazi.size = Vector2(1000, 40)
	alt_yazi.add_theme_constant_override("outline_size", 8)
	alt_yazi.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15, 0.9))
	kok.add_child(alt_yazi)
	for i in 2:
		var kutu := Control.new()
		kutu.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if i == 0 else Control.PRESET_BOTTOM_RIGHT)
		kutu.position = Vector2(24, -60) if i == 0 else Vector2(-264, -60)
		kutu.size = Vector2(240, 36)
		kok.add_child(kutu)
		var e := _etiket("1P ŞUT" if i == 0 else "2P ŞUT", 16, Color.WHITE)
		e.size = Vector2(240, 18)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		kutu.add_child(e)
		var pb := ProgressBar.new()
		pb.position = Vector2(0, 20)
		pb.size = Vector2(240, 14)
		pb.show_percentage = false
		pb.max_value = 1.0
		var arka := StyleBoxFlat.new()
		arka.bg_color = Color(0, 0, 0, 0.45)
		arka.set_corner_radius_all(7)
		var dolu := StyleBoxFlat.new()
		dolu.bg_color = P.VURGU
		dolu.set_corner_radius_all(7)
		pb.add_theme_stylebox_override("background", arka)
		pb.add_theme_stylebox_override("fill", dolu)
		kutu.add_child(pb)
		kutu.visible = false
		guc_cubuk.append([kutu, pb, dolu])
	tekrar_isaret = _etiket("•  TEKRAR\nŞut ya da Pas: geç", 26, P.KREM)
	tekrar_isaret.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tekrar_isaret.position = Vector2(28, 24)
	tekrar_isaret.size = Vector2(320, 72)
	tekrar_isaret.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tekrar_isaret.add_theme_constant_override("outline_size", 6)
	tekrar_isaret.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	tekrar_isaret.visible = false
	kok.add_child(tekrar_isaret)
	ipucu = _etiket("", 19, P.KREM)
	ipucu.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	ipucu.position = Vector2(-610, -40)
	ipucu.size = Vector2(1220, 32)
	ipucu.add_theme_constant_override("outline_size", 6)
	ipucu.add_theme_color_override("font_outline_color", P.LACIVERT.darkened(0.4))
	var ipucu_arka := StyleBoxFlat.new()
	ipucu_arka.bg_color = Color(P.LACIVERT, 0.6)
	ipucu_arka.set_corner_radius_all(8)
	ipucu.add_theme_stylebox_override("normal", ipucu_arka)
	kok.add_child(ipucu)
	antrenman_yazi = _etiket("", 22, Color.WHITE)
	antrenman_yazi.set_anchors_preset(Control.PRESET_CENTER_TOP)
	antrenman_yazi.position = Vector2(-300, 86)
	antrenman_yazi.size = Vector2(600, 30)
	antrenman_yazi.add_theme_constant_override("outline_size", 6)
	antrenman_yazi.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	kok.add_child(antrenman_yazi)
	_menu_kur()

func _etiket(metin: String, boyut: int, renk: Color) -> Label:
	var e := Label.new()
	e.text = metin
	e.add_theme_font_size_override("font_size", boyut)
	e.add_theme_color_override("font_color", renk)
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e

func _skor_kur() -> void:
	skor_kutu = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(P.PANEL, 0.85)
	st.set_corner_radius_all(14)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	skor_kutu.add_theme_stylebox_override("panel", st)
	skor_kutu.set_anchors_preset(Control.PRESET_CENTER_TOP)
	skor_kutu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	skor_kutu.position = Vector2(-230, 14)
	skor_kutu.size = Vector2(460, 64)
	kok.add_child(skor_kutu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	skor_kutu.add_child(v)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	_cipler = []
	for i in 2:
		var cip := ColorRect.new()
		cip.custom_minimum_size = Vector2(10, 26)
		cip.color = takim_renk[i]
		_cipler.append(cip)
	for i in 2:
		for n in 3:
			var nokta := Panel.new()
			nokta.custom_minimum_size = Vector2(12, 12)
			nokta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var ns := StyleBoxFlat.new()
			ns.set_corner_radius_all(6)
			nokta.add_theme_stylebox_override("panel", ns)
			_korlar[i].append(ns)
			nokta.set_meta("takim", i)
			h.add_child(nokta)
		if i == 0:
			_skor_orta(h)
	zincir_goster(-1, 0)
	sure_yazi = _etiket("", 18, P.VURGU)
	v.add_child(sure_yazi)

## Pas zinciri noktaları: dışarıdan skora doğru dolar; üçü de doluysa kor.
func zincir_goster(takim: int, n: int) -> void:
	for i in 2:
		for k in 3:
			var sira: int = k if i == 0 else 2 - k
			var dolu: bool = i == takim and sira < n
			_korlar[i][k].bg_color = (P.KOR if n >= 3 else P.VURGU) if dolu else Color(1, 1, 1, 0.13)

func _skor_orta(h: HBoxContainer) -> void:
	h.add_child(_cipler[0])
	skor_yazi = _etiket("", 28, Color.WHITE)
	h.add_child(skor_yazi)
	h.add_child(_cipler[1])

func skor_guncelle(skor: Array, sure: float, sinir: float, altin: bool, mod: String) -> void:
	skor_yazi.text = "%s   %d  –  %d   %s" % [takim_adlari[0], skor[0], skor[1], takim_adlari[1]]
	if mod == "antrenman":
		sure_yazi.text = "ANTRENMAN"
	elif altin:
		sure_yazi.text = "ALTIN GOL"
	else:
		var kalan := maxf(sinir - sure, 0.0)
		sure_yazi.text = "%d:%02d" % [int(kalan) / 60, int(kalan) % 60]

func olay(metin: String, alt: String = "", renk: Color = Color.WHITE, sure: float = 1.6) -> void:
	olay_yazi.text = metin
	olay_yazi.add_theme_color_override("font_color", renk)
	alt_yazi.text = alt
	if _olay_tw != null:
		_olay_tw.kill()
	olay_yazi.modulate.a = 1.0
	alt_yazi.modulate.a = 1.0
	olay_yazi.scale = Vector2(0.4, 0.4)
	_olay_tw = create_tween()
	_olay_tw.tween_property(olay_yazi, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_olay_tw.tween_interval(sure)
	_olay_tw.tween_property(olay_yazi, "modulate:a", 0.0, 0.4)      # set_parallel burada beklemeyi de paralel yapıyor, yazı hemen sönüyordu
	_olay_tw.parallel().tween_property(alt_yazi, "modulate:a", 0.0, 0.4)

func guc_goster(i: int, deger: float) -> void:
	var g: Array = guc_cubuk[i]
	g[0].visible = deger >= 0.0
	if deger >= 0.0:
		g[1].value = deger
		g[2].bg_color = P.VURGU.lerp(P.MERCAN, deger)

func oyun_hud(gorunur: bool) -> void:
	skor_kutu.visible = gorunur
	ipucu.visible = gorunur
	if not gorunur:
		antrenman_yazi.text = ""
		for i in 2:
			guc_goster(i, -1.0)

# ---------------- menüler ----------------

func _menu_kur() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.add_child(menu)
	var perde := ColorRect.new()
	perde.color = Color(P.LACIVERT.darkened(0.5), 0.5)
	perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(perde)
	var orta := CenterContainer.new()
	orta.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(orta)
	var panel := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = P.PANEL
	st.set_corner_radius_all(18)
	st.border_color = Color(P.VURGU, 0.85)
	st.set_border_width_all(2)
	st.content_margin_left = 36
	st.content_margin_right = 36
	st.content_margin_top = 22
	st.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", st)
	orta.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	_menu_baslik = _etiket("CEP LİGİ", 54, P.VURGU)
	_menu_baslik.add_theme_constant_override("outline_size", 10)
	_menu_baslik.add_theme_color_override("font_outline_color", P.LACIVERT.darkened(0.3))
	v.add_child(_menu_baslik)
	_menu_alt = _etiket("kafesli sahada 4'e 4", 18, P.SOLUK)
	_menu_alt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_alt.custom_minimum_size = Vector2(424, 0)
	v.add_child(_menu_alt)
	_menu_kutu = VBoxContainer.new()
	_menu_kutu.add_theme_constant_override("separation", 6)
	v.add_child(_menu_kutu)

func _dugme(metin: String, ad: String) -> Button:
	var b := Button.new()
	b.text = metin
	b.custom_minimum_size = Vector2(424, 72 if parmak else 44)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 24 if parmak else 21)
	for durum in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(10)
		match durum:
			"normal": s.bg_color = P.DUGME
			"hover": s.bg_color = P.DUGME_UZERI
			"pressed": s.bg_color = P.VURGU.darkened(0.15)
			"focus":
				s.bg_color = Color(0, 0, 0, 0)
				s.border_color = P.VURGU
				s.set_border_width_all(3)
				s.draw_center = false
		b.add_theme_stylebox_override(durum, s)
	b.pressed.connect(func(): secim.emit(ad))
	return b

## secenekler: [[metin, ad], ...]. Parmakla düğmeler ikişer dizilir; "geri" ve artan ilk düğme tam satırdır.
func menu_goster(baslik: String, alt: String, secenekler: Array) -> void:
	_son_menu = [baslik, alt, secenekler]
	for c in _menu_kutu.get_children():
		c.queue_free()
	_menu_baslik.text = baslik
	_menu_alt.text = alt
	_menu_alt.visible = alt != ""
	var gen := 836.0 if parmak else 424.0
	_menu_alt.custom_minimum_size.x = gen
	_menu_alt.add_theme_font_size_override("font_size", 21 if parmak else 18)
	_menu_kutu.add_theme_constant_override("separation", 10 if parmak else 6)
	var sayi := secenekler.filter(func(s: Array) -> bool: return s[1] not in ["", "geri"]).size()
	var satir: HBoxContainer = null
	var ilk: Button = null
	for s in secenekler:
		if s[1] == "":
			var e := _etiket(s[0], 21 if parmak else 17, P.KREM if parmak else P.SOLUK)
			e.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			e.custom_minimum_size = Vector2(gen, 0)
			_menu_kutu.add_child(e)
			satir = null
			continue
		var b := _dugme(s[0], s[1])
		if not parmak or s[1] == "geri" or (ilk == null and sayi % 2 == 1):
			_menu_kutu.add_child(b)
			satir = null
		else:
			if satir == null:
				satir = HBoxContainer.new()
				satir.add_theme_constant_override("separation", 12)
				_menu_kutu.add_child(satir)
			_yarim(b, (gen - 12.0) * 0.5)
			satir.add_child(b)
			if satir.get_child_count() == 2:
				satir = null
		if ilk == null:
			ilk = b
	menu.visible = true
	if ilk != null:
		ilk.call_deferred("grab_focus")

## Yarım satırlık düğme: yazı sığana kadar küçülür.
func _yarim(b: Button, gen: float) -> void:
	b.custom_minimum_size.x = gen
	var boy := 24
	while boy > 16 and yazi_tipi.get_string_size(tr(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > gen - 28.0:
		boy -= 1
	b.add_theme_font_size_override("font_size", boy)

## Dokunma ya da klavye: menü yeni düzenle yeniden kurulur, açık ya da gizli kalır.
func parmak_sec(p: bool) -> void:
	if p == parmak:
		return
	parmak = p
	if not _son_menu.is_empty():
		var acik := menu.visible
		menu_goster.callv(_son_menu)
		menu.visible = acik

func menu_gizle() -> void:
	menu.visible = false

## Gizlenen menüyü olduğu gibi geri getirir.
func menu_ac() -> void:
	menu.visible = true
	for c in _menu_kutu.find_children("*", "Button", true, false):
		if not c.is_queued_for_deletion() and not c.get_parent().is_queued_for_deletion():
			c.grab_focus()
			return

func kontrol_metni() -> String:
	var t := "1. OYUNCU:  hareket %s %s %s %s · koş %s · pas %s · şut %s (basılı tut = güçlü) · ara pası %s · aşırt %s\n" % [
		Girdi.tus_adi(1, "yukari"), Girdi.tus_adi(1, "sol"), Girdi.tus_adi(1, "asagi"), Girdi.tus_adi(1, "sag"),
		Girdi.tus_adi(1, "kos"), Girdi.tus_adi(1, "pas"), Girdi.tus_adi(1, "sut"), Girdi.tus_adi(1, "ara"), Girdi.tus_adi(1, "asirt")]
	if not OS.has_feature("android"):      # orada iki kişilik maç yok
		t += "2. OYUNCU:  oklar · koş %s · pas %s · şut %s · ara %s · aşırt %s\n" % [
			Girdi.tus_adi(2, "kos"), Girdi.tus_adi(2, "pas"), Girdi.tus_adi(2, "sut"), Girdi.tus_adi(2, "ara"), Girdi.tus_adi(2, "asirt")]
	t += "Top rakipteyken: şut tuşu = kayarak müdahale, pas tuşu = oyuncu değiştir. Havadaki topa şut = vole / röveşata.\n"
	t += "Pas zinciri: rakip kapmadan art arda 3 pas topu kor yapar; sonraki şut daha sert gider, kaleci tutamaz.\n"
	t += "Oyun kolu: sol çubuk, A pas, B şut, Y ara pası, X aşırt, RB/RT koş. Esc / Start = duraklat."
	return t
