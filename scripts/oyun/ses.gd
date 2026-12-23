extends Node
## Maç sesleri gerçek kayıt (ses/KAYNAK.txt), her çalışta çeşitlerden biri seçilir; küçük tıkırtılar kodla üretilir. Müzik: muzik/KAYNAK.txt.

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
	sesler["vurus"] = [preload("res://ses/vurus1.ogg"), preload("res://ses/vurus2.ogg")]
	sesler["pas"] = [preload("res://ses/pas1.ogg"), preload("res://ses/pas2.ogg")]
	sesler["duvar"] = [preload("res://ses/duvar1.ogg"), preload("res://ses/duvar2.ogg")]
	sesler["ag"] = [preload("res://ses/ag1.ogg"), preload("res://ses/ag2.ogg")]
	sesler["direk"] = preload("res://ses/direk.ogg")
	sesler["kayma"] = preload("res://ses/kayma.ogg")
	sesler["duduk"] = preload("res://ses/duduk.ogg")
	sesler["duduk_son"] = preload("res://ses/duduk_son.ogg")
	sesler["gol"] = [preload("res://ses/gol1.ogg"), preload("res://ses/gol2.ogg")]
	sesler["oh"] = [preload("res://ses/oh1.ogg"), preload("res://ses/oh2.ogg")]
	sesler["zip"] = _vurus(0.05, 120.0, 0.35)
	sesler["tik"] = _tik()
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_oynaticilar.append(p)
	_kalabalik = AudioStreamPlayer.new()
	var tribun: AudioStreamOggVorbis = preload("res://ses/tribun.ogg")
	tribun.loop = true
	_kalabalik.stream = tribun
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
			var ses_: Variant = sesler[ad]
			p.stream = (ses_ as Array).pick_random() if ses_ is Array else ses_
			p.volume_db = db
			p.pitch_scale = perde * _rng.randf_range(0.96, 1.04)
			p.play()
			return

# ---------------- üretim ----------------

func _wav(ornek: PackedFloat32Array) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(ornek.size() * 2)
	for i in ornek.size():
		b.encode_s16(i * 2, int(clampf(ornek[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.stereo = false
	w.data = b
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

func _tik() -> AudioStreamWAV:
	var n := int(0.04 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		o[i] = sin(TAU * 1500.0 * t) * exp(-t * 120.0) * 0.4
	return _wav(o)
