class_name AuraAttack
extends BaseAttack

## Alan hasarı — oyuncunun etrafında dairesel hasar alanı.
## Cooldown her tetiklendiğinde pulse yaparak alan içindeki düşmanlara hasar verir.

@export var aura_radius: float = 128.0
@export var knockback_force: float = 320.0
@export var radius_per_level: float = 16.0  ## Seviye başına yarıçap artışı

## Kalıcı aura node'u oluştur — ilk aktivasyonda
func on_activate(ctx: AttackContext) -> void:
	if ctx.persistent_data.has("aura_area"):
		return

	var aura: Area2D = Area2D.new()
	aura.name = "AuraArea"
	aura.collision_layer = 16  # Projectile
	aura.collision_mask = 8    # EnemyHurtbox
	aura.monitoring = true
	aura.monitorable = false

	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = aura_radius
	shape.shape = circle
	aura.add_child(shape)

	ctx.source.add_child(aura)
	ctx.persistent_data["aura_area"] = aura
	ctx.persistent_data["aura_shape"] = circle


## Cooldown tetiklendiğinde pulse — alan içindeki düşmanlara hasar
func execute(ctx: AttackContext) -> void:
	var aura: Area2D = ctx.persistent_data.get("aura_area") as Area2D
	if not aura or not is_instance_valid(aura):
		on_activate(ctx)
		aura = ctx.persistent_data.get("aura_area") as Area2D
		if not aura:
			return

	var areas: Array[Area2D] = aura.get_overlapping_areas()
	for area: Area2D in areas:
		var enemy: Node2D = area.get_parent()
		if not enemy:
			continue
		_deal_damage_to(enemy, ctx.total_damage)
		_apply_knockback(enemy, ctx.source.global_position, knockback_force)


## Seviye atladığında yarıçapı büyüt
func on_upgrade(ctx: AttackContext) -> void:
	var circle: CircleShape2D = ctx.persistent_data.get("aura_shape") as CircleShape2D
	if circle:
		circle.radius = aura_radius + radius_per_level * (ctx.level - 1)


## Yetenek kaldırılırsa aura node'unu temizle
func cleanup(ctx: AttackContext) -> void:
	var aura: Area2D = ctx.persistent_data.get("aura_area") as Area2D
	if aura and is_instance_valid(aura):
		aura.queue_free()
	ctx.persistent_data.erase("aura_area")
	ctx.persistent_data.erase("aura_shape")
