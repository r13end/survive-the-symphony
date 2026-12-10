class_name SongBuffManager
extends Node

## Şarkı buff/debuff yöneticisi — şarkı başladığında buff uygular, bittiğinde kaldırır
## Oyuncu ve düşman stat'larını tür bazlı değiştirir

signal buffs_applied(player_buffs: Array[SongBuffData], enemy_buffs: Array[SongBuffData])
signal buffs_removed

## Oyuncu referansları — game.gd tarafından atanır
var _player: Node
var _passive_manager: PassiveManager

## Aktif buff'lar — kaldırma için saklanır
var _active_buffs: Array[SongBuffData] = []
var _is_active: bool = false

## Orijinal stat değerleri — geri yüklemek için
var _original_speed: float = 300.0
var _original_max_health: float = 100.0
var _original_regen: float = 0.0

## Düşman çarpanları — MusicSpawner tarafından okunur
var enemy_damage_multiplier: float = 1.0
var enemy_speed_multiplier: float = 1.0
var enemy_health_multiplier: float = 1.0


## Kurulum — game.gd'den çağrılır
func setup(player: Node, passive_manager: PassiveManager) -> void:
	_player = player
	_passive_manager = passive_manager


## Şarkı başladığında buff'ları uygula
func apply_buffs(beat_map: BeatMapData) -> void:
	if not beat_map:
		return
	if _is_active:
		remove_buffs()

	_active_buffs = beat_map.get_active_buffs()
	if _active_buffs.is_empty():
		return

	# Orijinal değerleri kaydet
	_save_original_stats()

	# Buff'ları kategorize et
	var player_buffs: Array[SongBuffData] = []
	var enemy_buffs: Array[SongBuffData] = []

	for buff: SongBuffData in _active_buffs:
		if buff.target == SongBuffData.TargetType.PLAYER:
			player_buffs.append(buff)
		else:
			enemy_buffs.append(buff)

	# Oyuncu buff'larını uygula
	_apply_player_buffs(player_buffs)

	# Düşman çarpanlarını hesapla
	_apply_enemy_buffs(enemy_buffs)

	_is_active = true
	buffs_applied.emit(player_buffs, enemy_buffs)


## Şarkı bittiğinde tüm buff'ları kaldır
func remove_buffs() -> void:
	if not _is_active:
		return

	# Oyuncu stat'larını geri yükle
	_restore_original_stats()

	# Düşman çarpanlarını sıfırla
	enemy_damage_multiplier = 1.0
	enemy_speed_multiplier = 1.0
	enemy_health_multiplier = 1.0

	_active_buffs.clear()
	_is_active = false
	buffs_removed.emit()


## Buff aktif mi
func is_active() -> bool:
	return _is_active


## Orijinal stat değerlerini kaydet
func _save_original_stats() -> void:
	if not _player:
		return

	if _player.has_node("VelocityComponent"):
		var vc: VelocityComponent = _player.get_node("VelocityComponent") as VelocityComponent
		_original_speed = vc.max_speed

	if _player.has_node("HealthComponent"):
		var hc: HealthComponent = _player.get_node("HealthComponent") as HealthComponent
		_original_max_health = hc.max_health
		_original_regen = hc.regen_per_second


## Oyuncu buff'larını uygula
func _apply_player_buffs(buffs: Array[SongBuffData]) -> void:
	if not _player:
		return

	for buff: SongBuffData in buffs:
		match buff.stat:
			SongBuffData.BuffStat.SPEED:
				if _player.has_node("VelocityComponent"):
					var vc: VelocityComponent = _player.get_node("VelocityComponent") as VelocityComponent
					vc.max_speed *= buff.multiplier

			SongBuffData.BuffStat.DAMAGE:
				# Hasar çarpanı — AbilityManager runtime'da okur
				# PassiveManager üzerinden uygulanır (get_multiplier ile)
				pass

			SongBuffData.BuffStat.MAX_HEALTH:
				if _player.has_node("HealthComponent"):
					var hc: HealthComponent = _player.get_node("HealthComponent") as HealthComponent
					var old_percent: float = hc.get_health_percent()
					hc.max_health *= buff.multiplier
					hc.current_health = hc.max_health * old_percent
					hc.health_changed.emit(hc.current_health, hc.max_health)

			SongBuffData.BuffStat.ATTACK_SPEED:
				if _player.has_node("AbilityManager"):
					var am: AbilityManager = _player.get_node("AbilityManager") as AbilityManager
					var current_mult: float = 1.0
					if _passive_manager:
						current_mult = _passive_manager.get_multiplier(PassiveData.StatType.ATTACK_SPEED)
					am.apply_attack_speed_multiplier(current_mult * buff.multiplier)

			SongBuffData.BuffStat.HEALTH_REGEN:
				if _player.has_node("HealthComponent"):
					var hc: HealthComponent = _player.get_node("HealthComponent") as HealthComponent
					hc.regen_per_second += buff.flat_bonus

			SongBuffData.BuffStat.PROJECTILE_SPEED:
				# Mermi hızı çarpanı — runtime'da okunur
				pass


## Düşman buff çarpanlarını hesapla
func _apply_enemy_buffs(buffs: Array[SongBuffData]) -> void:
	# Çarpanları sıfırla
	enemy_damage_multiplier = 1.0
	enemy_speed_multiplier = 1.0
	enemy_health_multiplier = 1.0

	for buff: SongBuffData in buffs:
		match buff.stat:
			SongBuffData.BuffStat.DAMAGE:
				enemy_damage_multiplier *= buff.multiplier
			SongBuffData.BuffStat.SPEED:
				enemy_speed_multiplier *= buff.multiplier
			SongBuffData.BuffStat.MAX_HEALTH:
				enemy_health_multiplier *= buff.multiplier


## Orijinal stat değerlerini geri yükle
func _restore_original_stats() -> void:
	if not _player:
		return

	# Hız geri yükle
	if _player.has_node("VelocityComponent"):
		var vc: VelocityComponent = _player.get_node("VelocityComponent") as VelocityComponent
		vc.max_speed = _original_speed

	# Max can geri yükle — mevcut canı max'ı aşmasın
	if _player.has_node("HealthComponent"):
		var hc: HealthComponent = _player.get_node("HealthComponent") as HealthComponent
		hc.max_health = _original_max_health
		hc.current_health = minf(hc.current_health, hc.max_health)
		hc.regen_per_second = _original_regen
		hc.health_changed.emit(hc.current_health, hc.max_health)

	# Saldırı hızını pasif çarpanına geri döndür
	if _player.has_node("AbilityManager") and _passive_manager:
		var am: AbilityManager = _player.get_node("AbilityManager") as AbilityManager
		am.apply_attack_speed_multiplier(_passive_manager.get_multiplier(PassiveData.StatType.ATTACK_SPEED))


## Oyuncu hasar çarpanını döndür — AbilityManager tarafından okunur
func get_player_damage_multiplier() -> float:
	if not _is_active:
		return 1.0

	var mult: float = 1.0
	for buff: SongBuffData in _active_buffs:
		if buff.target == SongBuffData.TargetType.PLAYER and buff.stat == SongBuffData.BuffStat.DAMAGE:
			mult *= buff.multiplier
	return mult


## Oyuncu mermi hızı çarpanını döndür
func get_player_projectile_speed_multiplier() -> float:
	if not _is_active:
		return 1.0

	var mult: float = 1.0
	for buff: SongBuffData in _active_buffs:
		if buff.target == SongBuffData.TargetType.PLAYER and buff.stat == SongBuffData.BuffStat.PROJECTILE_SPEED:
			mult *= buff.multiplier
	return mult


## Toplam düşman çarpanını döndür — MusicSpawner spawn sırasında kullanır
func get_total_enemy_multiplier() -> float:
	# Genel çarpan olarak max health kullan — en belirgin etki
	return enemy_health_multiplier
