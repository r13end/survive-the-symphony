class_name AbilityManager
extends Node2D

## Birden fazla yeteneği paralel çalıştırır — her biri kendi cooldown'ıyla ateş eder.
## Saldırı davranışı AbilityData.attack_strategy'ye delege edilir (Strategy Pattern).
## Yeni silah tipi eklemek için bu dosyaya dokunmana gerek yok.

signal ability_added(ability_name: String, level: int)
signal ability_upgraded(ability_name: String, new_level: int)

## Başlangıç yeteneği
@export var starting_ability: AbilityData

## Aynı anda taşınabilecek maksimum silah sayısı
@export var max_weapon_slots: int = 3

## ability_name -> { data, level, timer, persistent_data }
var _active_abilities: Dictionary = {}
var _enemies_in_range: Array[Node2D] = []
var _detection_area: Area2D
## Oyuncunun son baktığı yön — FACING target mode için
var _last_facing: Vector2 = Vector2.RIGHT
## Şarkı buff yöneticisi — gerektiğinde sahneden bulunur
var _song_buff_manager: SongBuffManager


func _ready() -> void:
	_setup_detection_area()

	if starting_ability:
		add_ability(starting_ability)


func _physics_process(_delta: float) -> void:
	# Oyuncunun yönünü takip et
	var player: Node2D = owner as Node2D
	if player and player.has_method("get_input_direction"):
		var dir: Vector2 = player.get_input_direction()
		if dir != Vector2.ZERO:
			_last_facing = dir.normalized()


## Silah slotu dolu mu kontrol et
func is_weapon_slots_full() -> bool:
	return _active_abilities.size() >= max_weapon_slots


## Mevcut aktif silah sayısı
func get_active_ability_count() -> int:
	return _active_abilities.size()


## Yetenek ekle veya seviye atla
func add_ability(data: AbilityData) -> void:
	if _active_abilities.has(data.ability_name):
		_upgrade_ability(data.ability_name)
		return

	# Slot limiti — yeni silah eklenemez
	if is_weapon_slots_full():
		return

	var timer: Timer = Timer.new()
	timer.wait_time = data.cooldown
	timer.one_shot = false
	timer.autostart = true
	add_child(timer)

	var entry: Dictionary = {
		"data": data,
		"level": 1,
		"timer": timer,
		"persistent_data": {},  # Kalıcı efektler için (orbit, aura vb.)
	}
	_active_abilities[data.ability_name] = entry
	timer.timeout.connect(_on_ability_timeout.bind(data.ability_name))

	# Strateji aktivasyonu — kalıcı efektler burada oluşturulur
	if data.attack_strategy:
		var ctx: AttackContext = _build_context(data, 1, null, entry["persistent_data"])
		data.attack_strategy.on_activate(ctx)

	ability_added.emit(data.ability_name, 1)


func _upgrade_ability(ability_name: String) -> void:
	var entry: Dictionary = _active_abilities[ability_name]
	var data: AbilityData = entry["data"] as AbilityData

	if entry["level"] >= data.max_ability_level:
		return

	entry["level"] += 1

	# Cooldown güncelle
	var new_cooldown: float = maxf(
		data.cooldown - data.cooldown_reduction_per_level * (entry["level"] - 1),
		0.1
	)
	var timer: Timer = entry["timer"] as Timer
	timer.wait_time = new_cooldown

	# Strateji upgrade callback'i
	if data.attack_strategy:
		var ctx: AttackContext = _build_context(data, entry["level"], null, entry["persistent_data"])
		data.attack_strategy.on_upgrade(ctx)

	ability_upgraded.emit(ability_name, entry["level"])


## Yeteneği kaldır — kalıcı efektleri temizle
func remove_ability(ability_name: String) -> void:
	if not _active_abilities.has(ability_name):
		return

	var entry: Dictionary = _active_abilities[ability_name]
	var data: AbilityData = entry["data"] as AbilityData

	# Strateji temizliği
	if data.attack_strategy:
		var ctx: AttackContext = _build_context(data, entry["level"], null, entry["persistent_data"])
		data.attack_strategy.cleanup(ctx)

	# Timer temizle
	var timer: Timer = entry["timer"] as Timer
	timer.queue_free()

	_active_abilities.erase(ability_name)


## Attack speed çarpanını tüm yetenek timer'larına uygula
func apply_attack_speed_multiplier(multiplier: float) -> void:
	for entry: Dictionary in _active_abilities.values():
		var data: AbilityData = entry["data"] as AbilityData
		var level: int = entry["level"] as int
		var base_cd: float = maxf(
			data.cooldown - data.cooldown_reduction_per_level * (level - 1),
			0.1
		)
		# Çarpan arttıkça cooldown kısalır
		var timer: Timer = entry["timer"] as Timer
		timer.wait_time = maxf(base_cd / multiplier, 0.05)


func has_ability(ability_name: String) -> bool:
	return _active_abilities.has(ability_name)


func get_ability_level(ability_name: String) -> int:
	if not _active_abilities.has(ability_name):
		return 0
	return _active_abilities[ability_name]["level"] as int


## Yetenek cooldown dolduğunda ateş et
func _on_ability_timeout(ability_name: String) -> void:
	if not _active_abilities.has(ability_name):
		return

	var entry: Dictionary = _active_abilities[ability_name]
	var data: AbilityData = entry["data"] as AbilityData
	var level: int = entry["level"] as int

	# Hedef bul (NONE ve FACING modları hedef gerektirmez)
	var target: Node2D = null
	match data.target_mode:
		AbilityData.TargetMode.NEAREST:
			target = _find_target(AbilityData.TargetMode.NEAREST)
			if not target:
				return
		AbilityData.TargetMode.RANDOM:
			target = _find_target(AbilityData.TargetMode.RANDOM)
			if not target:
				return
		AbilityData.TargetMode.FACING:
			target = null  # Yön bazlı — hedef gerekmez
		AbilityData.TargetMode.NONE:
			target = null  # Aura/orbit — hedef gerekmez

	_fire_ability(data, level, target, entry["persistent_data"])


func _fire_ability(data: AbilityData, level: int, target: Node2D, persistent_data: Dictionary) -> void:
	# Strateji varsa ona delege et
	if data.attack_strategy:
		var ctx: AttackContext = _build_context(data, level, target, persistent_data)
		data.attack_strategy.execute(ctx)
		return

	# Fallback: strateji yoksa eski projectile davranışı (geriye uyumluluk)
	_fire_legacy_projectile(data, level, target)


## AttackContext oluştur — tüm hesaplamaları burada yap
func _build_context(data: AbilityData, level: int, target: Node2D, persistent_data: Dictionary) -> AttackContext:
	var ctx: AttackContext = AttackContext.new()
	ctx.source = self
	ctx.facing_direction = _last_facing
	ctx.target = target
	ctx.enemies_in_range = _enemies_in_range.duplicate()
	ctx.level = level
	ctx.ability_data = data
	ctx.scene_tree = get_tree()
	ctx.spread_angle = data.spread_angle
	ctx.persistent_data = persistent_data

	# Seviye bazlı mermi sayısı (tam bölme — her N seviyede +1 mermi)
	var extra: int = 0
	if data.extra_projectile_every_n_levels > 0:
		extra = int((level - 1) / data.extra_projectile_every_n_levels)
	ctx.projectile_count = data.projectile_count + extra

	# Seviye bazlı hasar
	ctx.total_damage = data.damage + data.damage_per_level * (level - 1)

	# PassiveManager çarpanları
	var damage_mult: float = _get_passive_multiplier(PassiveData.StatType.DAMAGE)
	var speed_mult: float = _get_passive_multiplier(PassiveData.StatType.PROJECTILE_SPEED)
	# Şarkı buff çarpanları
	var song_damage_mult: float = 1.0
	var song_projectile_speed_mult: float = 1.0
	var sbm: SongBuffManager = _get_song_buff_manager()
	if sbm:
		song_damage_mult = sbm.get_player_damage_multiplier()
		song_projectile_speed_mult = sbm.get_player_projectile_speed_multiplier()
	ctx.total_damage *= damage_mult
	ctx.total_damage *= song_damage_mult
	ctx.projectile_speed = data.projectile_speed * speed_mult * song_projectile_speed_mult

	return ctx


## Game sahnesindeki SongBuffManager'ı bul ve cache'le
func _get_song_buff_manager() -> SongBuffManager:
	if _song_buff_manager and is_instance_valid(_song_buff_manager):
		return _song_buff_manager

	var scene: Node = get_tree().current_scene
	if not scene:
		return null

	var node: Node = scene.get_node_or_null("SongBuffManager")
	if node is SongBuffManager:
		_song_buff_manager = node as SongBuffManager
		return _song_buff_manager

	return null


## Eski mermi sistemi — attack_strategy olmayan yetenekler için geriye uyumluluk
func _fire_legacy_projectile(data: AbilityData, level: int, target: Node2D) -> void:
	if not data.projectile_scene:
		return

	var extra: int = 0
	if data.extra_projectile_every_n_levels > 0:
		extra = int((level - 1) / data.extra_projectile_every_n_levels)
	var count: int = data.projectile_count + extra

	var total_damage: float = data.damage + data.damage_per_level * (level - 1)
	var damage_mult: float = _get_passive_multiplier(PassiveData.StatType.DAMAGE)
	var speed_mult: float = _get_passive_multiplier(PassiveData.StatType.PROJECTILE_SPEED)
	total_damage *= damage_mult

	var base_direction: Vector2 = Vector2.RIGHT
	if target:
		base_direction = (target.global_position - global_position).normalized()

	var start_angle: float = base_direction.angle()
	var total_spread: float = deg_to_rad(data.spread_angle) * (count - 1)
	var first_angle: float = start_angle - total_spread / 2.0

	for i: int in range(count):
		var angle: float = first_angle + deg_to_rad(data.spread_angle) * i if count > 1 else start_angle
		var direction: Vector2 = Vector2(cos(angle), sin(angle))

		var projectile: Projectile = data.projectile_scene.instantiate() as Projectile
		if not projectile:
			continue

		get_tree().current_scene.add_child(projectile)
		projectile.global_position = global_position
		projectile.damage = total_damage
		projectile.speed = data.projectile_speed * speed_mult
		projectile.setup(direction)


## PassiveManager'dan stat çarpanı al
func _get_passive_multiplier(stat_type: PassiveData.StatType) -> float:
	var player: Node = owner
	if not player or not player.has_node("PassiveManager"):
		return 1.0
	var pm: PassiveManager = player.get_node("PassiveManager") as PassiveManager
	return pm.get_multiplier(stat_type)


## Hedef seçimi
func _find_target(mode: AbilityData.TargetMode) -> Node2D:
	# Geçersiz referansları temizle
	_enemies_in_range = _enemies_in_range.filter(
		func(e: Node2D) -> bool: return is_instance_valid(e) and e.visible
	)

	if _enemies_in_range.is_empty():
		return null

	match mode:
		AbilityData.TargetMode.NEAREST:
			return _get_nearest_enemy()
		AbilityData.TargetMode.RANDOM:
			return _enemies_in_range.pick_random()
		_:
			return _get_nearest_enemy()


func _get_nearest_enemy() -> Node2D:
	var nearest: Node2D = null
	var min_dist: float = INF

	for enemy: Node2D in _enemies_in_range:
		var dist: float = global_position.distance_squared_to(enemy.global_position)
		if dist < min_dist:
			min_dist = dist
			nearest = enemy

	return nearest


## Algılama alanını kod ile oluştur — en geniş yetenek radius'unu kullan
func _setup_detection_area() -> void:
	_detection_area = Area2D.new()
	_detection_area.collision_layer = 0
	_detection_area.collision_mask = 8  # Layer 4 — EnemyHitbox
	_detection_area.monitorable = false
	add_child(_detection_area)

	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 640.0  # Varsayılan geniş algılama (1080p ölçekli)
	shape.shape = circle
	_detection_area.add_child(shape)

	_detection_area.area_entered.connect(_on_area_entered)
	_detection_area.area_exited.connect(_on_area_exited)


func _on_area_entered(area: Area2D) -> void:
	var body: Node2D = area.get_parent() as Node2D
	if body is Enemy:
		_enemies_in_range.append(body)


func _on_area_exited(area: Area2D) -> void:
	var body: Node2D = area.get_parent() as Node2D
	if body:
		_enemies_in_range.erase(body)
