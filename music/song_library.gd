class_name SongLibrary
extends Node

## Şarkı kütüphanesi — MP3 import, kaydetme/yükleme, beat map yönetimi
## user://songs/ klasörüne MP3 kopyalar, user://song_library.json ile metadata saklar

signal library_changed
signal song_imported(entry: Dictionary)
signal import_failed(reason: String)

## Kütüphane verileri — her giriş bir şarkı
## Format: { "id": String, "name": String, "file_name": String, "bpm": float, "genre": int, "duration": float }
var _entries: Array[Dictionary] = []

## Önbelleklenmiş beat map'ler — id -> BeatMapData
var _beat_map_cache: Dictionary = {}

## Kütüphane dosya yolu
const LIBRARY_PATH: String = "user://song_library.json"
## Şarkı klasörü
const SONGS_DIR: String = "user://songs/"


func _ready() -> void:
	# Şarkı klasörünü oluştur
	_ensure_songs_directory()
	# Kütüphaneyi yükle
	load_library()


## Şarkı klasörünün var olduğundan emin ol
func _ensure_songs_directory() -> void:
	if not DirAccess.dir_exists_absolute(SONGS_DIR):
		var err: Error = DirAccess.make_dir_recursive_absolute(SONGS_DIR)
		if err != OK:
			push_error("SongLibrary: Şarkı klasörü oluşturulamadı: %s" % error_string(err))


## Kütüphaneyi JSON'dan yükle
func load_library() -> void:
	_entries.clear()
	_beat_map_cache.clear()

	if not FileAccess.file_exists(LIBRARY_PATH):
		return

	var file: FileAccess = FileAccess.open(LIBRARY_PATH, FileAccess.READ)
	if not file:
		push_error("SongLibrary: Kütüphane dosyası okunamadı: %s" % error_string(FileAccess.get_open_error()))
		return

	var json_text: String = file.get_as_text()
	file.close()

	var json: JSON = JSON.new()
	var parse_err: Error = json.parse(json_text)
	if parse_err != OK:
		push_error("SongLibrary: JSON parse hatası: %s" % json.get_error_message())
		return

	var data: Variant = json.data
	if data is Array:
		for entry: Variant in data:
			if entry is Dictionary:
				_entries.append(entry as Dictionary)

	# Silinmiş dosyaları temizle
	_cleanup_missing_files()


## Kütüphaneyi JSON'a kaydet
func save_library() -> void:
	var file: FileAccess = FileAccess.open(LIBRARY_PATH, FileAccess.WRITE)
	if not file:
		push_error("SongLibrary: Kütüphane dosyası yazılamadı: %s" % error_string(FileAccess.get_open_error()))
		return

	var json_text: String = JSON.stringify(_entries, "\t")
	file.store_string(json_text)
	file.close()


## Dosya yolundan MP3 import et — kopyala, analiz et, kütüphaneye ekle
func import_song(source_path: String) -> void:
	# Dosya uzantısını kontrol et
	var extension: String = source_path.get_extension().to_lower()
	if extension != "mp3" and extension != "ogg" and extension != "wav":
		import_failed.emit("Desteklenmeyen dosya formatı: .%s (MP3, OGG veya WAV kullanın)" % extension)
		return

	# Dosya var mı kontrol et
	if not FileAccess.file_exists(source_path):
		import_failed.emit("Dosya bulunamadı: %s" % source_path)
		return

	# Benzersiz ID oluştur
	var song_id: String = _generate_id()
	var file_name: String = source_path.get_file()

	# Aynı isimde dosya varsa yeniden adlandır
	var dest_file_name: String = file_name
	var dest_path: String = SONGS_DIR + dest_file_name
	var counter: int = 1
	while FileAccess.file_exists(dest_path):
		var base_name: String = file_name.get_basename()
		dest_file_name = "%s_%d.%s" % [base_name, counter, extension]
		dest_path = SONGS_DIR + dest_file_name
		counter += 1

	# Dosyayı kopyala
	var copy_err: Error = DirAccess.copy_absolute(source_path, dest_path)
	if copy_err != OK:
		import_failed.emit("Dosya kopyalanamadı: %s" % error_string(copy_err))
		return

	# Ses dosyasını yükle ve analiz et
	var stream: AudioStream = _load_audio_stream(dest_path)
	if not stream:
		import_failed.emit("Ses dosyası yüklenemedi: %s" % dest_file_name)
		return

	# BPM algıla
	var bpm: float = BPMDetector.detect_bpm(stream)
	var genre: int = BPMDetector.detect_genre_from_bpm(bpm) as int
	var duration: float = stream.get_length()

	# Şarkı adını dosya adından çıkar (uzantısız)
	var song_name: String = file_name.get_basename().replace("_", " ").replace("-", " ")
	# İlk harfleri büyük yap
	song_name = _title_case(song_name)

	# Kütüphane girişi oluştur (pitch_weights: 5 sınıf için ağırlık, varsayılan hepsi 1.0)
	var entry: Dictionary = {
		"id": song_id,
		"name": song_name,
		"file_name": dest_file_name,
		"bpm": bpm,
		"genre": genre,
		"duration": duration,
		"pitch_weights": [1.0, 1.0, 1.0, 1.0, 1.0],
	}

	_entries.append(entry)
	save_library()

	song_imported.emit(entry)
	library_changed.emit()


## Şarkıyı kütüphaneden sil
func remove_song(song_id: String) -> void:
	var index: int = _find_entry_index(song_id)
	if index < 0:
		return

	var entry: Dictionary = _entries[index]

	# Dosyayı sil
	var file_path: String = SONGS_DIR + str(entry.get("file_name", ""))
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(file_path)

	# Cache'den kaldır
	_beat_map_cache.erase(song_id)

	# Girişi sil
	_entries.remove_at(index)
	save_library()
	library_changed.emit()


## Şarkı ID'sinden BeatMapData oluştur veya cache'den döndür
func get_beat_map(song_id: String) -> BeatMapData:
	# Cache kontrolü
	if _beat_map_cache.has(song_id):
		return _beat_map_cache[song_id] as BeatMapData

	var index: int = _find_entry_index(song_id)
	if index < 0:
		return null
	var entry: Dictionary = _entries[index]

	var file_path: String = SONGS_DIR + str(entry.get("file_name", ""))
	var stream: AudioStream = _load_audio_stream(file_path)
	if not stream:
		return null

	# Eski/eksik metadata'yı deterministik şekilde tamamla ve sakla
	var bpm_value: float = float(entry.get("bpm", 0.0))
	var genre_value: int = int(entry.get("genre", -1))
	var changed: bool = false
	if bpm_value <= 0.0:
		bpm_value = BPMDetector.detect_bpm(stream)
		entry["bpm"] = bpm_value
		changed = true
	if genre_value < 0:
		genre_value = int(BPMDetector.detect_genre_from_bpm(bpm_value))
		entry["genre"] = genre_value
		changed = true
	if changed:
		_entries[index] = entry
		save_library()

	# Şarkıya özel perde ağırlıkları (yoksa düz 1.0 x5)
	var pitch_weights: Array = _get_pitch_weights_from_entry(entry)

	# Beat map oluştur — GameState.density_mode ve pitch_weights kullan
	var beat_map: BeatMapData = RuntimeBeatMapGenerator.generate_from_stream(
		stream,
		str(entry.get("name", "Unknown")),
		GameState.density_mode,
		pitch_weights
	)

	if beat_map:
		# Kaydedilmiş BPM ve türü kullan (algılanan değil)
		# JSON sayıları float olarak döner — güvenli dönüşüm
		beat_map.bpm = bpm_value
		beat_map.genre = genre_value as BeatMapData.SongGenre
		_beat_map_cache[song_id] = beat_map

	return beat_map


## Şarkı ID'sinden AudioStream yükle — önizleme için
func get_audio_stream(song_id: String) -> AudioStream:
	var entry: Dictionary = get_entry(song_id)
	if entry.is_empty():
		return null

	var file_path: String = SONGS_DIR + str(entry.get("file_name", ""))
	return _load_audio_stream(file_path)


## Kütüphane girişini ID ile bul
func get_entry(song_id: String) -> Dictionary:
	for entry: Dictionary in _entries:
		if str(entry.get("id", "")) == song_id:
			return entry
	return {}


## Tüm girişleri döndür
func get_all_entries() -> Array[Dictionary]:
	return _entries


## Kütüphane boş mu
func is_empty() -> bool:
	return _entries.is_empty()


## Şarkı sayısı
func get_count() -> int:
	return _entries.size()


## Rastgele bir şarkı seç
func get_random_entry() -> Dictionary:
	if _entries.is_empty():
		return {}
	return _entries[randi_range(0, _entries.size() - 1)]


## ---- Yardımcı Fonksiyonlar ----

## Girişten perde ağırlıklarını oku — 5 eleman, yoksa [1,1,1,1,1]
func _get_pitch_weights_from_entry(entry: Dictionary) -> Array:
	var raw: Variant = entry.get("pitch_weights", null)
	if raw == null or not (raw is Array):
		return [1.0, 1.0, 1.0, 1.0, 1.0]
	var arr: Array = raw as Array
	if arr.size() != 5:
		return [1.0, 1.0, 1.0, 1.0, 1.0]
	var out: Array = []
	for i: int in range(5):
		var v: float = float(arr[i]) if i < arr.size() else 1.0
		out.append(maxf(0.01, v))  # Sıfır olmasın
	return out


## Ses dosyasını yükle — MP3, OGG, WAV desteği
func _load_audio_stream(file_path: String) -> AudioStream:
	var extension: String = file_path.get_extension().to_lower()

	match extension:
		"mp3":
			return _load_mp3(file_path)
		"ogg":
			return _load_ogg(file_path)
		"wav":
			return _load_wav(file_path)
		_:
			push_error("SongLibrary: Desteklenmeyen format: .%s" % extension)
			return null


## MP3 dosyasını runtime'da yükle
func _load_mp3(file_path: String) -> AudioStream:
	var file: FileAccess = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		push_error("SongLibrary: MP3 dosyası okunamadı: %s" % file_path)
		return null

	var data: PackedByteArray = file.get_buffer(file.get_length())
	file.close()

	var stream: AudioStreamMP3 = AudioStreamMP3.new()
	stream.data = data
	return stream


## OGG dosyasını runtime'da yükle
func _load_ogg(file_path: String) -> AudioStream:
	# OGG Vorbis — Godot'un ResourceLoader'ı ile yükle
	if ResourceLoader.exists(file_path):
		var res: Resource = ResourceLoader.load(file_path)
		if res is AudioStream:
			return res as AudioStream

	# user:// yolundaki OGG dosyalarını ham veri olarak yükle
	var file: FileAccess = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		return null

	var data: PackedByteArray = file.get_buffer(file.get_length())
	file.close()

	var stream: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_buffer(data)
	return stream


## WAV dosyasını runtime'da yükle
func _load_wav(file_path: String) -> AudioStream:
	# WAV — ResourceLoader ile dene (res:// yolları için)
	if ResourceLoader.exists(file_path):
		var res: Resource = ResourceLoader.load(file_path)
		if res is AudioStream:
			return res as AudioStream

	# user:// yolundaki WAV dosyaları runtime'da yüklenemez
	# AudioStreamWAV.data ham PCM bekler, WAV header parse gerekir
	# MP3 veya OGG formatı önerilir
	push_warning("SongLibrary: WAV dosyaları user:// yolundan yüklenemez. MP3 veya OGG kullanın.")
	return null


## Benzersiz ID oluştur
func _generate_id() -> String:
	var time_str: String = str(Time.get_unix_time_from_system())
	var rand_str: String = str(randi())
	return (time_str + rand_str).md5_text().substr(0, 12)


## Silinmiş dosyaları kütüphaneden temizle
func _cleanup_missing_files() -> void:
	var to_remove: Array[int] = []

	for i: int in range(_entries.size()):
		var file_path: String = SONGS_DIR + str(_entries[i].get("file_name", ""))
		if not FileAccess.file_exists(file_path):
			to_remove.append(i)

	# Tersten sil — index kaymasını önle
	to_remove.reverse()
	for idx: int in to_remove:
		_entries.remove_at(idx)

	if not to_remove.is_empty():
		save_library()


## Giriş indeksini ID ile bul
func _find_entry_index(song_id: String) -> int:
	for i: int in range(_entries.size()):
		if str(_entries[i].get("id", "")) == song_id:
			return i
	return -1


## İlk harfleri büyük yap
func _title_case(text: String) -> String:
	var words: PackedStringArray = text.split(" ")
	var result: PackedStringArray = PackedStringArray()
	for word: String in words:
		if word.length() > 0:
			result.append(word[0].to_upper() + word.substr(1))
	return " ".join(result)
