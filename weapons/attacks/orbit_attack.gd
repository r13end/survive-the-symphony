class_name OrbitAttack
extends BaseAttack

## Yörünge saldırısı — oyuncunun etrafında dönen nesneler (Yoyo).
## Kalıcı: bir kez oluşturulur, sürekli döner, temas eden düşmana hasar verir.

@export var orbit_radius: float = 96.0
@export var orbit_speed: float = 3.0       ## Radyan/saniye
@export var radius_per_level: float = 5.0
@export var speed_per_level: float = 0.3


## İlk aktivasyonda yörünge nesnelerini oluştur
func on_activate(ctx: AttackContext) -> void:
	if ctx.persistent_data.has("orbit_container"):
		return

	# Tüm orbit'leri tutan container — AbilityManager'ın child'ı
	var container: Node2D = Node2D.new()
	container.name = "OrbitContainer"
	ctx.source.add_child(container)

	ctx.persistent_data["orbit_container"] = container
	ctx.persistent_data["orbit_nodes"] = [] as Array[Area2D]
	ctx.persistent_data["orbit_angles"] = [] as Array[float]

	_sync_orbit_count(ctx)


## Cooldown tetiklendiğinde — hasar pulse'ı + seviye cache güncelle
func execute(ctx: AttackContext) -> void:
	if not ctx.persistent_data.has("orbit_container"):
		on_activate(ctx)

	var container: Node2D = ctx.persistent_data.get("orbit_container") as Node2D
	if not container or not is_instance_valid(container):
		return

	# Seviye cache'ini güncelle — timer lambda bunu okur
	ctx.persistent_data["_cached_level"] = ctx.level

	var nodes: Array = ctx.persistent_data.get("orbit_nodes", []) as Array

	# Her orbit node'unun hasarını güncelle + pulse hasar
	for node: Area2D in nodes:
		if not is_instance_valid(node):
			continue
		node.set_meta("damage", ctx.total_damage)

		var areas: Array[Area2D] = node.get_overlapping_areas()
		for area: Area2D in areas:
			var enemy: Node2D = area.get_parent()
			if enemy:
				_deal_damage_to(enemy, ctx.total_damage)


## Seviye atladığında yeni orbit nesnesi ekle
func on_upgrade(ctx: AttackContext) -> void:
	_sync_orbit_count(ctx)


## Orbit sayısını projectile_count ile eşitle
func _sync_orbit_count(ctx: AttackContext) -> void:
	var container: Node2D = ctx.persistent_data.get("orbit_container") as Node2D
	if not container or not is_instance_valid(container):
		return

	var nodes: Array = ctx.persistent_data.get("orbit_nodes", []) as Array
	var angles: Array = ctx.persistent_data.get("orbit_angles", []) as Array
	var desired_count: int = ctx.projectile_count

	# Eksik olanları oluştur
	while nodes.size() < desired_count:
		var orbit: Area2D = _create_orbit_node(ctx)
		container.add_child(orbit)
		nodes.append(orbit)
		angles.append(0.0)

	ctx.persistent_data["orbit_nodes"] = nodes
	ctx.persistent_data["orbit_angles"] = angles

	# Açı dağılımını eşit yap
	_redistribute_angles(ctx)

	# Hareket process'ini başlat (henüz yoksa)
	if not ctx.persistent_data.has("process_active"):
		_start_orbit_process(ctx)
		ctx.persistent_data["process_active"] = true


func _create_orbit_node(ctx: AttackContext) -> Area2D:
	var orbit: Area2D = Area2D.new()
	orbit.collision_layer = 16  # Projectile
	orbit.collision_mask = 8    # EnemyHurtbox
	orbit.monitoring = true
	orbit.monitorable = false

	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 8.0
	shape.shape = circle
	orbit.add_child(shape)

	# Görsel — ability icon varsa kullan, yoksa fallback
	var sprite: Sprite2D = Sprite2D.new()
	if ctx.ability_data and ctx.ability_data.icon:
		sprite.texture = ctx.ability_data.icon
		sprite.self_modulate = Color.WHITE
	else:
		sprite.texture = _get_fallback_texture()
		sprite.self_modulate = Color(1.0, 0.85, 0.2, 1.0)
	sprite.scale = Vector2(0.6, 0.6)
	orbit.add_child(sprite)

	orbit.set_meta("damage", ctx.total_damage)

	# Temas halinde hasar — area_entered sinyali
	orbit.area_entered.connect(
		func(area: Area2D) -> void:
			if not is_instance_valid(orbit):
				return
			var enemy: Node2D = area.get_parent()
			if enemy:
				_deal_damage_to(enemy, orbit.get_meta("damage", 0.0))
	)

	return orbit


## Yedek texture — icon yoksa yoyo art kullan
func _get_fallback_texture() -> Texture2D:
	return load("res://art/weapon/yoyo.webp") as Texture2D


## Tüm orbit nesnelerinin açı dağılımını eşit yap
func _redistribute_angles(ctx: AttackContext) -> void:
	var angles: Array = ctx.persistent_data.get("orbit_angles", []) as Array
	var count: int = angles.size()
	if count == 0:
		return

	for i: int in range(count):
		angles[i] = TAU / count * i

	ctx.persistent_data["orbit_angles"] = angles


## SceneTree process ile orbit pozisyonlarını sürekli güncelle
func _start_orbit_process(ctx: AttackContext) -> void:
	var container: Node2D = ctx.persistent_data.get("orbit_container") as Node2D
	if not container or not is_instance_valid(container):
		return

	# persistent_data referanslarını lambda'ya bağla
	var p_data: Dictionary = ctx.persistent_data
	var base_radius: float = orbit_radius
	var base_speed: float = orbit_speed
	var r_per_lvl: float = radius_per_level
	var s_per_lvl: float = speed_per_level

	# Timer bazlı güncelleme — her frame orbit pozisyonlarını hesapla
	var timer: Timer = Timer.new()
	timer.wait_time = 0.016  # ~60fps
	timer.one_shot = false
	timer.autostart = true
	container.add_child(timer)

	timer.timeout.connect(
		func() -> void:
			if not is_instance_valid(container):
				return

			var nodes: Array = p_data.get("orbit_nodes", []) as Array
			var angles: Array = p_data.get("orbit_angles", []) as Array
			var level: int = p_data.get("_cached_level", 1) as int
			var current_speed: float = base_speed + s_per_lvl * (level - 1)
			var current_radius: float = base_radius + r_per_lvl * (level - 1)
			var dt: float = timer.wait_time

			for i: int in range(mini(nodes.size(), angles.size())):
				var node: Area2D = nodes[i] as Area2D
				if not is_instance_valid(node):
					continue

				angles[i] = angles[i] + current_speed * dt
				node.position = Vector2(
					cos(angles[i]) * current_radius,
					sin(angles[i]) * current_radius
				)
	)

	# Seviye bilgisini cache'le
	ctx.persistent_data["_cached_level"] = ctx.level


func cleanup(ctx: AttackContext) -> void:
	var container: Node2D = ctx.persistent_data.get("orbit_container") as Node2D
	if container and is_instance_valid(container):
		container.queue_free()
	ctx.persistent_data.erase("orbit_container")
	ctx.persistent_data.erase("orbit_nodes")
	ctx.persistent_data.erase("orbit_angles")
	ctx.persistent_data.erase("process_active")
	ctx.persistent_data.erase("_cached_level")
