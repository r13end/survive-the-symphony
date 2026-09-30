extends Node

## Global oyun durumu — sahneler arası veri aktarımı için autoload
## Ana menüden oyun sahnesine şarkı bilgisi taşır

## Seçilen şarkı ID'si — ana menüden atanır, game.gd okur
var selected_song_id: String = ""

## Global yoğunluk modu — Easy / Moderate / Virtuoso
## 0=Easy,1=Moderate,2=Virtuoso (BeatMapData.DensityMode ile uyumlu olmalı)
var density_mode: int = 1

## Kütüphane girişleri — şarkı listesi (popup için)
var song_library_entries: Array[Dictionary] = []

## Geçerli şarkı ve önceden hazırlanmış beat map (SongSelect tarafından atanır)
var current_song_id: String = ""
var current_beat_map: BeatMapData = null

## Şarkıya özel düşman havuzu boyutu ve üst sınır — BeatMapAnalyzer'dan gelir
var enemy_pool_size: int = 50
var max_enemies: int = 80

## DEBUG: basit log yardımcı fonksiyonu — NDJSON satırını debug dosyasına ekler
## NOT: Hata üretmez; log yazılamazsa sessizce yutar (oyunu etkilemez).
func _debug_log(hypothesis_id: String, location: String, message: String, data: Dictionary) -> void:
	#region agent log
	var payload: Dictionary = {
		"sessionId": "b83f34",
		"runId": "run1_initial",
		"hypothesisId": hypothesis_id,
		"location": location,
		"message": message,
		"data": data,
		"timestamp": Time.get_ticks_msec()
	}
	var text: String = JSON.stringify(payload)
	var path: String = "res://.cursor/debug-b83f34.log"
	var file: FileAccess = null
	# READ_WRITE ile açmayı dene, yoksa WRITE ile oluştur
	file = FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.seek_end()
		file.store_line(text)
		file.close()
	#endregion
