@tool
class_name BeatMapGenerator
extends Node

## Beat map oluşturucu — ses dosyasından frekans analizi yaparak nota haritası üretir
## Editörde @tool olarak çalışır, Inspector'dan kullanılır
## Üretilen harita manuel olarak düzenlenebilir (hybrid yaklaşım)

@export_group("Input")
## Analiz edilecek ses dosyası
@export var audio_stream: AudioStream
## Şarkı adı
@export var song_name: String = "Untitled"
## BPM (dakikadaki vuruş) — nota zamanlamasını quantize etmek için
@export var bpm: float = 120.0

@export_group("Analysis Settings")
## Minimum ses eşiği (dB) — bu seviyenin altındaki sesler nota olarak algılanmaz
@export var volume_threshold_db: float = -30.0
## Analiz çözünürlüğü — kaç saniyede bir örneklem alınır
@export var sample_step: float = 0.05
## Nota birleştirme eşiği — bu kadar yakın notalar tek nota olur (saniye)
@export var merge_threshold: float = 0.1

@export_group("Frequency Ranges (Hz)")
## 5 perde sınıfı frekans aralıkları
## Soprano: yüksek frekanslar
@export var soprano_min_hz: float = 1000.0
@export var soprano_max_hz: float = 4000.0
## Mezzo: orta-yüksek
@export var mezzo_min_hz: float = 500.0
@export var mezzo_max_hz: float = 1000.0
## Alto: orta
@export var alto_min_hz: float = 250.0
@export var alto_max_hz: float = 500.0
## Tenor: orta-düşük
@export var tenor_min_hz: float = 120.0
@export var tenor_max_hz: float = 250.0
## Bass: düşük frekanslar
@export var bass_min_hz: float = 20.0
@export var bass_max_hz: float = 120.0

@export_group("Output")
## Üretilen beat map — Inspector'da görünür, .tres olarak kaydedilebilir
@export var generated_map: BeatMapData

@export_group("Actions")
## Bu değişkeni true yapınca analiz başlar (Inspector'dan tetikleme)
@export var run_analysis: bool = false:
	set(value):
		if value and Engine.is_editor_hint():
			_generate_beat_map()
		run_analysis = false


## Frekans aralıklarını tanımla — perde sınıfı eşleştirmesi
var _frequency_ranges: Array[Dictionary] = []


func _generate_beat_map() -> void:
	if not audio_stream:
		push_error("BeatMapGenerator: Audio stream atanmamış!")
		return

	print("BeatMapGenerator: Analiz başlıyor — %s" % song_name)

	# Frekans aralıklarını hazırla
	_setup_frequency_ranges()

	# Yeni beat map oluştur
	generated_map = BeatMapData.new()
	generated_map.song_name = song_name
	generated_map.audio_stream = audio_stream
	generated_map.bpm = bpm

	# Basit enerji tabanlı analiz — gerçek zamanlı spektrum analizi yerine
	# BPM tabanlı nota grid'i oluştur
	_generate_bpm_based_map()

	print("BeatMapGenerator: %d nota üretildi" % generated_map.notes.size())
	print("BeatMapGenerator: Sonuç 'generated_map' alanında — .tres olarak kaydedin")


## BPM tabanlı nota haritası oluştur — her vuruşta rastgele perde ve şerit ata
## Bu temel bir başlangıç noktası — manuel düzenleme ile iyileştirilir
func _generate_bpm_based_map() -> void:
	if bpm <= 0.0:
		push_error("BeatMapGenerator: BPM 0 veya negatif olamaz!")
		return

	# Şarkı süresini tahmin et
	var duration: float = _estimate_duration()
	if duration <= 0.0:
		push_warning("BeatMapGenerator: Şarkı süresi hesaplanamadı, 180s varsayılıyor")
		duration = 180.0

	# Vuruş aralığı (saniye)
	var beat_interval: float = 60.0 / bpm
	var current_time: float = 0.0

	# Her vuruşta nota üret
	while current_time < duration:
		var note: NoteEvent = NoteEvent.new()
		note.time = snappedf(current_time, 0.001)  # Hassasiyet düzeltmesi

		# Rastgele perde sınıfı ve şerit — daha sonra manuel düzenlenir
		note.pitch_class = randi_range(0, 4)
		note.lane = note.pitch_class  # Varsayılan: perde = şerit

		generated_map.notes.append(note)

		# Sonraki vuruşa geç — bazı vuruşları atla (çeşitlilik için)
		var skip: int = _get_weighted_skip()
		current_time += beat_interval * skip

	# Notaları sırala
	generated_map.sort_notes_by_time()


## Ağırlıklı atlama — müzikal çeşitlilik için
## 1 = her vuruş, 2 = her ikinci vuruş, 4 = her dördüncü vuruş
func _get_weighted_skip() -> int:
	var roll: float = randf()
	if roll < 0.5:
		return 1  # %50 — her vuruş
	elif roll < 0.8:
		return 2  # %30 — her ikinci vuruş
	else:
		return 4  # %20 — her dördüncü vuruş


## Frekans aralıklarını hazırla
func _setup_frequency_ranges() -> void:
	_frequency_ranges.clear()
	_frequency_ranges.append({"pitch_class": 0, "lane": 0, "min_hz": soprano_min_hz, "max_hz": soprano_max_hz})
	_frequency_ranges.append({"pitch_class": 1, "lane": 1, "min_hz": mezzo_min_hz, "max_hz": mezzo_max_hz})
	_frequency_ranges.append({"pitch_class": 2, "lane": 2, "min_hz": alto_min_hz, "max_hz": alto_max_hz})
	_frequency_ranges.append({"pitch_class": 3, "lane": 3, "min_hz": tenor_min_hz, "max_hz": tenor_max_hz})
	_frequency_ranges.append({"pitch_class": 4, "lane": 4, "min_hz": bass_min_hz, "max_hz": bass_max_hz})


## Ses dosyası süresini tahmin et — AudioStream.get_length() tüm formatlar için çalışır
func _estimate_duration() -> float:
	if not audio_stream:
		return 0.0
	var length: float = audio_stream.get_length()
	if length > 0.0:
		return length
	# get_length() 0 döndürürse (desteklenmeyen format)
	return 0.0
