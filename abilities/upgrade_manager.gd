class_name UpgradeManager
extends Node

## Seviye atlayınca rastgele yetenek/pasif seçenekleri sunar

@export_group("Upgrade Pool")
## Tüm olası yetenekler
@export var ability_pool: Array[AbilityData] = []
## Tüm olası pasifler
@export var passive_pool: Array[PassiveData] = []

@export_group("Settings")
## Her seviye atlayışta kaç seçenek gösterilsin
@export var choices_per_level: int = 3
## Yeni silah seçtiren seviyeler (örn: 1, 4, 7)
@export var weapon_pick_levels: Array[int] = [1, 4, 7]

var _ability_manager: AbilityManager
var _passive_manager: PassiveManager
var _upgrade_ui: Node
var _current_level: int = 0


func setup(ability_mgr: AbilityManager, passive_mgr: PassiveManager, ui: Node) -> void:
	_ability_manager = ability_mgr
	_passive_manager = passive_mgr
	_upgrade_ui = ui


## Seviye atlayınca çağrılır — seviye numarasına göre seçenek türünü belirle
func show_upgrade_choices(player_level: int) -> void:
	_current_level = player_level
	var options: Array[Dictionary] = _generate_options()
	if options.is_empty():
		return

	get_tree().paused = true

	if _upgrade_ui and _upgrade_ui.has_method("show_choices"):
		_upgrade_ui.show_choices(options)


## Oyuncu bir seçenek seçtiğinde çağrılır
func apply_choice(choice: Dictionary) -> void:
	var type: String = choice.get("type", "") as String
	if type == "ability":
		var data: AbilityData = choice["data"] as AbilityData
		_ability_manager.add_ability(data)
	elif type == "passive":
		var data: PassiveData = choice["data"] as PassiveData
		_passive_manager.add_passive(data)

	get_tree().paused = false


## Seviyeye göre doğru seçenek listesini oluştur
func _generate_options() -> Array[Dictionary]:
	# Silah seçim seviyesi mi ve slot açık mı?
	var is_weapon_level: bool = _current_level in weapon_pick_levels
	var slots_full: bool = _ability_manager.is_weapon_slots_full()

	if is_weapon_level and not slots_full:
		return _generate_new_weapon_options()

	return _generate_mixed_options()


## Silah seçim seviyesi — sadece henüz sahip olunmayan yeni silahlar
func _generate_new_weapon_options() -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []

	for data: AbilityData in ability_pool:
		var level: int = _ability_manager.get_ability_level(data.ability_name)
		# Sadece yeni silahlar (sahip olunmayanlar)
		if level > 0:
			continue

		candidates.append({
			"type": "ability",
			"data": data,
			"label": "NEW: %s" % data.ability_name,
			"description": data.description,
			"icon": data.icon,
		})

	candidates.shuffle()
	var count: int = mini(choices_per_level, candidates.size())
	return candidates.slice(0, count)


## Normal seviye — mevcut silah upgrade'leri + pasifler (yeni silah yok)
func _generate_mixed_options() -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var slots_full: bool = _ability_manager.is_weapon_slots_full()

	for data: AbilityData in ability_pool:
		var level: int = _ability_manager.get_ability_level(data.ability_name)
		if level >= data.max_ability_level:
			continue
		if level == 0 and slots_full:
			continue  # Slot dolu, yeni silah sunma
		if level == 0:
			continue  # Normal seviyede yeni silah sunma

		candidates.append({
			"type": "ability",
			"data": data,
			"label": "%s Lv.%d → %d" % [data.ability_name, level, level + 1],
			"description": data.description,
			"icon": data.icon,
		})

	# Pasifler
	for data: PassiveData in passive_pool:
		var level: int = _passive_manager.get_passive_level(data.passive_name)
		if level >= data.max_passive_level:
			continue

		var label: String = ""
		if level == 0:
			label = "NEW: %s" % data.passive_name
		else:
			label = "%s Lv.%d → %d" % [data.passive_name, level, level + 1]

		candidates.append({
			"type": "passive",
			"data": data,
			"label": label,
			"description": data.description,
			"icon": data.icon,
		})

	candidates.shuffle()
	var count: int = mini(choices_per_level, candidates.size())
	return candidates.slice(0, count)
