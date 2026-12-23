extends RefCounted
## Cep Ligi marketi: ürünler, seviye eşikleri, maç kazancı ve ürün resimleri. Ekranı ve kuralları market.gd yürütür.
## Güçler yalnız bilgisayara karşı oynanan maçlarda işler (Mac.takviye); karşılıklı iki kişilikte yalnız görünüş ürünleri kalır.

const P = preload("res://scripts/oyun/palet.gd")

const ESIK := [40, 110, 220, 380, 600, 880, 1200]
const LISTE := [
	{"id": "limonata", "ad": "Buz gibi limonata", "acik": "Bir maçlık: takımın %5 daha hızlı koşar.", "fiyat": 5, "sev": 1, "sinir": 2, "tek": true},
	{"id": "pudra", "ad": "Eldiven pudrası", "acik": "Bir maçlık: kalecin topa daha uzaktan yetişir.", "fiyat": 5, "sev": 1, "sinir": 2, "tek": true},
	{"id": "uzatma", "ad": "Uzatma levhası", "acik": "Geride biten maça bir kez 30 saniye ekler.", "fiyat": 8, "sev": 2, "sinir": 1, "tek": true},
	{"id": "avans", "ad": "Avans golü", "acik": "Bir maçlık: 1-0 önde başlarsın. Kupada geçmez.", "fiyat": 12, "sev": 3, "sinir": 1, "tek": true},
	{"id": "bilet", "ad": "Ek tur bileti", "acik": "Kupada elenince o turu bir kez daha oynarsın.", "fiyat": 14, "sev": 3, "sinir": 1, "tek": true},
	{"id": "krampon", "ad": "Krampon", "acik": "Kalıcı: takımın her kademede %2 daha hızlı koşar.", "fiyat": [14, 26, 42], "sev": [1, 3, 5], "sinir": 3},
	{"id": "sut", "ad": "Şut idmanı", "acik": "Kalıcı: şutların her kademede %4 daha sert gider.", "fiyat": [16, 30, 46], "sev": [2, 4, 6], "sinir": 3},
	{"id": "kaleci", "ad": "Kaleci idmanı", "acik": "Kalıcı: kalecin her kademede daha uzağa yetişir.", "fiyat": [22, 40], "sev": [3, 5], "sinir": 2},
	{"id": "bant", "ad": "Saç bandı", "acik": "Görünüş: takımın limon sarısı saç bandı takar.", "fiyat": 12, "sev": 1, "sinir": 1, "ozel": true, "kd": "n", "grup": "bas"},
	{"id": "karpuz", "ad": "Karpuz top", "acik": "Görünüş: bütün maçlar karpuzla oynanır.", "fiyat": 15, "sev": 2, "sinir": 1, "ozel": true, "kd": "n", "grup": "top"},
	{"id": "dizlik", "ad": "Dizlik", "acik": "Kalıcı: düşürülen oyuncun iki kat çabuk kalkar.", "fiyat": 20, "sev": 2, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "konfeti", "ad": "Konfeti topu", "acik": "Kutlama: gol atınca kaleye konfeti yağar.", "fiyat": 20, "sev": 3, "sinir": 1, "ozel": true, "kd": "n", "grup": "kutlama"},
	{"id": "miknatis", "ad": "Mıknatıs tabanlık", "acik": "Kalıcı: takımın boştaki topu daha uzaktan alır.", "fiyat": 30, "sev": 3, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "vole", "ad": "Vole defteri", "acik": "Kalıcı: vole ve röveşataya daha uzaktan yetişir, daha isabetli vurursun.", "fiyat": 34, "sev": 4, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "fiskiye", "ad": "Kıvılcım fıskiyesi", "acik": "Kutlama: gol atınca direklerden kıvılcım fışkırır.", "fiyat": 36, "sev": 5, "sinir": 1, "ozel": true, "kd": "n", "grup": "kutlama"},
	{"id": "mangal", "ad": "Mangal kömürü", "acik": "Kalıcı: pas zincirin iki kat geç soğur.", "fiyat": 40, "sev": 5, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "altin", "ad": "Altın forma", "acik": "Görünüş: takımın altın sarısı formayla çıkar.", "fiyat": 45, "sev": 6, "sinir": 1, "ozel": true, "kd": "a", "grup": "forma"},
	{"id": "fitil", "ad": "Kor fitili", "acik": "Kalıcı: ilk pas iki kademe ısıtır, iki pas topu kor yapar.", "fiyat": 70, "sev": 7, "sinir": 1, "ozel": true, "kd": "a"},
	{"id": "disko", "ad": "Disko topu", "acik": "Görünüş: top aynalı ve ışıl ışıl olur.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "kd": "e", "kosul": "Zor rakibi yen", "grup": "top"},
	{"id": "tac", "ad": "Kupa tacı", "acik": "Görünüş: takımın altın taçla oynar.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "kd": "e", "kosul": "Cep Kupası'nı kazan", "grup": "bas"},
]
## Maç başında çantadan birer tane harcananlar.
const MACLIK := ["limonata", "pudra", "avans"]

## Alınan ürünlerin takıma etkisi (Mac.takviye[0]). maclik: bu maçta harcanan tek seferlikler.
static func takviye(adet: Callable, maclik: Array) -> Dictionary:
	var g := {
		"kos": 1.0 + 0.02 * adet.call("krampon") + (0.05 if "limonata" in maclik else 0.0),
		"sut": 1.0 + 0.04 * adet.call("sut"),
		"kaleci": 1.0 + 0.07 * adet.call("kaleci") + (0.15 if "pudra" in maclik else 0.0),
		"kontrol": 1.18 if adet.call("miknatis") > 0 else 1.0,
	}
	for ad: String in ["dizlik", "vole", "mangal", "fitil"]:
		if adet.call(ad) > 0:
			g[ad] = true
	if adet.call("uzatma") > 0:
		g["uzatma"] = 30.0
	return g

## Efsane ürünün başarısı tamam mı. kayit: maç sonuçları, kupa: Cep Kupası kaydı.
static func basari(id: String, kayit: Dictionary, kupa: Dictionary) -> bool:
	match id:
		"disko":
			return int(kayit["zor"][0]) >= 1
		"tac":
			return int(kupa.get("kazanilan", 0)) >= 1
	return false

## Biten maçın kazancı: [jeton, seviye puanı]. sonuc: 0 galibiyet, 1 beraberlik, 2 yenilgi. z: rakibin zorluğu.
static func kazanc(mod: String, sonuc: int, z: int, gol: int, kupa: bool) -> Array:
	if mod == "iki_karsi":
		return [3, 6]
	var g := clampi(gol, 0, 5)
	var jeton: int = [[6, 9, 13][z], [3, 4, 6][z], 2][sonuc] + g
	var puan: int = [[20, 25, 30][z], 10, 6][sonuc] + g * 2
	return [jeton + (15 if kupa else 0), puan + (50 if kupa else 0)]

## Marketten önce oynanmış maçların seviye puanı.
static func eski_puan(kayit: Dictionary, kupa: Dictionary) -> int:
	var p := int(kupa.get("kazanilan", 0)) * 100
	for i in 3:
		var k: Array = kayit[["kolay", "orta", "zor"][i]]
		p += int(k[0]) * [20, 25, 30][i] + int(k[1]) * 10 + int(k[2]) * 6
	for n in kayit["iki"]:
		p += int(n) * 6
	return p

# ---------------- ürün resimleri ----------------

static func _cokgen(c: Control, n: Array, renk: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array(n), renk)

static func _yildiz(c: Control, m: Vector2, r: float, renk: Color) -> void:
	var n := []
	for i in 10:
		n.append(m + Vector2.UP.rotated(i * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	_cokgen(c, n, renk)

static func _top(c: Control, m: Vector2, r: float) -> void:
	c.draw_circle(m, r, P.KREM)
	c.draw_circle(m, r * 0.36, P.LACIVERT)
	for i in 5:
		var y := Vector2.UP.rotated(i * TAU / 5.0)
		c.draw_line(m + y * r * 0.36, m + y * r * 0.72, P.LACIVERT, 1.2)
		c.draw_circle(m + y * r * 0.82, r * 0.17, P.LACIVERT)

## Resim -15..15 birimlik karede çizilir.
static func ciz(c: Control, id: String, r: Rect2) -> void:
	c.draw_set_transform(r.get_center(), 0.0, Vector2.ONE * r.size.x / 30.0)
	match id:
		"limonata":
			_cokgen(c, [Vector2(-9, -7), Vector2(9, -7), Vector2(6, 13), Vector2(-6, 13)], Color(0.85, 0.92, 1.0, 0.45))
			_cokgen(c, [Vector2(-8, -2), Vector2(8, -2), Vector2(6, 12), Vector2(-6, 12)], P.VURGU)
			c.draw_line(Vector2(1, 8), Vector2(7, -14), P.MERCAN, 2.2)
			c.draw_circle(Vector2(-8, -7), 5.0, Color("#fff0a0"))
			c.draw_circle(Vector2(-8, -7), 3.6, P.VURGU)
			c.draw_rect(Rect2(-4, 1, 5, 5), Color(1, 1, 1, 0.55))
		"pudra":
			for i in 4:
				c.draw_rect(Rect2(-9 + i * 4.6, -13 + absf(i - 1.6) * 2.0, 4, 14), P.KREM)
			c.draw_rect(Rect2(-9, -2, 18, 12), P.KREM)
			c.draw_line(Vector2(9, 5), Vector2(13, -2), P.KREM, 4.4)
			c.draw_rect(Rect2(-8, 9, 16, 4), P.DENIZ)
			for k: Vector2 in [Vector2(-13, -9), Vector2(12, -11), Vector2(-13, 4), Vector2(13, 9)]:
				c.draw_circle(k, 1.6, Color(1, 1, 1, 0.8))
		"uzatma":
			c.draw_rect(Rect2(-13, -9, 26, 15), P.LACIVERT_ACIK)
			c.draw_rect(Rect2(-11, -7, 22, 11), Color("#0e1424"))
			c.draw_rect(Rect2(-2, 6, 4, 8), P.KUM_KOYU)
			c.draw_line(Vector2(-7, -1.5), Vector2(-1, -1.5), P.MERCAN, 2.2)
			c.draw_line(Vector2(-4, -4.5), Vector2(-4, 1.5), P.MERCAN, 2.2)
			c.draw_arc(Vector2(5, -1.5), 3.8, 0, TAU, 18, P.MERCAN, 1.8)
			c.draw_line(Vector2(5, -1.5), Vector2(5, -4), P.MERCAN, 1.4)
		"avans":
			c.draw_rect(Rect2(-13, -9, 26, 18), P.LACIVERT_ACIK)
			c.draw_rect(Rect2(-11, -7, 10, 14), Color("#0e1424"))
			c.draw_rect(Rect2(1, -7, 10, 14), Color("#0e1424"))
			c.draw_line(Vector2(-6, -4), Vector2(-6, 4), P.VURGU, 2.4)
			c.draw_line(Vector2(-8.4, -2), Vector2(-6, -4.4), P.VURGU, 2.0)
			c.draw_rect(Rect2(3.6, -4, 4.8, 8), P.KREM, false, 2.0)
		"bilet":
			c.draw_set_transform(r.get_center(), -0.25, Vector2.ONE * r.size.x / 30.0)
			c.draw_rect(Rect2(-13, -7, 26, 14), P.VURGU)
			c.draw_circle(Vector2(-13, 0), 3.0, P.LACIVERT)
			c.draw_circle(Vector2(13, 0), 3.0, P.LACIVERT)
			c.draw_dashed_line(Vector2(5, -7), Vector2(5, 7), Color("#8a6410"), 1.4, 2.0)
			_yildiz(c, Vector2(-3, 0), 5.5, Color("#8a6410"))
		"krampon":
			_cokgen(c, [Vector2(-12, -8), Vector2(-4, -8), Vector2(0, -2), Vector2(9, 1), Vector2(13, 5), Vector2(13, 8), Vector2(-12, 8)], P.MERCAN)
			c.draw_line(Vector2(-12, 8), Vector2(13, 8), P.KREM, 2.0)
			for x: float in [-9.0, -4.0, 4.0, 9.0]:
				c.draw_rect(Rect2(x - 1.2, 9, 2.4, 4), P.KUM)
			for i in 3:
				c.draw_line(Vector2(-3 + i * 3.4, -4.5 + i * 2.0), Vector2(-6 + i * 3.4, -1.5 + i * 2.0), P.KREM, 1.5)
		"sut":
			for i in 3:
				c.draw_line(Vector2(-14, 9 - i * 5), Vector2(-3 - i, 5 - i * 4), Color(P.VURGU, 0.9 - i * 0.2), 2.4)
			_top(c, Vector2(5, -3), 9.0)
		"kaleci":
			c.draw_rect(Rect2(-13, -11, 26, 2.4), P.KREM)
			c.draw_rect(Rect2(-13, -11, 2.4, 24), P.KREM)
			c.draw_rect(Rect2(10.6, -11, 2.4, 24), P.KREM)
			for i in 4:
				c.draw_line(Vector2(-7 + i * 4.6, -8), Vector2(-7 + i * 4.6, 13), Color(1, 1, 1, 0.22), 1.0)
			c.draw_line(Vector2(-7, 9), Vector2(2, -2), Color("#5fd07a"), 5.0)
			c.draw_circle(Vector2(-8.5, 10), 3.0, Color("#e8b48c"))
			_top(c, Vector2(5.5, -5), 4.6)
		"dizlik":
			c.draw_rect(Rect2(-6, -14, 12, 28), Color("#c98d62"))
			c.draw_rect(Rect2(-9, -7, 18, 15), P.DENIZ)
			c.draw_circle(Vector2(0, 0.5), 5.4, P.LACIVERT)
			c.draw_circle(Vector2(0, 0.5), 3.4, P.LACIVERT_ACIK)
			c.draw_rect(Rect2(-9, -9, 18, 2.4), P.KREM)
			c.draw_rect(Rect2(-9, 7.4, 18, 2.4), P.KREM)
		"miknatis":
			c.draw_arc(Vector2(0, -1), 8.0, PI, TAU, 20, P.MERCAN, 6.0)
			c.draw_rect(Rect2(-11, -1, 6, 8), P.MERCAN)
			c.draw_rect(Rect2(5, -1, 6, 8), P.MERCAN)
			c.draw_rect(Rect2(-11, 7, 6, 5), P.KREM)
			c.draw_rect(Rect2(5, 7, 6, 5), P.KREM)
			_top(c, Vector2(0, 9), 4.0)
		"vole":
			c.draw_rect(Rect2(-11, -13, 20, 26), P.DENIZ)
			c.draw_rect(Rect2(-8, -11, 18, 24), P.KREM)
			c.draw_line(Vector2(-5, 8), Vector2(1, 1), P.LACIVERT, 2.4)
			c.draw_line(Vector2(1, 1), Vector2(6, -5), P.LACIVERT, 2.4)
			c.draw_line(Vector2(1, 1), Vector2(-4, -1), P.LACIVERT, 2.0)
			c.draw_circle(Vector2(-6, 9), 2.2, P.LACIVERT)
			c.draw_circle(Vector2(6, -8), 2.6, P.MERCAN)
		"mangal":
			c.draw_line(Vector2(-6, 6), Vector2(-9, 14), P.KUM_KOYU, 2.0)
			c.draw_line(Vector2(6, 6), Vector2(9, 14), P.KUM_KOYU, 2.0)
			_cokgen(c, [Vector2(-13, -1), Vector2(13, -1), Vector2(9, 8), Vector2(-9, 8)], Color("#3a4258"))
			for x: float in [-8.0, -2.5, 3.0, 8.5]:
				c.draw_circle(Vector2(x, -2.5), 3.2, P.KOR)
				c.draw_circle(Vector2(x, -3), 1.6, P.VURGU)
			for x: float in [-5.0, 1.0, 6.0]:
				c.draw_line(Vector2(x, -7), Vector2(x + 1.5, -12), Color(P.KOR, 0.6), 1.6)
		"fitil":
			c.draw_circle(Vector2(-2, 3), 10.0, Color("#2b3550"))
			c.draw_circle(Vector2(-5, 0), 2.6, Color(1, 1, 1, 0.35))
			c.draw_arc(Vector2(8, -5), 6.0, PI * 0.9, PI * 1.7, 10, P.KUM, 2.0)
			_yildiz(c, Vector2(11, -10), 5.0, P.KOR)
			_yildiz(c, Vector2(11, -10), 2.8, P.VURGU)
		"karpuz":
			c.draw_circle(Vector2.ZERO, 12.0, Color("#5fae4c"))
			for i in 5:
				var x := -9.0 + i * 4.5
				var h := sqrt(maxf(0.0, 132.0 - x * x))
				c.draw_line(Vector2(x, -h), Vector2(x, h), Color("#22602f"), 2.0)
			c.draw_line(Vector2(0, -12), Vector2(3, -15), Color("#7a5a2c"), 2.0)
		"disko":
			c.draw_line(Vector2(0, -15), Vector2(0, -11), P.KUM, 1.4)
			c.draw_circle(Vector2(0, 1), 12.0, Color("#6f7fa8"))
			for y in 6:
				for x in 6:
					var m := Vector2(-10 + x * 4.0, -9 + y * 4.0)
					if m.distance_to(Vector2(0, 1)) < 10.5:
						c.draw_rect(Rect2(m - Vector2(1.6, 1.6), Vector2(3.2, 3.2)), [Color("#dfe8ff"), Color("#9fb4e6"), Color("#ffc4e0"), Color("#a8f0e4")][(x * 3 + y * 5) % 4])
			_yildiz(c, Vector2(-7, -7), 4.0, Color.WHITE)
		"bant", "tac":
			c.draw_circle(Vector2(0, 3), 10.0, Color("#d99f72"))
			c.draw_arc(Vector2(0, 3), 8.6, PI * 1.05, PI * 1.95, 16, Color("#4a2e1a"), 5.0)
			if id == "bant":
				c.draw_rect(Rect2(-10, -3, 20, 4.4), P.VURGU)
				_cokgen(c, [Vector2(9, -2), Vector2(14, -6), Vector2(14, 2)], P.VURGU)
			else:
				_cokgen(c, [Vector2(-9, -4), Vector2(-10, -14), Vector2(-5, -9), Vector2(0, -15), Vector2(5, -9), Vector2(10, -14), Vector2(9, -4)], P.VURGU)
				for x: float in [-5.0, 0.0, 5.0]:
					c.draw_circle(Vector2(x, -6.4), 1.3, P.MERCAN)
			c.draw_circle(Vector2(-3.4, 4), 1.2, P.LACIVERT)
			c.draw_circle(Vector2(3.4, 4), 1.2, P.LACIVERT)
		"konfeti":
			_cokgen(c, [Vector2(-13, 13), Vector2(-7, -2), Vector2(3, 8)], P.MERCAN)
			_cokgen(c, [Vector2(-10.4, 6.6), Vector2(-9, 3), Vector2(-3, 9.6), Vector2(-6, 10.6)], P.KREM)
			for k: Array in [[-3, -8, 0], [3, -3, 1], [8, 3, 2], [2, -12, 2], [9, -8, 0], [13, -2, 1], [6, -13, 1], [12, 8, 0]]:
				c.draw_rect(Rect2(k[0] - 1.5, k[1] - 1.5, 3, 3), [P.VURGU, Color("#5fd07a"), P.DENIZ.lightened(0.3)][k[2]])
		"fiskiye":
			c.draw_rect(Rect2(-3, 4, 6, 10), P.KREM)
			for i in 7:
				var y := Vector2.UP.rotated((i - 3) * 0.3)
				var u := 15.0 - absf(i - 3) * 1.6
				c.draw_line(Vector2(0, 4) + y * 3.0, Vector2(0, 4) + y * u, [P.VURGU, P.KOR][i % 2], 1.8)
				c.draw_circle(Vector2(0, 4) + y * (u + 1.4), 1.3, P.VURGU)
		"altin":
			var f := Color("#efb52a")
			_cokgen(c, [Vector2(-6, -11), Vector2(6, -11), Vector2(14, -6), Vector2(10, 0), Vector2(7, -2), Vector2(7, 12), Vector2(-7, 12), Vector2(-7, -2), Vector2(-10, 0), Vector2(-14, -6)], f)
			c.draw_arc(Vector2(0, -11), 3.6, 0, PI, 10, P.LACIVERT, 1.6)
			_yildiz(c, Vector2(0, 2), 4.6, P.LACIVERT)
	c.draw_set_transform(Vector2.ZERO)
