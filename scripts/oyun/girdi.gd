extends RefCounted
## İnsan oyuncunun girdisi: klavye ya da oyun kolu -> Mac.Komut.
## Eylemler InputMap'e çalışma anında eklenir (proje dosyasını şişirmemek için).

const Mac = preload("res://scripts/sim/mac.gd")

const TUSLAR := {
	1: {"sol": KEY_A, "sag": KEY_D, "yukari": KEY_W, "asagi": KEY_S, "kos": KEY_SHIFT, "pas": KEY_J, "sut": KEY_K, "ara": KEY_L, "asirt": KEY_I},
	2: {"sol": KEY_LEFT, "sag": KEY_RIGHT, "yukari": KEY_UP, "asagi": KEY_DOWN, "kos": KEY_KP_0, "pas": KEY_KP_1, "sut": KEY_KP_2, "ara": KEY_KP_3, "asirt": KEY_KP_5},
}
## Numarasız klavyeler için ikinci oyuncunun yedek tuşları.
const YEDEK := {2: {"kos": KEY_SLASH, "pas": KEY_COMMA, "sut": KEY_PERIOD, "ara": KEY_M, "asirt": KEY_SEMICOLON}}
const KOL := {"pas": JOY_BUTTON_A, "sut": JOY_BUTTON_B, "ara": JOY_BUTTON_Y, "asirt": JOY_BUTTON_X, "kos": JOY_BUTTON_RIGHT_SHOULDER}

var no := 1
const KAYMA_MENZIL := 5.0        # top bundan uzaktayken kaymak hiçbir işe yaramaz
const ERKEN_SURE := 0.7          # top gelmeden basılan şut bu kadar beklenir

var erken := 0.0                # top gelince çekilecek şut
var tek := false                # sahada tek insan var: ok tuşları da koşturur
var oyuncu := -1               # kontrol edilen oyuncu no
var sarj := -1.0               # şut tuşu basılıyken geçen süre (-1: basılı değil)
var son_degisim := 0.0
var _onceki := {}

static func eylemleri_kur() -> void:
	for n in [1, 2]:
		for ad in TUSLAR[n]:
			var e := "p%d_%s" % [n, ad]
			if InputMap.has_action(e):
				continue
			InputMap.add_action(e, 0.25)
			var k := InputEventKey.new()
			k.physical_keycode = TUSLAR[n][ad]
			InputMap.action_add_event(e, k)
			if YEDEK.has(n) and YEDEK[n].has(ad):
				var k2 := InputEventKey.new()
				k2.physical_keycode = YEDEK[n][ad]
				InputMap.action_add_event(e, k2)
			if KOL.has(ad):
				var j := InputEventJoypadButton.new()
				j.button_index = KOL[ad]
				j.device = n - 1
				InputMap.action_add_event(e, j)
		var eksenler := {"sol": [JOY_AXIS_LEFT_X, -1.0], "sag": [JOY_AXIS_LEFT_X, 1.0], "yukari": [JOY_AXIS_LEFT_Y, -1.0], "asagi": [JOY_AXIS_LEFT_Y, 1.0]}
		for ad in eksenler:
			var m := InputEventJoypadMotion.new()
			m.axis = eksenler[ad][0]
			m.axis_value = eksenler[ad][1]
			m.device = n - 1
			InputMap.action_add_event("p%d_%s" % [n, ad], m)
		var tetik := InputEventJoypadMotion.new()
		tetik.axis = JOY_AXIS_TRIGGER_RIGHT
		tetik.axis_value = 1.0
		tetik.device = n - 1
		InputMap.action_add_event("p%d_kos" % n, tetik)

## Tuşun ekranda görünecek adı (klavye düzenine göre).
static func tus_adi(n: int, ad: String, yedekli := true) -> String:
	var s := _ad(TUSLAR[n][ad])
	if yedekli and YEDEK.has(n) and YEDEK[n].has(ad):
		s += " ya da " + _ad(YEDEK[n][ad])
	return s

## Fiziksel tuşun bu klavyedeki görünen adı. Num tuşları çevrilmez (NumLock kapalıyken End/Down gibi görünürdü).
static func _ad(kod: int) -> String:
	if kod >= KEY_KP_MULTIPLY and kod <= KEY_KP_9:
		return OS.get_keycode_string(kod).replace("Kp ", "Num ")
	var y: int = kod
	if not OS.has_feature("web"):  # tarayıcıda desteklenmiyor, her çağrıda hata basıyor
		y = DisplayServer.keyboard_get_keycode_from_physical(kod)
	if y == KEY_NONE:
		y = kod
	if y > 32 and y < KEY_SPECIAL:
		return String.chr(y).to_upper()
	return OS.get_keycode_string(y)

func _init(n: int) -> void:
	no = n

func _e(ad: String) -> String:
	return "p%d_%s" % [no, ad]

## Ekran yönü -> saha yönü. Kamera +z tarafından bakar: sağ = +x, yukarı = -z.
func yon() -> Vector2:
	var v := Input.get_vector(_e("sol"), _e("sag"), _e("yukari"), _e("asagi"))
	if tek and v == Vector2.ZERO:
		v = Input.get_vector("p2_sol", "p2_sag", "p2_yukari", "p2_asagi")
	return v

func basildi(ad: String) -> bool:
	return Input.is_action_just_pressed(_e(ad))

## Top rakipte ya da rakibin ayağından yeni çıktı: şut tuşu kayar, pas tuşu oyuncu değiştirir.
static func rakipte(mac, takim: int) -> bool:
	var no: int = mac.top.sahip if mac.top.sahip >= 0 else mac.top.son_dokunan
	return no >= 0 and mac.oyuncular[no].takim != takim

## Bu karenin komutu. degistir: oyuncu değiştirme isteği döner (komut.degistir).
func komut(mac, dt: float) -> Mac.Komut:
	var k := Mac.Komut.new()
	if oyuncu < 0:
		return k
	var o = mac.oyuncular[oyuncu]
	var v := yon()
	k.hareket = v
	k.nisan = v
	k.kos = Input.is_action_pressed(_e("kos"))
	var sahip: bool = mac.top.sahip == oyuncu
	erken = maxf(0.0, erken - dt)
	if sahip:
		if erken > 0.0:
			erken = 0.0
			if o.konum.x * mac.hucum_yonu(o.takim) > 0.0:      # kendi yarısında top boşa gitmesin
				k.sut_guc = 0.6
				return k
		if basildi("sut"):
			sarj = 0.0
		if sarj >= 0.0:
			if Input.is_action_pressed(_e("sut")):
				sarj += dt
				if sarj >= 0.9:
					k.sut_guc = 1.0
					sarj = -1.0
			else:
				k.sut_guc = clampf(0.25 + sarj / 0.9 * 0.75, 0.25, 1.0)
				sarj = -1.0
		if k.sut_guc <= 0.0:
			if basildi("pas"):
				k.pas = true
			elif basildi("ara"):
				k.ara = true
			elif basildi("asirt"):
				k.asirt = true
	else:
		sarj = -1.0
		if basildi("sut"):
			if mac._vole_mumkun(o):
				k.sut_guc = 0.8
			elif not rakipte(mac, o.takim):
				erken = ERKEN_SURE          # top bizde ya da yolda: yere yatma, gelince vur
			elif o.konum.distance_to(mac.top_yer()) < KAYMA_MENZIL:
				k.mudahale = true
		if basildi("pas"):
			k.degistir = true
	return k
