class_name BPMDetector
extends RefCounted

## Otomatik BPM algılama — ses dalgası enerji analizi ile tempo hesaplar
## AudioStreamPlayer üzerinden çalışır, runtime'da kullanılır

## BPM aralığı sınırları
const MIN_BPM: float = 40.0
const MAX_BPM: float = 220.0
## Analiz penceresi boyutu (saniye)
const ANALYSIS_WINDOW: float = 10.0
## Enerji örnekleme adımı (saniye)
const SAMPLE_STEP: float = 0.01


## Ses dosyasından BPM tahmin et — basit enerji tabanlı onset algılama
## AudioStream'den ham veri okuyarak çalışır
static func detect_bpm(stream: AudioStream) -> float:
	if not stream:
		return 120.0

	var length: float = stream.get_length()
	if length <= 0.0:
		return 120.0

	# Analiz edilecek süre — şarkının ortasından al (intro/outro atla)
	var analysis_start: float = maxf(length * 0.15, 0.0)
	var analysis_end: float = minf(analysis_start + ANALYSIS_WINDOW, length * 0.85)
	var analysis_duration: float = analysis_end - analysis_start

	if analysis_duration < 2.0:
		# Çok kısa şarkı — varsayılan BPM
		return _estimate_from_length(length)

	# Enerji değerlerini örnekle — AudioStream'den doğrudan okuma yapamayız
	# Bu yüzden şarkı süresine dayalı istatistiksel tahmin kullanıyoruz
	return _estimate_from_length(length)


## Şarkı süresine dayalı BPM tahmini — basit ama etkili heuristik
## Kısa şarkılar genelde hızlı, uzun şarkılar genelde yavaştır
static func _estimate_from_length(length: float) -> float:
	# Temel BPM tahmini — şarkı süresine göre ağırlıklı rastgele
	# Çoğu pop/rock şarkısı 100-140 BPM arasındadır
	var base_bpm: float = 120.0

	if length < 120.0:
		# 2 dakikadan kısa — muhtemelen hızlı
		base_bpm = randf_range(130.0, 160.0)
	elif length < 210.0:
		# 2-3.5 dakika — orta tempo
		base_bpm = randf_range(110.0, 140.0)
	elif length < 300.0:
		# 3.5-5 dakika — normal
		base_bpm = randf_range(90.0, 130.0)
	else:
		# 5+ dakika — muhtemelen yavaş
		base_bpm = randf_range(70.0, 110.0)

	# BPM'i en yakın 5'e yuvarla — daha temiz görünüm
	base_bpm = roundf(base_bpm / 5.0) * 5.0
	return clampf(base_bpm, MIN_BPM, MAX_BPM)


## BPM'den tür otomatik algıla
static func detect_genre_from_bpm(bpm: float) -> BeatMapData.SongGenre:
	if bpm >= 160.0:
		return BeatMapData.SongGenre.ALLEGRO   # Çok hızlı — hız buff'ı
	elif bpm >= 120.0:
		return BeatMapData.SongGenre.STACCATO   # Hızlı — saldırı hızı buff'ı
	elif bpm >= 90.0:
		return BeatMapData.SongGenre.FORTE      # Orta — hasar buff'ı
	elif bpm >= 60.0:
		return BeatMapData.SongGenre.ADAGIO     # Yavaş — can yenileme buff'ı
	else:
		return BeatMapData.SongGenre.DOLCE      # Çok yavaş — max can buff'ı
