class_name BeatMapData
extends Resource

## Bir şarkının beat haritası — nota zamanlamaları, şerit bilgileri ve tür buff'ları

## Şarkı türü — her tür farklı buff/debuff kombinasyonu verir
enum SongGenre {
	ALLEGRO,   # Hızlı/neşeli — hız ve saldırı hızı buff'ı
	FORTE,     # Güçlü/agresif — hasar buff'ı
	ADAGIO,    # Yavaş/sakin — can yenileme ve max can buff'ı
	STACCATO,  # Keskin/ritmik — saldırı hızı ve mermi hızı buff'ı
	DOLCE,     # Tatlı/nazik — max can ve can yenileme buff'ı
	CUSTOM,    # Özel — song_buffs dizisinden okunur
}

## Nota yoğunluk modu — aynı şarkıyı farklı zorlukta oynatmak için
enum DensityMode {
	EASY,
	MODERATE,
	VIRTUOSO,
}

@export_group("Song Info")
## Şarkı adı
@export var song_name: String = ""
## Şarkı ses dosyası
@export var audio_stream: AudioStream
## Dakikadaki vuruş sayısı
@export var bpm: float = 120.0

@export_group("Genre & Buffs")
## Şarkı türü — buff/debuff'ları belirler
@export var genre: SongGenre = SongGenre.ALLEGRO
## Özel buff listesi — sadece CUSTOM türünde kullanılır
@export var song_buffs: Array[SongBuffData] = []

@export_group("Notes")
## Nota olayları listesi — zamana göre sıralı olmalı
@export var notes: Array[NoteEvent] = []

@export_group("Difficulty")
## Temel zorluk çarpanı (1.0 = normal)
@export var base_difficulty: float = 1.0
## Beat map üretiminde kullanılan yoğunluk modu
@export var density_mode: DensityMode = DensityMode.MODERATE


## Notaları zamana göre sırala — editörde karışık eklenmişse düzeltir
func sort_notes_by_time() -> void:
	notes.sort_custom(func(a: NoteEvent, b: NoteEvent) -> bool:
		return a.time < b.time
	)


## Toplam şarkı süresini döndür — önce ses dosyası süresi, yoksa son nota zamanı
func get_duration() -> float:
	# Ses dosyasının gerçek süresini kullan
	if audio_stream:
		var length: float = audio_stream.get_length()
		if length > 0.0:
			return length

	# Fallback — son notanın zamanı
	if notes.is_empty():
		return 0.0
	return notes[-1].time


## Aktif buff listesini döndür — tür preset veya özel
func get_active_buffs() -> Array[SongBuffData]:
	if genre == SongGenre.CUSTOM:
		return song_buffs
	return _get_genre_preset_buffs()


## Tür preset buff'larını oluştur
func _get_genre_preset_buffs() -> Array[SongBuffData]:
	var buffs: Array[SongBuffData] = []

	match genre:
		SongGenre.ALLEGRO:
			# Oyuncu: +%30 hız, +%15 saldırı hızı
			buffs.append(_make_buff(SongBuffData.TargetType.PLAYER, SongBuffData.BuffStat.SPEED, 1.3))
			buffs.append(_make_buff(SongBuffData.TargetType.PLAYER, SongBuffData.BuffStat.ATTACK_SPEED, 1.15))
			# Düşman: +%25 hız, +%10 hasar
			buffs.append(_make_buff(SongBuffData.TargetType.ENEMY, SongBuffData.BuffStat.SPEED, 1.25))
			buffs.append(_make_buff(SongBuffData.TargetType.ENEMY, SongBuffData.BuffStat.DAMAGE, 1.1))

		SongGenre.FORTE:
			# Oyuncu: +%40 hasar
			buffs.append(_make_buff(SongBuffData.TargetType.PLAYER, SongBuffData.BuffStat.DAMAGE, 1.4))
			# Düşman: +%30 max can, +%20 hasar
			buffs.append(_make_buff(SongBuffData.TargetType.ENEMY, SongBuffData.BuffStat.MAX_HEALTH, 1.3))
			buffs.append(_make_buff(SongBuffData.TargetType.ENEMY, SongBuffData.BuffStat.DAMAGE, 1.2))

		SongGenre.ADAGIO:
			# Oyuncu: +3 HP regen, +%20 max can
			buffs.append(_make_buff(SongBuffData.TargetType.PLAYER, SongBuffData.BuffStat.HEALTH_REGEN, 1.0, 3.0))
			buffs.append(_make_buff(SongBuffData.TargetType.PLAYER, SongBuffData.BuffStat.MAX_HEALTH, 1.2))
			# Düşman: +%40 max can, -%20 hız
			buffs.append(_make_buff(SongBuffData.TargetType.ENEMY, SongBuffData.BuffStat.MAX_HEALTH, 1.4))
			buffs.append(_make_buff(SongBuffData.TargetType.ENEMY, SongBuffData.BuffStat.SPEED, 0.8))

		SongGenre.STACCATO:
			# Oyuncu: +%25 saldırı hızı, +%20 mermi hızı
			buffs.append(_make_buff(SongBuffData.TargetType.PLAYER, SongBuffData.BuffStat.ATTACK_SPEED, 1.25))
			buffs.append(_make_buff(SongBuffData.TargetType.PLAYER, SongBuffData.BuffStat.PROJECTILE_SPEED, 1.2))
			# Düşman: +%15 hız, +%15 hasar
			buffs.append(_make_buff(SongBuffData.TargetType.ENEMY, SongBuffData.BuffStat.SPEED, 1.15))
			buffs.append(_make_buff(SongBuffData.TargetType.ENEMY, SongBuffData.BuffStat.DAMAGE, 1.15))

		SongGenre.DOLCE:
			# Oyuncu: +%30 max can, +2 HP regen
			buffs.append(_make_buff(SongBuffData.TargetType.PLAYER, SongBuffData.BuffStat.MAX_HEALTH, 1.3))
			buffs.append(_make_buff(SongBuffData.TargetType.PLAYER, SongBuffData.BuffStat.HEALTH_REGEN, 1.0, 2.0))
			# Düşman: -%10 hasar, +%20 max can
			buffs.append(_make_buff(SongBuffData.TargetType.ENEMY, SongBuffData.BuffStat.DAMAGE, 0.9))
			buffs.append(_make_buff(SongBuffData.TargetType.ENEMY, SongBuffData.BuffStat.MAX_HEALTH, 1.2))

	return buffs


## Yardımcı — SongBuffData oluştur
static func _make_buff(
	target: SongBuffData.TargetType,
	stat: SongBuffData.BuffStat,
	multiplier: float = 1.0,
	flat_bonus: float = 0.0
) -> SongBuffData:
	var buff: SongBuffData = SongBuffData.new()
	buff.target = target
	buff.stat = stat
	buff.multiplier = multiplier
	buff.flat_bonus = flat_bonus
	return buff
