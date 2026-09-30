class_name PassiveManager
extends Node

## Pasif buff'ları yönetir — stat çarpanlarını hesaplar ve bileşenlere uygular

signal passive_added(passive_name: String, level: int)
signal passive_upgraded(passive_name: String, new_level: int)

var _active_passives: Dictionary = {}  # passive_name -> { data, level }


## Pasif ekle veya seviye atla
func add_passive(data: PassiveData) -> void:
	if _active_passives.has(data.passive_name):
		_upgrade_passive(data.passive_name)
		return

	_active_passives[data.passive_name] = {
		"data": data,
		"level": 1,
	}
	_apply_all_passives()
	passive_added.emit(data.passive_name, 1)


func _upgrade_passive(passive_name: String) -> void:
	var entry: Dictionary = _active_passives[passive_name]
	var data: PassiveData = entry["data"] as PassiveData

	if entry["level"] >= data.max_passive_level:
		return

	entry["level"] += 1
	_apply_all_passives()
	passive_upgraded.emit(passive_name, entry["level"])


func has_passive(passive_name: String) -> bool:
	return _active_passives.has(passive_name)


func get_passive_level(passive_name: String) -> int:
	if not _active_passives.has(passive_name):
		return 0
	return _active_passives[passive_name]["level"] as int


## Belirli stat tipi için toplam çarpanı hesapla (1.0 = baz)
func get_multiplier(stat_type: PassiveData.StatType) -> float:
	var multiplier: float = 1.0

	for entry: Dictionary in _active_passives.values():
		var data: PassiveData = entry["data"] as PassiveData
		var level: int = entry["level"] as int

		if data.stat_type == stat_type:
			multiplier += data.bonus_per_level * level

	return multiplier


## Düz toplam bonus hesapla (regen gibi çarpan değil toplam değer)
func get_flat_bonus(stat_type: PassiveData.StatType) -> float:
	var total: float = 0.0

	for entry: Dictionary in _active_passives.values():
		var data: PassiveData = entry["data"] as PassiveData
		var level: int = entry["level"] as int

		if data.stat_type == stat_type:
			total += data.bonus_per_level * level

	return total


## Tüm pasifleri bileşenlere uygula — her upgrade'de çağrılır
func _apply_all_passives() -> void:
	var player: Node = owner
	if not player:
		return

	# SPEED → VelocityComponent.max_speed
	if player.has_node("VelocityComponent"):
		var vc: VelocityComponent = player.get_node("VelocityComponent") as VelocityComponent
		vc.max_speed = 300.0 * get_multiplier(PassiveData.StatType.SPEED)

	# MAX_HEALTH → HealthComponent.max_health (yüzdeyi koru)
	if player.has_node("HealthComponent"):
		var hc: HealthComponent = player.get_node("HealthComponent") as HealthComponent
		var old_percent: float = hc.get_health_percent()
		hc.max_health = 100.0 * get_multiplier(PassiveData.StatType.MAX_HEALTH)
		hc.current_health = hc.max_health * old_percent
		hc.health_changed.emit(hc.current_health, hc.max_health)

	# HEALTH_REGEN → HealthComponent.regen_per_second (düz değer, çarpan değil)
	if player.has_node("HealthComponent"):
		var hc: HealthComponent = player.get_node("HealthComponent") as HealthComponent
		hc.regen_per_second = get_flat_bonus(PassiveData.StatType.HEALTH_REGEN)

	# ATTACK_SPEED → AbilityManager'daki tüm timer'ları güncelle
	if player.has_node("AbilityManager"):
		var am: AbilityManager = player.get_node("AbilityManager") as AbilityManager
		am.apply_attack_speed_multiplier(get_multiplier(PassiveData.StatType.ATTACK_SPEED))

	# DAMAGE, COOLDOWN_REDUCTION, PROJECTILE_SPEED, PICKUP_RADIUS
	# Bunlar runtime'da get_multiplier() ile okunur, doğrudan uygulanmaz
