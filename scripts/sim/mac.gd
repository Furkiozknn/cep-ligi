extends RefCounted
## Maç simülasyonu: top fiziği, oyuncu hareketi, topa sahip olma, vuruşlar, gol, maç akışı.
## Görselden tamamen bağımsızdır; pencere açmadan test edilir ve hızlandırılmış koşturulabilir.
## Koordinatlar: x saha boyu (takım 0 +x yönüne hücum eder), y yükseklik, z saha eni.
## Oyuncular yerde Vector2(x, z) ile tutulur.

const SAHA_X := 20.0           # yarı uzunluk
const SAHA_Z := 12.0           # yarı genişlik
const KALE_Z := 2.6            # kale ağzının yarı genişliği
const KALE_Y := 2.1            # üst direk yüksekliği
const KALE_DERIN := 1.4
const TOP_R := 0.22
const DIREK_R := 0.07
const YERCEKIMI := 18.0
const YER_SURTUNME := 2.6      # sabit yavaşlama (m/s²)
const YER_SURUKLE := 0.28      # hıza orantılı yavaşlama (1/s)
## Stadyum zeminleri topun davranışını değiştirir: [sabit yavaşlama, hızla yavaşlama, yerden sekme, duvardan sekme]
const ZEMINLER := [
	[YER_SURTUNME, YER_SURUKLE, SEKME, DUVAR_SEKME],   # mahalle: çim
	[1.5, 0.19, 0.46, 0.7],                            # yayla: donmuş kar, top uzun kayar
	[4.2, 0.36, 0.28, 0.6],                            # sahil: kum, top çabuk durur, az seker
	[2.2, 0.25, 0.72, 0.88],                           # çatı: sert zemin, top çok seker
]
const HAVA_SURUKLE := 0.05
const SEKME := 0.52
const DUVAR_SEKME := 0.7
const OYUNCU_R := 0.42
const HIZ := 6.0
const HIZ_KOSU := 8.2
const HIZ_TOPLA := 5.6
const HIZ_TOPLA_KOSU := 7.4
const IVME := 32.0
const KONTROL_MESAFE := 0.78
const KALECI_MENZIL := 0.5
const KALECI_ATLAYIS_MENZIL := 0.7
const KAZANAN_GOL := 3
const KALECI_HIZ := 4.2
const ATLAYIS_HIZ := 4.2
const DT := 1.0 / 60.0

var zemin: Array = ZEMINLER[0]
# Pas zinciri: rakip kapmadan art arda ZINCIR_KOR isabetli pas topu kor yapar; o şut daha sert ve isabetlidir.
const ZINCIR_KOR := 3
const ZINCIR_PAS_BOY := 3.0    # daha kısa paslar zinciri uzatmaz
const ZINCIR_SURE := 8.0       # bu kadar pas gelmezse top bir kademe soğur
const KOR_HIZ := 1.15
const KOR_SAPMA := 0.6

class Komut:
	var hareket := Vector2.ZERO   # istenen yön ve şiddet (0..1)
	var kos := false
	var pas := false              # tek karelik basış
	var ara := false
	var asirt := false
	var sut_guc := 0.0            # >0: bu karede şut (0..1 güç)
	var mudahale := false         # topsuzken kayarak müdahale
	var degistir := false         # oyuncu değiştir (yalnız insan)
	var atla_z := INF             # kaleci: bu z'ye atla
	var nisan := Vector2.ZERO     # pas/şut yönü tercihi (insan girdisi)

class Oyuncu:
	var no := 0
	var takim := 0
	var kaleci := false
	var forma_no := 0
	var konum := Vector2.ZERO
	var hiz := Vector2.ZERO
	var yon := Vector2.RIGHT
	var durum := "normal"         # normal, kayma, sendele, atlayis, tutus
	var durum_sure := 0.0
	var bekleme := 0.0            # vuruştan sonra topu yeniden alamama süresi
	var koruma := 0.0             # top yeni alındıysa kısa süre çalınamaz
	var ev := Vector2.ZERO        # yapay zekânın mevki noktası
	var kosu_faz := 0.0           # görsel: koşu döngüsü
	var vurus_anim := 0.0         # görsel: 1 -> 0 vuruş hareketi
	var vurus_tur := ""
	var atlayis_yon := 0.0
	var insan := -1               # kontrol eden insan (-1 = yapay zekâ)
	var aktif := true             # antrenmanda sahada olmayan oyuncular false

class Top:
	var konum := Vector3(0, TOP_R, 0)
	var hiz := Vector3.ZERO
	var sahip := -1
	var son_dokunan := -1
	var donus := 0.0              # görsel: yuvarlanma açısı

var oyuncular: Array = []
var top := Top.new()
var skor := [0, 0]
var durum := "santra"            # santra, oyun, gol, bitti
var durum_sure := 0.0
var sure := 0.0                   # oynanan süre (sn)
var santra_takim := 0
var son_golcu := -1
var son_gol_takim := -1
var olaylar: Array = []           # bu karede olanlar (görsel ve ses için)
var istatistik := {"sut": [0, 0], "isabet": [0, 0], "pas": [0, 0], "pas_ok": [0, 0], "kurtaris": [0, 0], "topa_sahip": [0.0, 0.0], "mudahale": [0, 0], "kor_sut": [0, 0], "kor_gol": [0, 0]}
var rng := RandomNumberGenerator.new()
var kazanan_gol := 0               # >0: bu gole ulaşan kazanır
var sure_sinir := 150.0            # >0: süre dolunca biter; berabereyse altın gol
var altin_gol := false
var mod := "mac"                  # mac, antrenman, serbest
var zincir := 0                    # art arda isabetli pas (0..ZINCIR_KOR)
var zincir_takim := -1
var zincir_t := 0.0
var kor_sut := false               # havadaki top kor şutla mı gidiyor
## Marketten gelen takım güçleri; boşken iki takım eşittir. kos, sut, kaleci, kontrol: çarpan. dizlik, vole, mangal, fitil: varsa işler.
## uzatma: takım gerideyken süre biterse bir kez eklenecek saniye.
var takviye := [{}, {}]
var _bekleyen_pas := {}           # pas atan takım ve hedef (isabetli pas sayımı için)

func _init(tohum: int = 1, takim_boyu: int = 4) -> void:
	rng.seed = tohum
	var no := 0
	for t in 2:
		for i in takim_boyu:
			var o := Oyuncu.new()
			o.no = no
			o.takim = t
			o.kaleci = i == 0
			o.forma_no = [1, 4, 8, 9, 7, 10][i] if i < 6 else i + 1
			oyuncular.append(o)
			no += 1
	santra_kur(0)

# ---------------- yardımcılar ----------------

static func hucum_yonu(takim: int) -> float:
	return 1.0 if takim == 0 else -1.0

## Takımın hücum ettiği kalenin merkezi (yerde).
static func rakip_kale(takim: int) -> Vector2:
	return Vector2(SAHA_X * hucum_yonu(takim), 0.0)

static func kendi_kale(takim: int) -> Vector2:
	return Vector2(-SAHA_X * hucum_yonu(takim), 0.0)

func top_yer() -> Vector2:
	return Vector2(top.konum.x, top.konum.z)

func takim_oyunculari(takim: int, kaleci_dahil: bool = true) -> Array:
	var l := []
	for o in oyuncular:
		if o.takim == takim and (kaleci_dahil or not o.kaleci):
			l.append(o)
	return l

func kaleci_of(takim: int) -> Oyuncu:
	for o in oyuncular:
		if o.takim == takim and o.kaleci:
			return o
	return null

func sahip_takim() -> int:
	return -1 if top.sahip < 0 else oyuncular[top.sahip].takim

func _g(takim: int, ad: String) -> float:
	return float(takviye[takim].get(ad, 1.0))

func _olay(tur: String, veri: Dictionary = {}) -> void:
	veri["tur"] = tur
	olaylar.append(veri)

# ---------------- maç akışı ----------------

## Santra dizilişi: her takım kendi yarı sahasında, santra yapan takımın bir oyuncusu ortada topla.
func santra_kur(takim: int) -> void:
	santra_takim = takim
	durum = "santra"
	durum_sure = 1.4
	top.konum = Vector3(0, TOP_R, 0)
	top.hiz = Vector3.ZERO
	top.sahip = -1
	_zincir_kes()
	var dizilis := [Vector2(-SAHA_X + 1.0, 0), Vector2(-9.0, 0), Vector2(-4.5, -6.0), Vector2(-4.0, 6.0), Vector2(-7, -3), Vector2(-7, 3)]
	for o in oyuncular:
		var sira := 0
		for k in oyuncular:
			if k.takim == o.takim and k.no < o.no:
				sira += 1
		if not o.aktif:
			continue
		var d: Vector2 = dizilis[mini(sira, dizilis.size() - 1)]
		var s := hucum_yonu(o.takim)
		o.konum = Vector2(d.x * s, d.y * s)
		o.hiz = Vector2.ZERO
		o.yon = Vector2(s, 0)
		o.durum = "normal"
		o.bekleme = 0.0
		o.ev = o.konum
	# santra yapan takımın forveti topun başında
	var forvet: Oyuncu = takim_oyunculari(takim, false)[-1]
	forvet.konum = Vector2(-0.55 * hucum_yonu(takim), 0)
	forvet.yon = Vector2(hucum_yonu(takim), 0)

## Bir simülasyon adımı. komutlar: oyuncu no -> Komut (eksik olan oyuncu durur).
func adim(komutlar: Dictionary, dt: float = DT) -> void:
	olaylar.clear()
	durum_sure -= dt
	match durum:
		"santra":
			if durum_sure <= 0.0:
				durum = "oyun"
				var forvet: Oyuncu = takim_oyunculari(santra_takim, false)[-1]
				_sahiplen(forvet)
				_olay("duduk")
			return
		"gol":
			_top_fizigi(dt)
			_oyuncular_hareket(_kutlama_komutlari(), dt)
			if durum_sure <= 0.0:
				if altin_gol or (kazanan_gol > 0 and (skor[0] >= kazanan_gol or skor[1] >= kazanan_gol)):
					durum = "bitti"
					_olay("bitis")
				else:
					santra_kur(0 if mod == "antrenman" else 1 - son_gol_takim)
			return
		"bitti":
			_oyuncular_hareket({}, dt)
			return
	sure += dt
	if sure_sinir > 0.0 and sure >= sure_sinir and not altin_gol:
		var geride := 0 if skor[0] < skor[1] else 1
		if skor[0] != skor[1] and takviye[geride].has("uzatma"):
			sure_sinir += float(takviye[geride]["uzatma"])
			takviye[geride].erase("uzatma")
			_olay("uzatma", {"takim": geride})
		elif skor[0] != skor[1]:
			durum = "bitti"
			_olay("bitis")
			return
		else:
			altin_gol = true
			_olay("altin_gol")
	if zincir > 0:
		zincir_t -= dt * (0.5 if takviye[zincir_takim].has("mangal") else 1.0)
		if zincir_t <= 0.0:
			zincir -= 1
			zincir_t = ZINCIR_SURE * 0.5
	var st := sahip_takim()
	if st >= 0:
		istatistik["topa_sahip"][st] += dt
	_eylemler(komutlar)
	_oyuncular_hareket(komutlar, dt)
	_sahiplik(dt)
	_top_fizigi(dt)
	_kaleciler(dt)
	_gol_kontrol()

# ---------------- eylemler ----------------

func _eylemler(komutlar: Dictionary) -> void:
	for o in oyuncular:
		var k: Komut = komutlar.get(o.no)
		if k == null or o.durum == "sendele" or o.durum == "kayma":
			continue
		if o.kaleci and k.atla_z != INF and o.durum == "normal":
			o.durum = "atlayis"
			o.durum_sure = 0.55
			o.atlayis_yon = signf(k.atla_z - o.konum.y)
			_olay("atlayis", {"oyuncu": o.no})
		var sahip = top.sahip == o.no
		if sahip and o.kaleci and (k.sut_guc > 0.0 or k.pas or k.ara or k.asirt):
			kaleci_birak(o)
		if sahip:
			if k.sut_guc > 0.0:
				sut(o, k.sut_guc, k.nisan)
			elif k.asirt:
				asirt(o, k.nisan)
			elif k.ara:
				pas_at(o, k.nisan, true)
			elif k.pas:
				pas_at(o, k.nisan, false)
		else:
			# havadaki topa vole / röveşata
			if k.sut_guc > 0.0 and _vole_mumkun(o):
				vole(o, k.sut_guc, k.nisan)
			elif k.mudahale and not o.kaleci and o.durum == "normal":
				o.durum = "kayma"
				o.durum_sure = 0.42
				var d = k.hareket.normalized() if k.hareket.length() > 0.2 else o.yon
				o.yon = d
				o.hiz = d * 10.5
				_olay("kayma", {"oyuncu": o.no})

func _vole_mumkun(o: Oyuncu) -> bool:
	var d := o.konum.distance_to(top_yer())
	return top.sahip < 0 and top.konum.y > 0.75 and top.konum.y < 2.4 and d < (1.75 if takviye[o.takim].has("vole") else 1.35) and o.bekleme <= 0.0

func _birak(o: Oyuncu) -> void:
	if top.sahip == o.no:
		top.sahip = -1
	o.bekleme = 0.28
	top.son_dokunan = o.no

func _vurus_anim(o: Oyuncu, tur: String) -> void:
	o.vurus_anim = 1.0
	o.vurus_tur = tur

## Pas hedefi seçimi. Dönen: {"hedef": Oyuncu ya da null, "nokta": Vector2, "puan": float}
func pas_hedefi(o: Oyuncu, nisan: Vector2, ara: bool) -> Dictionary:
	var s := hucum_yonu(o.takim)
	var istek := nisan.normalized() if nisan.length() > 0.3 else (o.yon * 0.6 + Vector2(s, 0) * 0.4).normalized()
	var en_iyi := {"hedef": null, "nokta": o.konum + istek * 8.0, "puan": -INF}
	for m in oyuncular:
		if m.takim != o.takim or m.no == o.no or not m.aktif:
			continue
		var nokta: Vector2 = m.konum
		if ara and not m.kaleci:
			var kosu = Vector2(s, 0) * 0.7 + (m.hiz.normalized() * 0.5 if m.hiz.length() > 1.0 else Vector2.ZERO)
			nokta = m.konum + kosu.normalized() * 4.5
			nokta.x = clampf(nokta.x, -SAHA_X + 1.5, SAHA_X - 1.5)
			nokta.y = clampf(nokta.y, -SAHA_Z + 1.0, SAHA_Z - 1.0)
		var v := nokta - o.konum
		var d := v.length()
		if d < 2.5 or d > 30.0:
			continue
		var yon_puan := v.normalized().dot(istek)
		var serit := 0.0
		for r in oyuncular:
			if r.takim == o.takim or not r.aktif:
				continue
			var yakin := _parca_uzaklik(r.konum, o.konum, nokta)
			if yakin < 1.6:
				serit += (1.6 - yakin) * 0.9
			if r.konum.distance_to(nokta) < 1.5:
				serit += 0.5
		var puan := yon_puan * 1.6 - d * 0.025 - serit + v.x * s * 0.02 - (1.5 if m.kaleci else 0.0)
		if puan > en_iyi["puan"]:
			en_iyi = {"hedef": m, "nokta": nokta, "puan": puan}
	return en_iyi

static func _parca_uzaklik(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Yerden pasın, 'd' metre sonra yaklaşık 'varis' hızıyla ulaşması için ilk hız (top fiziğiyle aynı integrasyon).
static func yer_hizi_bul(d: float, varis: float, zemin: Array = ZEMINLER[0]) -> float:
	var alt := 0.5
	var ust := 40.0
	for i in 22:
		var v0 := (alt + ust) * 0.5
		var v := v0
		var x := 0.0
		var ulasti := false
		for n in 600:
			v = maxf(v - (zemin[0] + zemin[1] * v) * DT, 0.0)
			x += v * DT
			if x >= d:
				ulasti = true
				break
			if v <= 0.0:
				break
		if ulasti and v >= varis:
			ust = v0
		else:
			alt = v0
	return ust

func pas_at(o: Oyuncu, nisan: Vector2, ara: bool) -> void:
	var h := pas_hedefi(o, nisan, ara)
	var nokta: Vector2 = h["nokta"]
	var hedef: Oyuncu = h["hedef"]
	if hedef != null and not ara:
		nokta = hedef.konum + hedef.hiz * clampf(o.konum.distance_to(hedef.konum) / 16.0, 0.1, 0.6)
	var v := nokta - o.konum
	var d := v.length()
	var hiz := yer_hizi_bul(d, 5.0 if ara else 8.5, zemin)
	hiz = clampf(hiz, 6.0, 26.0)
	var yon := v.normalized()
	_birak(o)
	top.hiz = Vector3(yon.x * hiz, 0.0, yon.y * hiz)
	top.konum.y = TOP_R
	o.yon = yon
	_vurus_anim(o, "pas")
	istatistik["pas"][o.takim] += 1
	_bekleyen_pas = {"takim": o.takim, "zaman": sure, "kim": o.no, "yer": o.konum}
	_olay("ara" if ara else "pas", {"oyuncu": o.no, "hedef": hedef.no if hedef != null else -1, "nokta": nokta})

## Şut: güç 0..1. nisan.y (z ekseni) köşe seçer; girdi yoksa uzak direğe.
func sut(o: Oyuncu, guc: float, nisan: Vector2) -> void:
	var kale := rakip_kale(o.takim)
	var z_hedef: float
	if absf(nisan.y) > 0.3:
		z_hedef = signf(nisan.y) * KALE_Z * 0.8
	else:
		z_hedef = -signf(o.konum.y + 0.01) * KALE_Z * 0.55
	var y_hedef := lerpf(0.35, 1.5, guc) + rng.randf_range(-0.2, 0.25)
	var hedef := Vector3(kale.x, y_hedef, z_hedef)
	var hiz := lerpf(15.0, 29.0, guc) * _g(o.takim, "sut")
	# baskı altında ve tam güçte isabet düşer
	var baski := 0.0
	for r in oyuncular:
		if r.aktif and r.takim != o.takim and not r.kaleci and r.konum.distance_to(o.konum) < 2.0:
			baski += 1.0
	var sapma := 0.025 + 0.07 * guc * guc + 0.035 * baski
	if _kor_harca(o):
		hiz *= KOR_HIZ
		sapma *= KOR_SAPMA
	_vur(o, hedef, hiz, sapma)
	_vurus_anim(o, "sut")
	istatistik["sut"][o.takim] += 1
	_olay("sut", {"oyuncu": o.no, "guc": guc, "kor": kor_sut})

## Aşırtma: kaleye yakınsa kalecinin üstünden şut, değilse havadan pas.
func asirt(o: Oyuncu, nisan: Vector2) -> void:
	var kale := rakip_kale(o.takim)
	var d_kale := o.konum.distance_to(kale)
	var hedef_yer: Vector2
	var sut_mu := d_kale < 17.0 and (absf(nisan.x) < 0.3 or signf(nisan.x) == hucum_yonu(o.takim) or nisan.length() < 0.3)
	if sut_mu:
		hedef_yer = Vector2(kale.x - hucum_yonu(o.takim) * 0.6, clampf(o.konum.y * 0.2, -KALE_Z * 0.6, KALE_Z * 0.6))
	else:
		var h := pas_hedefi(o, nisan, false)
		hedef_yer = h["nokta"]
	var d := o.konum.distance_to(hedef_yer)
	var t := 0.7 + d * 0.05
	var yon := (hedef_yer - o.konum).normalized()
	var yatay := d / t
	var vy := YERCEKIMI * t * 0.5 + (0.6 if sut_mu else 0.0)
	_birak(o)
	top.hiz = Vector3(yon.x * yatay, vy, yon.y * yatay)
	o.yon = yon
	_vurus_anim(o, "asirt")
	if sut_mu:
		istatistik["sut"][o.takim] += 1
	else:
		istatistik["pas"][o.takim] += 1
		_bekleyen_pas = {"takim": o.takim, "zaman": sure, "kim": o.no, "yer": o.konum}
	_olay("asirt", {"oyuncu": o.no, "sut": sut_mu, "nokta": hedef_yer})

## Havadaki topa vuruş: kaleye sırtı dönükse röveşata, değilse vole.
func vole(o: Oyuncu, guc: float, nisan: Vector2) -> void:
	var kale := rakip_kale(o.takim)
	var kaleye := (kale - o.konum).normalized()
	var rovesata := o.yon.dot(kaleye) < -0.1
	var hedef := Vector3(kale.x, rng.randf_range(0.5, 1.8), clampf(nisan.y * KALE_Z, -KALE_Z * 0.8, KALE_Z * 0.8))
	var kor := _kor_harca(o)
	_vur(o, hedef, lerpf(18.0, 27.0, guc) * _g(o.takim, "sut") * (KOR_HIZ if kor else 1.0),
		(0.06 if rovesata else 0.05) * (KOR_SAPMA if kor else 1.0) * (0.6 if takviye[o.takim].has("vole") else 1.0))
	_vurus_anim(o, "rovesata" if rovesata else "vole")
	istatistik["sut"][o.takim] += 1
	_olay("rovesata" if rovesata else "vole", {"oyuncu": o.no, "kor": kor})

func pas_yolda(takim: int) -> bool:
	return not _bekleyen_pas.is_empty() and _bekleyen_pas["takim"] == takim and sure - float(_bekleyen_pas["zaman"]) < 2.5

func _zincir_kes() -> void:
	zincir = 0
	zincir_takim = -1
	kor_sut = false

## Top kor ise bu şut onu harcar.
func _kor_harca(o: Oyuncu) -> bool:
	var kor := zincir >= ZINCIR_KOR and zincir_takim == o.takim
	_zincir_kes()
	if kor:
		kor_sut = true
		istatistik["kor_sut"][o.takim] += 1
	return kor

func _vur(o: Oyuncu, hedef: Vector3, hiz: float, sapma: float) -> void:
	var p := top.konum
	var yatay := Vector2(hedef.x - p.x, hedef.z - p.z)
	var d := yatay.length()
	var yon := yatay.normalized().rotated(rng.randfn(0.0, sapma))
	var t := d / hiz
	var vy := (hedef.y - p.y) / t + 0.5 * YERCEKIMI * t
	vy += rng.randfn(0.0, sapma * 6.0)
	_birak(o)
	top.hiz = Vector3(yon.x * hiz, vy, yon.y * hiz)
	o.yon = yon

# ---------------- hareket ----------------

func _oyuncular_hareket(komutlar: Dictionary, dt: float) -> void:
	for o in oyuncular:
		if not o.aktif:
			continue
		o.bekleme = maxf(o.bekleme - dt, 0.0)
		o.koruma = maxf(o.koruma - dt, 0.0)
		o.vurus_anim = maxf(o.vurus_anim - dt * 3.2, 0.0)
		if o.durum != "normal":
			o.durum_sure -= dt
			if o.durum_sure <= 0.0:
				o.durum = "normal" if o.durum != "tutus" else "tutus"
		var hedef_hiz := Vector2.ZERO
		var k: Komut = komutlar.get(o.no)
		match o.durum:
			"kayma":
				o.hiz = o.hiz.move_toward(Vector2.ZERO, 14.0 * dt)
				hedef_hiz = o.hiz
			"sendele":
				hedef_hiz = Vector2.ZERO
			"atlayis":
				hedef_hiz = Vector2(0, o.atlayis_yon * ATLAYIS_HIZ)
			_:
				if k != null and durum == "oyun":
					var h := k.hareket
					if h.length() > 1.0:
						h = h.normalized()
					var sahip = top.sahip == o.no
					var en_hiz := (HIZ_TOPLA_KOSU if k.kos else HIZ_TOPLA) if sahip else (HIZ_KOSU if k.kos else HIZ)
					if o.kaleci:
						en_hiz = KALECI_HIZ
					else:
						en_hiz *= _g(o.takim, "kos")
					hedef_hiz = h * en_hiz
		if o.durum == "kayma" or o.durum == "atlayis":
			o.hiz = o.hiz.move_toward(hedef_hiz, IVME * 2.0 * dt) if o.durum == "atlayis" else o.hiz
		else:
			o.hiz = o.hiz.move_toward(hedef_hiz, IVME * dt)
		o.konum += o.hiz * dt
		if o.hiz.length() > 0.4 and o.durum != "kayma" and o.durum != "atlayis":
			o.yon = o.yon.slerp(o.hiz.normalized(), minf(1.0, dt * 14.0)).normalized()
		o.kosu_faz += o.hiz.length() * dt * 1.6
		# saha sınırı
		o.konum.x = clampf(o.konum.x, -SAHA_X + OYUNCU_R, SAHA_X - OYUNCU_R)
		o.konum.y = clampf(o.konum.y, -SAHA_Z + OYUNCU_R, SAHA_Z - OYUNCU_R)
		if o.kaleci:
			var kk := kendi_kale(o.takim)
			o.konum.x = clampf(o.konum.x, minf(kk.x, kk.x + hucum_yonu(o.takim) * 7.0), maxf(kk.x, kk.x + hucum_yonu(o.takim) * 7.0))
	# oyuncular birbirini iter
	for i in oyuncular.size():
		var a: Oyuncu = oyuncular[i]
		if not a.aktif:
			continue
		for j in range(i + 1, oyuncular.size()):
			var b: Oyuncu = oyuncular[j]
			if not b.aktif:
				continue
			var fark := b.konum - a.konum
			var d := fark.length()
			var en := OYUNCU_R * 2.0
			if d < en and d > 1e-4:
				var it := fark / d * (en - d) * 0.5
				a.konum -= it
				b.konum += it
				# kayan oyuncu çarptığı rakibi düşürür
				if a.durum == "kayma" and b.takim != a.takim and b.durum == "normal" and not b.kaleci:
					_sendelet(b)
				elif b.durum == "kayma" and a.takim != b.takim and a.durum == "normal" and not a.kaleci:
					_sendelet(a)

func _sendelet(o: Oyuncu) -> void:
	o.durum = "sendele"
	o.durum_sure = 0.35 if takviye[o.takim].has("dizlik") else 0.7
	if top.sahip == o.no:
		top.sahip = -1
		top.hiz = Vector3(rng.randf_range(-3, 3), 1.5, rng.randf_range(-3, 3))
		o.bekleme = 0.5
	_olay("dusus", {"oyuncu": o.no})

# ---------------- sahiplik ----------------

func _sahiplen(o: Oyuncu) -> void:
	var onceki := top.sahip
	var onceki_takim := sahip_takim()
	top.sahip = o.no
	top.son_dokunan = o.no
	o.koruma = 0.35
	kor_sut = false
	if o.takim != zincir_takim:
		zincir = 0
		zincir_takim = o.takim
	if not _bekleyen_pas.is_empty():
		if _bekleyen_pas["takim"] == o.takim and sure - float(_bekleyen_pas["zaman"]) < 4.0:
			istatistik["pas_ok"][o.takim] += 1
			if _bekleyen_pas["kim"] != o.no and o.konum.distance_to(_bekleyen_pas["yer"]) >= ZINCIR_PAS_BOY:
				zincir_t = ZINCIR_SURE
				if zincir < ZINCIR_KOR:
					zincir += 2 if zincir == 0 and takviye[o.takim].has("fitil") else 1
					_olay("zincir", {"oyuncu": o.no, "takim": o.takim, "n": zincir})
		_bekleyen_pas = {}
	if onceki != o.no:
		_olay("kontrol", {"oyuncu": o.no, "onceki_takim": onceki_takim})

func _sahiplik(dt: float) -> void:
	var ty := top_yer()
	if top.sahip >= 0:
		var o: Oyuncu = oyuncular[top.sahip]
		if o.durum == "sendele" or (o.durum == "kayma" and not o.kaleci):
			top.sahip = -1
		elif o.kaleci and o.durum == "tutus":
			top.konum = Vector3(o.konum.x + o.yon.x * 0.35, 1.05, o.konum.y + o.yon.y * 0.35)
			top.hiz = Vector3.ZERO
			return
		else:
			# top ayağın önünde sürülür
			var hedef := o.konum + o.yon * 0.62
			var fark := hedef - ty
			if fark.length() > 1.5:
				top.sahip = -1
			else:
				var v := o.hiz + fark * 14.0
				top.hiz = Vector3(v.x, top.hiz.y, v.y)
				# rakip topa dokunursa çalabilir
				for r in oyuncular:
					if not r.aktif or r.takim == o.takim or r.durum != "normal" or r.bekleme > 0.0 or o.koruma > 0.0:
						continue
					var d = r.konum.distance_to(ty)
					if d < KONTROL_MESAFE * 0.95:
						var oran := 2.2 * dt * (1.0 + maxf(r.hiz.length() - o.hiz.length(), 0.0) * 0.15)
						if rng.randf() < oran:
							o.bekleme = 0.45
							_sahiplen(r)
							istatistik["mudahale"][r.takim] += 1
							_olay("calma", {"oyuncu": r.no})
							return
				return
	# kayan oyuncu topa vurursa top sekip gider
	for o in oyuncular:
		if o.durum == "kayma" and o.konum.distance_to(ty) < 1.0 and top.konum.y < 0.8:
			var eski := top.sahip
			if eski >= 0 and oyuncular[eski].takim != o.takim:
				_sendelet(oyuncular[eski])
				istatistik["mudahale"][o.takim] += 1
			top.sahip = -1
			top.hiz = Vector3(o.yon.x * 7.0 + rng.randf_range(-2, 2), 1.2, o.yon.y * 7.0 + rng.randf_range(-2, 2))
			top.son_dokunan = o.no
			o.bekleme = 0.25
			_olay("kayma_vurus", {"oyuncu": o.no})
			return
	# serbest top: en yakın uygun oyuncu kontrol eder
	var en_iyi: Oyuncu = null
	var en_d := INF
	var top_hiz := Vector2(top.hiz.x, top.hiz.z)
	for o in oyuncular:
		if not o.aktif or o.bekleme > 0.0 or o.durum == "sendele" or o.durum == "kayma":
			continue
		if o.kaleci:
			continue   # kaleciler _kaleciler içinde
		var d = o.konum.distance_to(ty)
		if d > KONTROL_MESAFE * _g(o.takim, "kontrol") or top.konum.y > 1.0:
			continue
		var bagil = (top_hiz - o.hiz).length()
		if bagil > 17.0:
			# çok sert top: oyuncudan seker
			if d < OYUNCU_R + TOP_R:
				var n = (ty - o.konum).normalized()
				var v = top_hiz - 2.0 * top_hiz.dot(n) * n
				top.hiz = Vector3(v.x * 0.45, top.hiz.y * 0.5 + 0.8, v.y * 0.45)
				top.son_dokunan = o.no
				o.bekleme = 0.15
				_olay("sekme", {"oyuncu": o.no})
			continue
		if d < en_d:
			en_d = d
			en_iyi = o
	if en_iyi != null:
		_sahiplen(en_iyi)

# ---------------- kaleciler ----------------

func _kaleciler(dt: float) -> void:
	for t in 2:
		var k := kaleci_of(t)
		if k == null:
			continue
		if k.durum == "tutus":
			k.durum_sure -= dt
			continue
		if top.sahip >= 0 or k.bekleme > 0.0 or k.durum == "sendele":
			continue
		var p := top.konum
		var menzil := KALECI_ATLAYIS_MENZIL if k.durum == "atlayis" else KALECI_MENZIL
		if kor_sut:
			menzil *= 0.85
		menzil *= _g(t, "kaleci")
		var yatay := Vector2(p.x, p.z).distance_to(k.konum)
		if yatay > menzil + TOP_R or p.y > 2.35:
			continue
		var hiz := top.hiz.length()
		var kendi_yari := signf(p.x) == signf(kendi_kale(t).x)
		if not kendi_yari:
			continue
		# sert ve uzağa giden top çelinir, diğerleri tutulur
		var tut := not kor_sut and (hiz < 21.0 or (yatay < 0.55 and hiz < 27.0))
		var sut_gibi = hiz > 9.0 and top.son_dokunan >= 0 and oyuncular[top.son_dokunan].takim != t
		if tut:
			top.sahip = k.no
			top.son_dokunan = k.no
			k.durum = "tutus"
			k.durum_sure = 0.9
			top.hiz = Vector3.ZERO
			_bekleyen_pas = {}
			_zincir_kes()
			_olay("tutus", {"oyuncu": k.no, "kurtaris": sut_gibi})
		else:
			var n := Vector2(hucum_yonu(t), rng.randf_range(-0.8, 0.8)).normalized()
			top.hiz = Vector3(n.x * hiz * 0.35, 3.5 + rng.randf() * 2.0, n.y * hiz * 0.35)
			top.son_dokunan = k.no
			k.bekleme = 0.4
			_zincir_kes()
			_olay("celme", {"oyuncu": k.no})
		if sut_gibi:
			istatistik["kurtaris"][t] += 1
			istatistik["isabet"][1 - t] += 1

## Kalecinin topu tutup bırakması (yapay zekâ bu süre dolunca pas komutu verir).
func kaleci_tutuyor(t: int) -> bool:
	var k := kaleci_of(t)
	return k != null and top.sahip == k.no and k.durum == "tutus"

func kaleci_birak(k: Oyuncu) -> void:
	if k.durum == "tutus":
		k.durum = "normal"
		top.konum.y = 0.6

# ---------------- top fiziği ----------------

func _top_fizigi(dt: float) -> void:
	var t := top
	if t.sahip >= 0:
		var o: Oyuncu = oyuncular[t.sahip]
		if o.kaleci and o.durum == "tutus":
			return
		t.konum += t.hiz * dt
		t.konum.y = TOP_R
		t.hiz.y = 0.0
	else:
		var yerde := t.konum.y <= TOP_R + 0.01 and absf(t.hiz.y) < 0.01
		if yerde:
			var v := Vector2(t.hiz.x, t.hiz.z)
			var s := v.length()
			var yeni := maxf(s - (zemin[0] + zemin[1] * s) * dt, 0.0)
			if s > 1e-5:
				v *= yeni / s
			t.hiz = Vector3(v.x, 0.0, v.y)
			t.konum.y = TOP_R
		else:
			t.hiz.y -= YERCEKIMI * dt
			t.hiz *= 1.0 - HAVA_SURUKLE * dt
		t.konum += t.hiz * dt
		if t.konum.y < TOP_R:
			t.konum.y = TOP_R
			if t.hiz.y < 0.0:
				var once := -t.hiz.y
				t.hiz.y = once * zemin[2] if once > 1.6 else 0.0
				t.hiz.x *= 0.92
				t.hiz.z *= 0.92
				if once > 3.0:
					_olay("zip", {"guc": once})
	t.donus += Vector2(t.hiz.x, t.hiz.z).length() * dt / TOP_R
	_carpismalar()

func _carpismalar() -> void:
	var t := top
	var p := t.konum
	# yan duvarlar
	if absf(p.z) > SAHA_Z - TOP_R:
		p.z = signf(p.z) * (SAHA_Z - TOP_R)
		if signf(t.hiz.z) == signf(p.z):
			t.hiz.z = -t.hiz.z * zemin[3]
			_olay("duvar", {"guc": absf(t.hiz.z)})
	# kale direkleri ve üst direk
	for sx in [-1.0, 1.0]:
		var x: float = sx * SAHA_X
		for sz in [-1.0, 1.0]:
			if p.y < KALE_Y:
				var dz := Vector2(p.x - x, p.z - sz * KALE_Z)
				var d := dz.length()
				if d < TOP_R + DIREK_R:
					var n := dz / maxf(d, 1e-4)
					p.x = x + n.x * (TOP_R + DIREK_R)
					p.z = sz * KALE_Z + n.y * (TOP_R + DIREK_R)
					var v := Vector2(t.hiz.x, t.hiz.z)
					if v.dot(n) < 0.0:
						v -= 1.8 * v.dot(n) * n
						t.hiz.x = v.x
						t.hiz.z = v.y
						_olay("direk", {"guc": v.length()})
		if absf(p.z) < KALE_Z:
			var dy := Vector2(p.x - x, p.y - KALE_Y)
			var d2 := dy.length()
			if d2 < TOP_R + DIREK_R:
				var n2 := dy / maxf(d2, 1e-4)
				p.x = x + n2.x * (TOP_R + DIREK_R)
				p.y = KALE_Y + n2.y * (TOP_R + DIREK_R)
				var v2 := Vector2(t.hiz.x, t.hiz.y)
				if v2.dot(n2) < 0.0:
					v2 -= 1.8 * v2.dot(n2) * n2
					t.hiz.x = v2.x
					t.hiz.y = v2.y
					_olay("direk", {"guc": v2.length()})
	# kale çizgisi: ağız dışında duvar, ağızdan girince ağ kutusu
	if absf(p.x) > SAHA_X - TOP_R:
		var ag_ici := absf(p.z) < KALE_Z - TOP_R * 0.5 and p.y < KALE_Y - TOP_R * 0.5
		if not ag_ici and absf(p.x) < SAHA_X + 0.3:
			p.x = signf(p.x) * (SAHA_X - TOP_R)
			if signf(t.hiz.x) == signf(p.x):
				t.hiz.x = -t.hiz.x * zemin[3]
				_olay("duvar", {"guc": absf(t.hiz.x)})
		elif ag_ici or absf(p.x) >= SAHA_X + 0.3:
			# ağın içi: arka ve yan ağ yumuşak durdurur
			if absf(p.x) > SAHA_X + KALE_DERIN - TOP_R:
				p.x = signf(p.x) * (SAHA_X + KALE_DERIN - TOP_R)
				t.hiz.x = -t.hiz.x * 0.15
				t.hiz.z *= 0.5
				_olay("ag", {"guc": t.hiz.length()})
			if absf(p.z) > KALE_Z - TOP_R:
				p.z = signf(p.z) * (KALE_Z - TOP_R)
				t.hiz.z = -t.hiz.z * 0.2
			if p.y > KALE_Y - TOP_R:
				p.y = KALE_Y - TOP_R
				t.hiz.y = -absf(t.hiz.y) * 0.2
	t.konum = p

# ---------------- gol ----------------

func _gol_kontrol() -> void:
	var p := top.konum
	if absf(p.x) > SAHA_X + TOP_R and absf(p.z) < KALE_Z and p.y < KALE_Y:
		var giren_kale := signf(p.x)   # +1: +x kalesi (takım 1'in kalesi)
		var atan := 0 if giren_kale > 0.0 else 1
		skor[atan] += 1
		son_gol_takim = atan
		son_golcu = top.son_dokunan
		var kendi = son_golcu >= 0 and oyuncular[son_golcu].takim != atan
		istatistik["isabet"][atan] += 1
		top.sahip = -1
		durum = "gol"
		durum_sure = 3.2
		_bekleyen_pas = {}
		var kor: bool = kor_sut and not kendi
		if kor:
			istatistik["kor_gol"][atan] += 1
		_zincir_kes()
		_olay("gol", {"takim": atan, "oyuncu": son_golcu, "kendi_kalesine": kendi, "kor": kor})

## Gol sonrası: golcü köşe bayrağına koşar, takım arkadaşları ona doğru gelir.
func _kutlama_komutlari() -> Dictionary:
	var k := {}
	if son_golcu < 0:
		return k
	var g: Oyuncu = oyuncular[son_golcu]
	if g.takim != son_gol_takim:
		return k
	var kose := Vector2(signf(top.konum.x) * (SAHA_X - 2.0), signf(g.konum.y + 0.01) * (SAHA_Z - 2.0))
	for o in oyuncular:
		if not o.aktif or o.kaleci or o.takim != son_gol_takim:
			continue
		var c := Komut.new()
		var hedef: Vector2 = kose if o == g else g.konum
		var fark: Vector2 = hedef - o.konum
		if fark.length() > (0.3 if o == g else 1.4):
			c.hareket = fark.normalized() * (0.75 if o == g else 0.9)
		k[o.no] = c
	return k

## Antrenman: rakip takımda yalnız kaleci kalır; süre ve skor sınırı yok.
func antrenman_kur() -> void:
	mod = "antrenman"
	sure_sinir = 0.0
	kazanan_gol = 0
	for o in oyuncular:
		if o.takim == 1 and not o.kaleci:
			o.aktif = false
			o.konum = Vector2(0, -SAHA_Z - 30.0)
	santra_kur(0)

## Antrenman için: topu bir oyuncuya ver ve oyunu başlat.
func topu_ver(o: Oyuncu) -> void:
	durum = "oyun"
	top.konum = Vector3(o.konum.x + o.yon.x * 0.6, TOP_R, o.konum.y + o.yon.y * 0.6)
	top.hiz = Vector3.ZERO
	_sahiplen(o)
