class_name BeatMapAnalyzer
extends RefCounted

## Beat map analiz aracı — notalardan havuz ve zorluk tahmini üretir

static func analyze_beat_map(beat_map: BeatMapData) -> Dictionary:
	if not beat_map or beat_map.notes.is_empty():
		return {
			"total_notes": 0,
			"max_notes_per_sec": 0,
			"recommended_pool_size": 30,
			"recommended_max_enemies": 40,
		}

	var notes: Array[NoteEvent] = beat_map.notes
	var total_notes: int = notes.size()

	# Notaların zamana göre sıralı olduğundan emin ol
	beat_map.sort_notes_by_time()

	# Kayan pencere ile 1 saniyedeki maksimum nota sayısını bul
	var window: float = 1.0
	var max_notes_per_sec: int = 0
	var start_idx: int = 0

	for i: int in range(total_notes):
		var t: float = notes[i].time
		while start_idx < total_notes and notes[start_idx].time < t - window:
			start_idx += 1
		var count: int = i - start_idx + 1
		if count > max_notes_per_sec:
			max_notes_per_sec = count

	# Heuristikler — düşük seviye bilgisayarları da düşünerek konservatif tut
	var pool_size: int = clamp(max_notes_per_sec * 3, 30, 200)
	var max_enemies: int = clamp(max_notes_per_sec * 4, 40, 150)

	return {
		"total_notes": total_notes,
		"max_notes_per_sec": max_notes_per_sec,
		"recommended_pool_size": pool_size,
		"recommended_max_enemies": max_enemies,
	}

