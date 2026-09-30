class_name RuntimeBeatMapGenerator
extends RefCounted

## Runtime beat map üretici — ses dosyası + BPM'den otomatik nota haritası oluşturur
## Editör aracına gerek kalmadan, oyun içinde çalışır

## Nota yoğunluk profilleri — şarkının farklı bölümlerinde farklı yoğunluk
const INTRO_DENSITY: float = 0.3    # Başlangıç — seyrek
const VERSE_DENSITY: float = 0.6    # Kıta — orta
const CHORUS_DENSITY: float = 1.0   # Nakarat — yoğun
const BRIDGE_DENSITY: float = 0.4   # Köprü — seyrek
const OUTRO_DENSITY: float = 0.2    # Bitiş — çok seyrek


## Tam otomatik beat map oluştur — BPM algıla, tür belirle, notalar üret
## density_mode: BeatMapData.DensityMode (EASY=0, MODERATE=1, VIRTUOSO=2) — int olarak verilebilir
## pitch_weights: 5 elemanlı Array (perde 0-4 için spawn ağırlığı), boşsa düz dağılım
static func generate_from_stream(
	stream: AudioStream,
	song_name: String = "",
	density_mode_param: int = 1,
	pitch_weights: Array = []
) -> BeatMapData:
	if not stream:
		return null

	var mode: BeatMapData.DensityMode = density_mode_param as BeatMapData.DensityMode

	# DEBUG: beat map üretimi başlangıcı
	GameState._debug_log("H4", "runtime_beat_map_generator.gd:generate_from_stream", "generate_start", {
		"song_name": song_name,
		"density_mode": density_mode_param
	})

	var beat_map: BeatMapData = BeatMapData.new()
	beat_map.audio_stream = stream
	beat_map.song_name = song_name if song_name != "" else "Unknown Song"

	# BPM algıla
	beat_map.bpm = BPMDetector.detect_bpm(stream)

	# Türü BPM'den belirle
	beat_map.genre = BPMDetector.detect_genre_from_bpm(beat_map.bpm)

	# Zorluk — BPM'e göre ölçekle
	beat_map.base_difficulty = _calculate_difficulty(beat_map.bpm)

	# Yoğunluk modu — GameState veya çağıran tarafından belirlenir
	beat_map.density_mode = mode

	# Notaları üret (şarkıya özel perde ağırlıkları ile)
	beat_map.notes = _generate_notes(stream, beat_map.bpm, mode, pitch_weights)

	# Sırala
	beat_map.sort_notes_by_time()

	# DEBUG: beat map üretimi bitişi
	GameState._debug_log("H4", "runtime_beat_map_generator.gd:generate_from_stream", "generate_end", {
		"note_count": beat_map.notes.size(),
		"bpm": beat_map.bpm
	})

	return beat_map


## BPM'e göre zorluk hesapla
static func _calculate_difficulty(bpm: float) -> float:
	# 120 BPM = 1.0 zorluk, her 30 BPM = +0.2
	var diff: float = 1.0 + (bpm - 120.0) / 150.0
	return clampf(diff, 0.5, 2.0)


## Notaları BPM ve şarkı yapısına göre üret
static func _generate_notes(
	stream: AudioStream,
	bpm: float,
	density_mode: BeatMapData.DensityMode,
	pitch_weights: Array = []
) -> Array[NoteEvent]:
	var notes: Array[NoteEvent] = []
	var duration: float = stream.get_length()
	if duration <= 0.0:
		duration = 180.0

	var beat_interval: float = 60.0 / bpm

	# Şarkı bölümleri — yüzdelik dilimler
	var intro_end: float = duration * 0.08
	var verse1_end: float = duration * 0.25
	var chorus1_end: float = duration * 0.40
	var verse2_end: float = duration * 0.55
	var chorus2_end: float = duration * 0.75
	var bridge_end: float = duration * 0.85
	# Kalan = outro

	var current_time: float = beat_interval  # İlk vuruşu atla (intro boşluk)

	# Son kullanılan şerit — ardışık tekrarı önle
	var last_lane: int = -1
	# Son kullanılan perde — çeşitlilik için
	var last_pitch: int = -1

	while current_time < duration - 1.0:  # Son 1 saniyeyi atla
		# Mevcut bölümün yoğunluğunu belirle
		var density: float = _get_section_density(current_time, intro_end, verse1_end, chorus1_end, verse2_end, chorus2_end, bridge_end, duration)

		# Yoğunluk moduna göre ölçekle
		density *= _get_density_scale(density_mode)
		density = clampf(density, 0.0, 1.0)

		# Yoğunluğa göre bu vuruşta nota üret mi?
		if randf() < density:
			var note: NoteEvent = NoteEvent.new()
			note.time = snappedf(current_time, 0.001)

			# Şerit ve perde seç — ardışık tekrarı önle; perde seçiminde şarkı ağırlıkları kullanılır
			note.lane = _pick_lane(last_lane, density)
			note.pitch_class = _pick_pitch_class(note.lane, last_pitch, pitch_weights)

			notes.append(note)
			last_lane = note.lane
			last_pitch = note.pitch_class

			# Yoğun bölümlerde bazen çift nota (aynı anda iki şerit)
			if density >= 0.8 and randf() < 0.25:
				var extra_note: NoteEvent = NoteEvent.new()
				extra_note.time = note.time
				extra_note.lane = _pick_lane(note.lane, density)
				extra_note.pitch_class = _pick_pitch_class(extra_note.lane, note.pitch_class, pitch_weights)
				notes.append(extra_note)

		# Sonraki vuruşa geç — yoğunluk ve moda göre atlama
		var skip: float = _get_beat_skip(density, density_mode)
		current_time += beat_interval * skip

	return notes


## Bölüme göre yoğunluk döndür
static func _get_section_density(
	time: float,
	intro_end: float,
	verse1_end: float,
	chorus1_end: float,
	verse2_end: float,
	chorus2_end: float,
	bridge_end: float,
	_duration: float
) -> float:
	if time < intro_end:
		return INTRO_DENSITY
	elif time < verse1_end:
		return VERSE_DENSITY
	elif time < chorus1_end:
		return CHORUS_DENSITY
	elif time < verse2_end:
		return VERSE_DENSITY
	elif time < chorus2_end:
		return CHORUS_DENSITY
	elif time < bridge_end:
		return BRIDGE_DENSITY
	else:
		return OUTRO_DENSITY


## Şerit seç — ardışık aynı şeridi önle, yoğunluğa göre dağılım
static func _pick_lane(last_lane: int, density: float) -> int:
	var lane: int = randi_range(0, 4)

	# Ardışık aynı şeridi önle — 3 deneme yap
	var attempts: int = 0
	while lane == last_lane and attempts < 3:
		lane = randi_range(0, 4)
		attempts += 1

	# Yoğun bölümlerde orta şeritleri tercih et (daha zorlu)
	if density >= 0.8 and randf() < 0.4:
		lane = randi_range(1, 3)

	return lane


## Perde sınıfı seç — şeride yakın veya pitch_weights ile ağırlıklı rastgele
## pitch_weights: 5 elemanlı Array ise ağırlıklı seçim; boş/geçersizse eski davranış
static func _pick_pitch_class(lane: int, last_pitch: int, pitch_weights: Array = []) -> int:
	if pitch_weights.size() == 5:
		# Ağırlıklı rastgele — toplam ağırlığa göre 0..1 roll
		var total: float = 0.0
		for i: int in range(5):
			total += float(pitch_weights[i])
		if total <= 0.0:
			return randi_range(0, 4)
		var roll: float = randf() * total
		var cumul: float = 0.0
		for i: int in range(5):
			cumul += float(pitch_weights[i])
			if roll <= cumul:
				var pitch: int = i
				# Ardışık aynı perdeyi biraz önle
				if pitch == last_pitch and randf() < 0.5:
					pitch = (pitch + randi_range(1, 3)) % 5
				return pitch
		return 4  # Fallback

	# Eski davranış — ağırlık yoksa
	var pitch: int
	if randf() < 0.6:
		pitch = lane
	else:
		pitch = randi_range(0, 4)
	if pitch == last_pitch and randf() < 0.5:
		pitch = (pitch + randi_range(1, 3)) % 5
	return pitch


## Yoğunluk moduna göre temel ölçek
static func _get_density_scale(mode: BeatMapData.DensityMode) -> float:
	match mode:
		BeatMapData.DensityMode.EASY:
			return 0.2
		BeatMapData.DensityMode.MODERATE:
			return 0.5
		BeatMapData.DensityMode.VIRTUOSO:
			return 1.0
		_:
			return 0.5


## Yoğunluğa ve moda göre vuruş atlama miktarı
static func _get_beat_skip(
	density: float,
	mode: BeatMapData.DensityMode
) -> float:
	if mode == BeatMapData.DensityMode.EASY:
		# Easy — çok daha seyrek spawn
		if density >= 0.8:
			return 2.0 if randf() < 0.6 else 4.0
		elif density >= 0.5:
			return 3.0 if randf() < 0.6 else 5.0
		elif density >= 0.3:
			return 4.0 if randf() < 0.5 else 6.0
		else:
			return 6.0 if randf() < 0.5 else 8.0
	elif mode == BeatMapData.DensityMode.VIRTUOSO:
		# Virtuoso — çok sık spawn
		if density >= 0.8:
			return 0.5 if randf() < 0.6 else 1.0
		elif density >= 0.5:
			return 1.0 if randf() < 0.6 else 1.5
		elif density >= 0.3:
			return 1.5 if randf() < 0.5 else 2.0
		else:
			return 2.0 if randf() < 0.5 else 3.0

	# MODERATE veya bilinmeyen — eski davranışa yakın
	if density >= 0.8:
		# Yoğun — her vuruş veya yarım vuruş
		var roll: float = randf()
		if roll < 0.3:
			return 0.5  # Yarım vuruş — çok yoğun
		elif roll < 0.7:
			return 1.0  # Her vuruş
		else:
			return 2.0  # İki vuruşta bir
	elif density >= 0.5:
		# Orta — 1-2 vuruş arası
		return 1.0 if randf() < 0.6 else 2.0
	elif density >= 0.3:
		# Seyrek — 2-4 vuruş arası
		return 2.0 if randf() < 0.5 else 4.0
	else:
		# Çok seyrek — 4-8 vuruş arası
		return 4.0 if randf() < 0.5 else 8.0
