extends RefCounted
## Bir takımın yapay zekâsı. Mac.Komut üretir; insan girdisiyle aynı arayüzü kullanır.
## Hareket her kare güncellenir (ucuz), kararlar (pas, şut, müdahale) zorluk seviyesine bağlı aralıklarla verilir.

const Mac = preload("res://scripts/sim/mac.gd")

const AYARLAR := [
	# kolay
	{"tepki": 0.34, "hiz": 0.80, "sut_mesafe": 9.0, "kaleci_atla": 0.55, "kaleci_tepki": 0.32, "kayma": 0.05, "pas_akli": 0.4, "kos": 0.3},
	# orta
	{"tepki": 0.22, "hiz": 0.90, "sut_mesafe": 11.0, "kaleci_atla": 0.75, "kaleci_tepki": 0.24, "kayma": 0.12, "pas_akli": 0.7, "kos": 0.6},
	# zor
	{"tepki": 0.13, "hiz": 0.98, "sut_mesafe": 12.5, "kaleci_atla": 0.85, "kaleci_tepki": 0.2, "kayma": 0.2, "pas_akli": 1.0, "kos": 0.85},
]

var mac
var takim := 0
var ayar: Dictionary
var zorluk := 1
var rng := RandomNumberGenerator.new()
var _karar_sayac := {}        # oyuncu no -> sonraki karara kalan süre
var _kaleci_bekle := 0.0
var _kaleci_atladi := false
var _kovalayan := -1
var _kapatan := -1
var _sut_saati := 0.0          # rakip şut çektiğinden beri geçen süre (kaleci tepkisi)

func _init(m, t: int, z: int = 1, tohum: int = 7) -> void:
	mac = m
	takim = t
	zorluk = clampi(z, 0, 2)
	ayar = AYARLAR[zorluk]
	rng.seed = tohum + t * 101
	for o in mac.oyuncular:
		if o.takim == t:
			_karar_sayac[o.no] = rng.randf() * ayar["tepki"]

# ---------------- tahmin yardımcıları ----------------

## Topun t saniye sonra yerdeki konumu (yer sürtünmesiyle yaklaşık).
func top_tahmin(t: float) -> Vector2:
	var p: Vector2 = mac.top_yer()
	var v := Vector2(mac.top.hiz.x, mac.top.hiz.z)
	if mac.top.sahip >= 0:
		return p + v * minf(t, 0.4)
	var s := v.length()
	if s < 0.05:
		return p
	var a := float(mac.zemin[0]) + float(mac.zemin[1]) * s * 0.5
	var t_dur := s / a
	var tt := minf(t, t_dur)
	var d := s * tt - 0.5 * a * tt * tt
	var q := p + v / s * d
	q.x = clampf(q.x, -Mac.SAHA_X + 0.3, Mac.SAHA_X - 0.3)
	q.y = clampf(q.y, -Mac.SAHA_Z + 0.3, Mac.SAHA_Z - 0.3)
	return q

## Oyuncunun topa yetişme süresi ve buluşma noktası.
func yetisme(o) -> Array:
	var hiz: float = Mac.HIZ_KOSU * ayar["hiz"]
	var t := 0.0
	var nokta: Vector2 = mac.top_yer()
	for i in 4:
		nokta = top_tahmin(t)
		t = o.konum.distance_to(nokta) / hiz
	# havadaki top yere inene kadar beklemek gerekir
	if mac.top.konum.y > 1.0 and mac.top.sahip < 0:
		var vy: float = mac.top.hiz.y
		var y: float = mac.top.konum.y
		var inis := (vy + sqrt(maxf(vy * vy + 2.0 * Mac.YERCEKIMI * (y - 0.9), 0.0))) / Mac.YERCEKIMI
		t = maxf(t, inis)
	return [t, nokta]

## Takımın topa en hızlı yetişecek saha oyuncusu (insanın seçimi için de kullanılır).
func en_iyi_kovalayan(haric: int = -1) -> int:
	var en := -1
	var en_t := INF
	for o in mac.oyuncular:
		if o.takim != takim or o.kaleci or o.no == haric or o.durum == "sendele" or not o.aktif:
			continue
		var t: float = yetisme(o)[0]
		if o.no == _kovalayan:
			t -= 0.15   # kararsız gidip gelmeyi önler
		if t < en_t:
			en_t = t
			en = o.no
	return en

func _rakip_baski(o) -> float:
	var en := INF
	for r in mac.oyuncular:
		if r.takim != o.takim and not r.kaleci and r.aktif:
			en = minf(en, r.konum.distance_to(o.konum))
	return en

# ---------------- ana döngü ----------------

## Bu karenin komutları. insan_no: bu takımda insanın kontrol ettiği oyuncu (atlanır).
func komutlar(dt: float, insan_no: Array = []) -> Dictionary:
	var sonuc := {}
	if mac.durum != "oyun":
		return sonuc
	_sut_saati += dt
	for ol in mac.olaylar:
		if ol["tur"] in ["sut", "vole", "rovesata", "asirt"] and mac.oyuncular[ol["oyuncu"]].takim != takim:
			_sut_saati = 0.0
	var st: int = mac.sahip_takim()
	if st != takim:
		_kovalayan = en_iyi_kovalayan()
		_kapatan = _ikinci_adam(_kovalayan)
	else:
		_kovalayan = -1
		_kapatan = -1
	for o in mac.oyuncular:
		if o.takim != takim or o.no in insan_no or not o.aktif:
			continue
		_karar_sayac[o.no] = _karar_sayac.get(o.no, 0.0) - dt
		var karar: bool = _karar_sayac[o.no] <= 0.0
		if karar:
			_karar_sayac[o.no] = ayar["tepki"] * rng.randf_range(0.7, 1.3)
		var k := Mac.Komut.new()
		if o.kaleci:
			_kaleci(o, k, dt)
		elif mac.top.sahip == o.no:
			_topla(o, k, karar)
		elif st == takim:
			_destek(o, k)
		elif o.no == _kovalayan:
			_kovala(o, k, karar)
		elif o.no == _kapatan:
			_kapat(o, k)
		else:
			_dizilis(o, k, false)
		if not o.kaleci:
			k.hareket *= ayar["hiz"]
		sonuc[o.no] = k
	return sonuc

func _ikinci_adam(haric: int) -> int:
	var en := -1
	var en_d := INF
	for o in mac.oyuncular:
		if o.takim != takim or o.kaleci or o.no == haric or not o.aktif:
			continue
		var d: float = o.konum.distance_to(mac.top_yer())
		if d < en_d:
			en_d = d
			en = o.no
	return en

func _git(o, k, hedef: Vector2, yavas_yaricap: float = 1.2) -> void:
	var fark: Vector2 = hedef - o.konum
	var d := fark.length()
	if d < 0.15:
		k.hareket = Vector2.ZERO
		return
	k.hareket = fark / d * clampf(d / yavas_yaricap, 0.0, 1.0)

# ---------------- topu olan oyuncu ----------------

func _topla(o, k, karar: bool) -> void:
	var s := Mac.hucum_yonu(takim)
	var kale := Mac.rakip_kale(takim)
	var dk: float = o.konum.distance_to(kale)
	var baski := _rakip_baski(o)
	var kaleci = mac.kaleci_of(1 - takim)
	# sürme yönü: kaleye doğru, öndeki rakiplerden kaçarak
	var hedef := kale + Vector2(-s * 3.0, clampf(o.konum.y * 0.4, -3.0, 3.0))
	var yon: Vector2 = (hedef - o.konum).normalized()
	var kacis := Vector2.ZERO
	for r in mac.oyuncular:
		if r.takim == takim or not r.aktif:
			continue
		var f: Vector2 = o.konum - r.konum
		var d := f.length()
		if d < 4.0 and d > 0.01 and (r.konum - o.konum).dot(yon) > -0.5:
			kacis += f / d * (4.0 - d) / 4.0 * (0.4 if r.kaleci else 1.0)
	# duvardan uzak dur
	if absf(o.konum.y) > Mac.SAHA_Z - 2.5:
		kacis.y -= signf(o.konum.y) * 0.8
	var son := (yon + kacis * 1.1).normalized()
	k.hareket = son
	k.kos = baski > 2.5 and rng.randf() < ayar["kos"] + 0.3
	if not karar:
		return
	# şut
	var kaleci_z: float = kaleci.konum.y if kaleci != null else 0.0
	var aci_iyi: bool = absf(o.konum.y) < Mac.KALE_Z + dk * 0.55
	var kor: bool = mac.zincir >= Mac.ZINCIR_KOR and mac.zincir_takim == takim
	if dk < ayar["sut_mesafe"] * (1.5 if kor else 1.0) and aci_iyi:
		var serit := _serit_kapali(o.konum, kale)
		if serit < 1 or dk < 6.0 or rng.randf() < 0.25:
			k.nisan = Vector2(0, -signf(kaleci_z - o.konum.y * 0.15 + rng.randf_range(-0.5, 0.5)))
			k.sut_guc = clampf(0.45 + dk / 18.0 + rng.randf_range(-0.1, 0.1), 0.4, 1.0)
			return
	# kaleci çıktıysa aşırt
	if kaleci != null and dk < 14.0 and dk > 6.0 and absf(kaleci.konum.x - kale.x) > 3.5 and rng.randf() < 0.5:
		k.asirt = true
		return
	# baskı altında ya da daha iyi yerdeki arkadaşa pas
	var h: Dictionary = mac.pas_hedefi(o, Vector2(s, 0), false)
	var h_ara: Dictionary = mac.pas_hedefi(o, Vector2(s, 0), true)
	var pas_istek := 0.0
	if baski < 1.7:
		pas_istek = 0.75
	elif baski < 3.0:
		pas_istek = 0.25
	else:
		pas_istek = 0.06 + 0.08 * ayar["pas_akli"]
	# zincir başladıysa kor topa kadar sürdür: yan pasları da değerlendir, daha az nazlan
	var esik := 0.2
	if mac.zincir_takim == takim and mac.zincir > 0 and not kor:
		pas_istek += 0.5 * ayar["pas_akli"]
		esik = -0.1
		for yan in [-1.0, 1.0]:
			var h2: Dictionary = mac.pas_hedefi(o, Vector2(s * 0.3, yan), false)
			if h2["hedef"] != null and h2["puan"] > h["puan"]:
				h = h2
	if h_ara["hedef"] != null and h_ara["puan"] > 1.0 and h_ara["hedef"].konum.x * s > o.konum.x * s:
		if rng.randf() < pas_istek * ayar["pas_akli"] + 0.08:
			k.ara = true
			return
	if h["hedef"] != null and h["puan"] > esik and rng.randf() < pas_istek:
		k.pas = true
		k.nisan = (h["hedef"].konum - o.konum).normalized()

func _serit_kapali(a: Vector2, b: Vector2) -> int:
	var n := 0
	for r in mac.oyuncular:
		if r.takim == takim or r.kaleci or not r.aktif:
			continue
		if Mac._parca_uzaklik(r.konum, a, b) < 1.0:
			n += 1
	return n

# ---------------- topsuz oyun ----------------

func _kovala(o, k, karar: bool) -> void:
	var y: Array = yetisme(o)
	_git(o, k, y[1], 0.4)
	k.kos = true
	var sahip: int = mac.top.sahip
	if karar and sahip >= 0:
		var r = mac.oyuncular[sahip]
		var d: float = r.konum.distance_to(o.konum)
		if not r.kaleci and d > 0.9 and d < 2.2 and rng.randf() < ayar["kayma"]:
			k.mudahale = true
			k.hareket = (r.konum + r.hiz * 0.2 - o.konum).normalized()

## İkinci adam: top ile kendi kalesi arasına girip pas yolunu kapatır.
func _kapat(o, k) -> void:
	var kk := Mac.kendi_kale(takim)
	var top_y: Vector2 = mac.top_yer()
	var hedef := top_y + (kk - top_y).normalized() * 4.5
	_git(o, k, hedef)
	k.kos = top_y.distance_to(kk) < 16.0

func _destek(o, k) -> void:
	_dizilis(o, k, true)

## Mevki noktası: takımın şekli topun konumuna göre kayar.
func _dizilis(o, k, hucum: bool) -> void:
	var s := Mac.hucum_yonu(takim)
	var sira := 0
	for m in mac.oyuncular:
		if m.takim == takim and not m.kaleci and m.no < o.no:
			sira += 1
	var top_y: Vector2 = mac.top_yer()
	var tx := top_y.x * s    # topun hücum yönündeki konumu
	var yer: Vector2
	if hucum:
		match sira:
			0: yer = Vector2(clampf(tx - 9.0, -13.0, 4.0), top_y.y * 0.3)
			1: yer = Vector2(clampf(tx + 5.0, -4.0, 15.0), -6.5 if top_y.y > -2.0 else 2.5)
			_: yer = Vector2(clampf(tx + 8.0, 0.0, 16.0), 4.0 if top_y.y < 2.0 else -2.5)
	else:
		match sira:
			0: yer = Vector2(clampf(tx - 6.0, -16.0, -4.0), top_y.y * 0.35)
			1: yer = Vector2(clampf(tx - 3.0, -13.0, 6.0), -5.0 + top_y.y * 0.3)
			_: yer = Vector2(clampf(tx - 1.0, -10.0, 8.0), 5.0 + top_y.y * 0.3)
	var hedef := Vector2(yer.x * s, clampf(yer.y, -Mac.SAHA_Z + 1.5, Mac.SAHA_Z - 1.5))
	o.ev = hedef
	_git(o, k, hedef, 2.0)
	k.kos = o.konum.distance_to(hedef) > 5.0

# ---------------- kaleci ----------------

func _kaleci(o, k, dt: float) -> void:
	var s := Mac.hucum_yonu(takim)
	var kk := Mac.kendi_kale(takim)
	var top_y: Vector2 = mac.top_yer()
	if mac.kaleci_tutuyor(takim):
		_kaleci_bekle += dt
		k.hareket = Vector2.ZERO
		if _kaleci_bekle > 0.9:
			_kaleci_bekle = 0.0
			k.pas = true
			var h: Dictionary = mac.pas_hedefi(o, Vector2(s, 0), false)
			k.nisan = (h["nokta"] - o.konum).normalized()
		return
	_kaleci_bekle = 0.0
	if o.durum == "normal":
		_kaleci_atladi = false
	# şut geliyor mu? (tepki süresi dolana kadar kaleci şutu "görmez")
	var v := Vector2(mac.top.hiz.x, mac.top.hiz.z)
	var gelen: bool = mac.top.sahip < 0 and v.x * s < -7.0 and _sut_saati >= ayar["kaleci_tepki"]
	if gelen:
		var t_k: float = (o.konum.x - top_y.x) / v.x
		if t_k > 0.0 and t_k < 1.2:
			var z_k := top_y.y + v.y * t_k
			var t_cizgi: float = (kk.x - top_y.x) / v.x
			var z_cizgi := top_y.y + v.y * t_cizgi
			if absf(z_cizgi) < Mac.KALE_Z + 0.5:
				var fark = z_k - o.konum.y
				if absf(fark) > 0.6 and t_k < 0.5 and not _kaleci_atladi:
					_kaleci_atladi = true
					if rng.randf() < ayar["kaleci_atla"]:
						k.atla_z = z_k
				k.hareket = Vector2(0, signf(fark) * minf(absf(fark) * 3.0, 1.0))
				return
	# serbest top ceza sahasında ve yakınsa çık
	var d_kale := top_y.distance_to(kk)
	if mac.top.sahip < 0 and d_kale < 6.5 and v.length() < 9.0:
		_git(o, k, top_y, 0.3)
		return
	# açıyı kapat: kale ile top arasındaki doğruda, kaleden biraz önde
	var cikis := clampf(2.4 - d_kale * 0.05, 0.9, 2.2)
	var yon := (top_y - kk).normalized()
	var hedef := kk + yon * cikis
	hedef.y = clampf(hedef.y, -Mac.KALE_Z * 0.8, Mac.KALE_Z * 0.8)
	_git(o, k, hedef, 0.6)
