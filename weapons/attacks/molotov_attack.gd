class_name MolotovAttack
extends BaseAttack

## Yerden alan hasarı — gökten düşen şişe, yerde ateş havuzu bırakır.
## İki fazlı: düşme animasyonu (Tween) + statik DoT alanı.

@export var drop_radius: float = 240.0       ## Düşme noktası rastgele yarıçapı
@export var fall_duration: float = 0.4        ## Düşme süresi (saniye)
@export var pool_radius: float = 64.0         ## Ateş havuzu yarıçapı
@export var pool_duration: float = 3.0        ## Havuzun yerde kalma süresi
@export var tick_interval: float = 0.5        ## Hasar tick aralığı
@export var pool_radius_per_level: float = 5.0
@export var pool_duration_per_level: float = 0.3


func execute(ctx: AttackContext) -> void:
	for i: int in range(ctx.projectile_count):
		_spawn_molotov(ctx)


func _spawn_molotov(ctx: AttackContext) -> void:
	# Rastgele düşme noktası hesapla
	var offset: Vector2 = Vector2(
		randf_range(-drop_radius, drop_radius),
		randf_range(-drop_radius, drop_radius)
	)
	var landing_pos: Vector2 = ctx.source.global_position + offset

	# Düşme görseli — molotov.webp ile sprite
	var marker: Node2D = Node2D.new()
	marker.global_position = Vector2(landing_pos.x, landing_pos.y - 320.0)
	if ctx.ability_data and ctx.ability_data.icon:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = ctx.ability_data.icon
		sprite.self_modulate = Color.WHITE
		sprite.scale = Vector2(0.5, 0.5)
		marker.add_child(sprite)
	ctx.scene_tree.current_scene.add_child(marker)

	# Tween ile düşür
	var tween: Tween = marker.create_tween()
	tween.tween_property(marker, "global_position", landing_pos, fall_duration)
	tween.tween_callback(_create_fire_pool.bind(ctx, landing_pos, marker))


## Yerde ateş havuzu oluştur
func _create_fire_pool(ctx: AttackContext, pos: Vector2, marker: Node2D) -> void:
	# Düşme marker'ını temizle
	if is_instance_valid(marker):
		marker.queue_free()

	var pool: Area2D = Area2D.new()
	pool.name = "FirePool"
	pool.collision_layer = 16
	pool.collision_mask = 8
	pool.global_position = pos

	# Ateş havuzu görseli — kan kırmızısı, nadiren görünür (düşük opacity)
	if ctx.ability_data and ctx.ability_data.icon:
		var pool_sprite: Sprite2D = Sprite2D.new()
		pool_sprite.texture = ctx.ability_data.icon
		pool_sprite.self_modulate = Color(0.6, 0.05, 0.05, 0.22)
		var r: float = pool_radius + pool_radius_per_level * (ctx.level - 1)
		pool_sprite.scale = Vector2(r / 32.0, r / 32.0)
		pool.add_child(pool_sprite)

	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = pool_radius + pool_radius_per_level * (ctx.level - 1)
	shape.shape = circle
	pool.add_child(shape)

	ctx.scene_tree.current_scene.add_child(pool)

	# DoT timer — periyodik hasar
	var damage: float = ctx.total_damage
	var tick: float = tick_interval
	var duration: float = pool_duration + pool_duration_per_level * (ctx.level - 1)

	var tick_timer: Timer = Timer.new()
	tick_timer.wait_time = tick
	tick_timer.one_shot = false
	tick_timer.autostart = true
	pool.add_child(tick_timer)

	tick_timer.timeout.connect(
		func() -> void:
			if not is_instance_valid(pool):
				return
			var areas: Array[Area2D] = pool.get_overlapping_areas()
			for area: Area2D in areas:
				var enemy: Node2D = area.get_parent()
				if enemy:
					_deal_damage_to(enemy, damage)
	)

	# Havuz süresi dolunca temizle
	ctx.scene_tree.create_timer(duration).timeout.connect(
		func() -> void:
			if is_instance_valid(pool):
				pool.queue_free()
	)
