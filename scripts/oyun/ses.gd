extends Node
## Efektler başlangıçta kodla üretilir; tek hazır dosya müzik (CC0, muzik/KAYNAK.txt).

const HZ := 22050
var sesler := {}
var acik := true
var _oynaticilar: Array = []
var _kalabalik: AudioStreamPlayer
var muzik_acik := true
var macta := false
var _muzik: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var kalabalik_hedef := -14.0

func _ready() -> void:
	_rng.seed = 99
	sesler["vurus"] = _vurus(0.11, 95.0, 0.9)
	sesler["pas"] = _vurus(0.08, 140.0, 0.55)
	sesler["duduk"] = _duduk()
	sesler["ag"] = _ag()
	sesler["direk"] = _direk()
	sesler["duvar"] = _vurus(0.09, 70.0, 0.6)
	sesler["zip"] = _vurus(0.05, 120.0, 0.35)
	sesler["gol"] = _gol()
	sesler["oh"] = _oh()
	sesler["tik"] = _tik()
	sesler["kayma"] = _kayma()
	sesler["kalabalik"] = _kalabalik_dongu()
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_oynaticilar.append(p)
	_kalabalik = AudioStreamPlayer.new()
	_kalabalik.stream = sesler["kalabalik"]
	_kalabalik.volume_db = -60.0
	add_child(_kalabalik)
	_muzik = AudioStreamPlayer.new()
	var ogg: AudioStreamOggVorbis = load("res://muzik/kafes.ogg")
	ogg.loop = true
	_muzik.stream = ogg
	_muzik.volume_db = -50.0
	add_child(_muzik)

func kalabalik_baslat() -> void:
	if not _kalabalik.playing:
		_kalabalik.play()

func _process(delta: float) -> void:
	# menüde önde, maçta tribünün altında
	if muzik_acik and acik:
		if not _muzik.playing:
			_muzik.play()
		_muzik.volume_db = move_toward(_muzik.volume_db, -20.0 if macta else -12.0, delta * (60.0 if _muzik.volume_db < -24.0 else 6.0))
	elif _muzik.playing:
		_muzik.stop()
	var hedef := kalabalik_hedef if acik else -80.0
	_kalabalik.volume_db = move_toward(_kalabalik.volume_db, hedef, delta * 20.0)
	kalabalik_hedef = move_toward(kalabalik_hedef, -14.0, delta * 2.0)

func cal(ad: String, db: float = 0.0, perde: float = 1.0) -> void:
	if not acik or not sesler.has(ad):
		return
	for p in _oynaticilar:
		if not p.playing:
			p.stream = sesler[ad]
			p.volume_db = db
			p.pitch_scale = perde * _rng.randf_range(0.96, 1.04)
			p.play()
			return

# ---------------- üretim ----------------

func _wav(ornek: PackedFloat32Array, dongu: bool = false) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(ornek.size() * 2)
	for i in ornek.size():
		b.encode_s16(i * 2, int(clampf(ornek[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.stereo = false
	w.data = b
	if dongu:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = ornek.size()
	return w

func _vurus(sure: float, frek: float, guc: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var faz := 0.0
	var gurultu := 0.0
	for i in n:
		var t := float(i) / HZ
		var f := frek * (1.0 + 2.5 * exp(-t * 60.0))
		faz += TAU * f / HZ
		gurultu = lerpf(gurultu, _rng.randf_range(-1, 1), 0.5)
		var zarf := exp(-t * 38.0)
		o[i] = (sin(faz) * 0.8 + gurultu * 0.35 * exp(-t * 120.0)) * zarf * guc
	return _wav(o)

func _duduk() -> AudioStreamWAV:
	var n := int(0.55 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var faz := 0.0
	for i in n:
		var t := float(i) / HZ
		var f := 2900.0 + sin(t * TAU * 28.0) * 160.0
		faz += TAU * f / HZ
		var zarf := minf(t * 40.0, 1.0) * clampf((0.55 - t) * 12.0, 0.0, 1.0)
		if t > 0.2 and t < 0.26:
			zarf *= 0.15
		o[i] = (sin(faz) * 0.5 + _rng.randf_range(-1, 1) * 0.08) * zarf * 0.45
	return _wav(o)

func _ag() -> AudioStreamWAV:
	var n := int(0.45 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var a := 0.0
	for i in n:
		var t := float(i) / HZ
		a = lerpf(a, _rng.randf_range(-1, 1), 0.25)
		o[i] = a * exp(-t * 7.0) * minf(t * 60.0, 1.0) * 0.7
	return _wav(o)

func _direk() -> AudioStreamWAV:
	var n := int(0.7 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		var s := sin(TAU * 1240.0 * t) * 0.5 + sin(TAU * 1873.0 * t) * 0.3 + sin(TAU * 3110.0 * t) * 0.15
		o[i] = s * exp(-t * 6.5) * 0.55
	return _wav(o)

func _tik() -> AudioStreamWAV:
	var n := int(0.04 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		o[i] = sin(TAU * 1500.0 * t) * exp(-t * 120.0) * 0.4
	return _wav(o)

func _kayma() -> AudioStreamWAV:
	var n := int(0.35 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var a := 0.0
	for i in n:
		var t := float(i) / HZ
		a = lerpf(a, _rng.randf_range(-1, 1), 0.12)
		o[i] = a * exp(-t * 8.0) * 0.8
	return _wav(o)

## Kalabalık: çok sayıda alçak geçiren gürültü katmanı ve yavaş dalgalanma.
func _kalabalik_dongu() -> AudioStreamWAV:
	var n := int(4.0 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var a := 0.0
	var b := 0.0
	for i in n:
		var t := float(i) / HZ
		a = lerpf(a, _rng.randf_range(-1, 1), 0.08)
		b = lerpf(b, a, 0.3)
		var dalga := 0.75 + 0.25 * sin(TAU * t / 4.0 * 2.0) * sin(TAU * t / 4.0 * 3.0)
		o[i] = b * dalga * 1.6
	# döngü ekini yumuşat
	var k := int(0.2 * HZ)
	for i in k:
		var w := float(i) / k
		o[i] = o[i] * w + o[n - k + i] * (1.0 - w)
	o.resize(n - k)
	return _wav(o, true)

func _gol() -> AudioStreamWAV:
	var n := int(2.6 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var a := 0.0
	var faz := [0.0, 0.0, 0.0]
	for i in n:
		var t := float(i) / HZ
		a = lerpf(a, _rng.randf_range(-1, 1), 0.2)
		var zarf := minf(t * 3.0, 1.0) * clampf((2.6 - t) * 1.2, 0.0, 1.0)
		var ses := a * 0.8
		# "ooo" diye yükselen insan sesleri
		for k in 3:
			faz[k] += TAU * (220.0 + k * 67.0 + t * 25.0) / HZ
			ses += sin(faz[k] + sin(faz[k] * 0.5) * 0.6) * 0.08
		o[i] = ses * zarf * 0.85
	return _wav(o)

func _oh() -> AudioStreamWAV:
	var n := int(1.1 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var a := 0.0
	var faz := 0.0
	for i in n:
		var t := float(i) / HZ
		a = lerpf(a, _rng.randf_range(-1, 1), 0.1)
		faz += TAU * (260.0 - t * 90.0) / HZ
		var zarf := minf(t * 6.0, 1.0) * exp(-t * 2.2)
		o[i] = (a * 0.7 + sin(faz) * 0.12) * zarf * 0.8
	return _wav(o)
