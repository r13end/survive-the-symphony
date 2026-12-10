class_name AudioSpectrumReactor
extends RefCounted

## Gerçek zamanlı 5-bant FFT ses analizi ve adaptif onset (vuruş/patlama) dedektörü.
## Godot'un yerleşik AudioEffectSpectrumAnalyzer efektini özel bir "MusicAnalysis"
## ses veri yolu (bus) üzerinden okur; böylece SFX'ler müzik analizini kirletmez.
##
## Bant sırası NoteEvent.PitchClass ile birebir eşleşir:
##   0 = Soprano (2400 - 8000 Hz)  -> Üst şerit
##   1 = Mezzo   ( 900 - 2400 Hz)
##   2 = Alto    ( 350 -  900 Hz)  -> Orta şerit
##   3 = Tenor   ( 150 -  350 Hz)
##   4 = Bass    (  20 -  150 Hz)  -> Alt şerit

const BUS_NAME: String = "MusicAnalysis"
const BAND_COUNT: int = 5
const MIN_DB: float = 60.0
const WARMUP_SEC: float = 0.35

## Frekans aralıkları [min_hz, max_hz, gain_compensation]
## Tiz bantlar doğal olarak daha düşük genlikli olduğu için hafif telafi katsayısı uygulanır.
const BAND_RANGES: Array = [
	[2400.0, 8000.0, 2.6],  # 0: Soprano
	[ 900.0, 2400.0, 1.9],  # 1: Mezzo
	[ 350.0,  900.0, 1.4],  # 2: Alto
	[ 150.0,  350.0, 1.15], # 3: Tenor
	[  20.0,  150.0, 1.0],  # 4: Bass
]

var _spectrum: AudioEffectSpectrumAnalyzerInstance = null
var _bus_index: int = -1

var _band_levels: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _prev_levels: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _rolling_avg: PackedFloat32Array = PackedFloat32Array([0.05, 0.05, 0.05, 0.05, 0.05])
var _band_cooldowns: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _global_cooldown: float = 0.0
var _elapsed: float = 0.0
var _overall_energy: float = 0.0


## "MusicAnalysis" bus'ını ve AudioEffectSpectrumAnalyzer efektini hazırlar.
## Döndürdüğü bus adı AudioStreamPlayer.bus olarak atanmalıdır.
func ensure_analysis_bus() -> String:
	_bus_index = AudioServer.get_bus_index(BUS_NAME)
	if _bus_index == -1:
		_bus_index = AudioServer.bus_count
		AudioServer.add_bus(_bus_index)
		AudioServer.set_bus_name(_bus_index, BUS_NAME)
		AudioServer.set_bus_send(_bus_index, "Master")

	var analyzer_idx: int = -1
	var effect_count: int = AudioServer.get_bus_effect_count(_bus_index)
	for i: int in range(effect_count):
		if AudioServer.get_bus_effect(_bus_index, i) is AudioEffectSpectrumAnalyzer:
			analyzer_idx = i
			break

	if analyzer_idx == -1:
		var effect: AudioEffectSpectrumAnalyzer = AudioEffectSpectrumAnalyzer.new()
		effect.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_2048
		effect.buffer_length = 0.12
		effect.tap_back_pos = 0.01
		AudioServer.add_bus_effect(_bus_index, effect)
		analyzer_idx = AudioServer.get_bus_effect_count(_bus_index) - 1

	_spectrum = AudioServer.get_bus_effect_instance(_bus_index, analyzer_idx) as AudioEffectSpectrumAnalyzerInstance
	return BUS_NAME


## Yeni şarkı başladığında filtre ve zamanlayıcıları sıfırla
func reset() -> void:
	_elapsed = 0.0
	_global_cooldown = 0.0
	_overall_energy = 0.0
	for i: int in range(BAND_COUNT):
		_band_levels[i] = 0.0
		_prev_levels[i] = 0.0
		_rolling_avg[i] = 0.05
		_band_cooldowns[i] = 0.0


## Her karede spektrumu okur, 5 bandı günceller ve tetiklenen onset olaylarını döndürür.
## density_mode: 0=Easy, 1=Moderate, 2=Virtuoso
func update(delta: float, density_mode: int = 1) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _spectrum == null:
		ensure_analysis_bus()
		if _spectrum == null:
			return events

	_elapsed += delta
	_global_cooldown = maxf(_global_cooldown - delta, 0.0)
	for i: int in range(BAND_COUNT):
		_band_cooldowns[i] = maxf(_band_cooldowns[i] - delta, 0.0)

	# Yoğunluk moduna göre eşik ve ritim parametreleri
	var onset_ratio_threshold: float = 1.32
	var min_flux: float = 0.045
	var noise_floor: float = 0.16
	var band_cd: float = 0.45
	var global_cd: float = 0.16
	var both_sides_ratio: float = 1.85

	match density_mode:
		0: # Easy
			onset_ratio_threshold = 1.48
			min_flux = 0.065
			noise_floor = 0.20
			band_cd = 0.70
			global_cd = 0.28
			both_sides_ratio = 2.15
		2: # Virtuoso
			onset_ratio_threshold = 1.18
			min_flux = 0.032
			noise_floor = 0.13
			band_cd = 0.28
			global_cd = 0.09
			both_sides_ratio = 1.55

	var avg_alpha: float = 1.0 - exp(-delta * 3.2)
	var energy_sum: float = 0.0

	# En güçlü aday bandı seç (aynı karede tek karede 5 düşman patlamasın)
	var best_band: int = -1
	var best_ratio: float = 0.0
	var best_energy: float = 0.0

	for i: int in range(BAND_COUNT):
		var cfg: Array = BAND_RANGES[i]
		var min_hz: float = float(cfg[0])
		var max_hz: float = float(cfg[1])
		var gain: float = float(cfg[2])

		var mag: Vector2 = _spectrum.get_magnitude_for_frequency_range(
			min_hz,
			max_hz,
			AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_AVERAGE
		)
		var raw_amp: float = mag.length() * gain
		var normalized: float = 0.0
		if raw_amp > 0.00001:
			var db: float = linear_to_db(raw_amp)
			normalized = clampf((db + MIN_DB) / MIN_DB, 0.0, 1.0)

		var flux: float = maxf(0.0, normalized - _prev_levels[i])
		_prev_levels[i] = normalized
		_band_levels[i] = normalized
		energy_sum += normalized

		var baseline: float = maxf(_rolling_avg[i], 0.06)
		var ratio: float = normalized / baseline

		# Warmup bittiyse ve eşikler aşıldıysa aday olarak değerlendir
		if _elapsed >= WARMUP_SEC and _global_cooldown <= 0.0 and _band_cooldowns[i] <= 0.0:
			if normalized >= noise_floor and ratio >= onset_ratio_threshold and flux >= min_flux:
				if ratio > best_ratio:
					best_ratio = ratio
					best_band = i
					best_energy = normalized

		# Hareketli ortalamayı güncelle (onset anında çok hızlı şişmesin diye yumuşak)
		_rolling_avg[i] = lerpf(_rolling_avg[i], normalized, avg_alpha)

	_overall_energy = energy_sum / float(BAND_COUNT)

	if best_band >= 0:
		_band_cooldowns[best_band] = band_cd
		_global_cooldown = global_cd
		events.append({
			"lane": best_band,
			"pitch_class": best_band,
			"intensity": best_energy,
			"spawn_both": best_ratio >= both_sides_ratio,
		})

	return events


## 5 bandın anlık normalize enerjisi (0.0..1.0) — StaffVisual ve HUD için
func get_band_levels() -> PackedFloat32Array:
	return _band_levels


## Tüm bantların ortalama anlık enerjisi (0.0..1.0)
func get_overall_energy() -> float:
	return _overall_energy
