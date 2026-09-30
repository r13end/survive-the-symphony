class_name WhipAttack
extends BaseAttack

## Yatay vuruş — karakterin önünde anlık hasar alanı oluşturur.
## Yüksek seviyede arkaya da vurur.

@export var hit_width: float = 160.0   ## Vuruş genişliği (piksel)
@export var hit_height: float = 48.0   ## Vuruş yüksekliği (piksel)
@export var hit_duration: float = 0.15 ## Hitbox'ın aktif kalma süresi
@export var hit_offset: float = 88.0   ## Karakterden uzaklık
@export var speed_reach_factor: float = 0.12  ## Hız * factor ek mesafe (örn. 480 hız → ~58 px)
@export var back_strike_level: int = 3 ## Bu seviyeden itibaren arkaya da vurur
@export var knockback_force: float = 240.0


func execute(ctx: AttackContext) -> void:
	var forward: Vector2 = ctx.facing_direction.normalized()
	if forward == Vector2.ZERO:
		forward = Vector2.RIGHT

	_spawn_hitbox(ctx, forward)
	if ctx.level >= back_strike_level:
		_spawn_hitbox(ctx, -forward)


## Anlık hitbox oluştur — kısa süre sonra kendini yok eder
func _spawn_hitbox(ctx: AttackContext, direction: Vector2) -> void:
	var player: Node2D = ctx.source
	var speed: float = 0.0
	var vc: Node = player.get_node_or_null("VelocityComponent")
	if vc:
		var vel: Variant = vc.get("velocity")
		if vel is Vector2:
			speed = (vel as Vector2).length()
	var effective_offset: float = hit_offset + speed * speed_reach_factor

	var hitbox: Area2D = Area2D.new()
	hitbox.collision_layer = 16  # Projectile katmanı
	hitbox.collision_mask = 8    # EnemyHurtbox katmanı
	hitbox.global_position = player.global_position + direction * effective_offset
	hitbox.rotation = direction.angle()

	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(hit_width, hit_height)
	shape.shape = rect
	shape.position = Vector2.ZERO
	hitbox.add_child(shape)

	# Görsel — whip.webp; yön baktığımız yöndeyse üstte (z_index=1), değilse altta (z_index=0)
	var facing: Vector2 = ctx.facing_direction.normalized()
	var is_forward: bool = direction.dot(facing) > 0.0
	if ctx.ability_data and ctx.ability_data.icon:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = ctx.ability_data.icon
		sprite.self_modulate = Color.WHITE
		sprite.scale = Vector2(hit_width / 64.0, hit_height / 64.0)
		sprite.z_index = 1 if is_forward else 0
		hitbox.add_child(sprite)

	ctx.scene_tree.current_scene.add_child(hitbox)

	# Hasar uygula — alan içindeki düşmanlara
	var damage: float = ctx.total_damage
	var origin: Vector2 = ctx.source.global_position
	var kb_force: float = knockback_force

	# Bir frame bekle ki physics alanı aktif olsun
	hitbox.area_entered.connect(
		func(area: Area2D) -> void:
			var enemy: Node2D = area.get_parent()
			if not enemy:
				return
			_deal_damage_to(enemy, damage)
			_apply_knockback(enemy, origin, kb_force)
	)

	# Kısa süre sonra temizle
	var tree: SceneTree = ctx.scene_tree
	tree.create_timer(hit_duration).timeout.connect(hitbox.queue_free)
