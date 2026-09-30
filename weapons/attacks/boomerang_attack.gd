class_name BoomerangAttack
extends BaseAttack

## Bumerang mermisi — düşmana doğru gider, max mesafede geri döner.
## Gidiş ve dönüş sırasında hasar verir.

@export var max_distance: float = 400.0
@export var return_steer: float = 5.0  ## Geri dönüş yönlendirme hızı
@export var max_distance_per_level: float = 32.0


func execute(ctx: AttackContext) -> void:
	if not ctx.ability_data or not ctx.ability_data.projectile_scene:
		return

	for i: int in range(ctx.projectile_count):
		_spawn_boomerang(ctx, i)


func _spawn_boomerang(ctx: AttackContext, _index: int) -> void:
	var target_pos: Vector2
	if ctx.target and is_instance_valid(ctx.target):
		target_pos = ctx.target.global_position
	else:
		# Hedef yoksa baktığı yöne at
		target_pos = ctx.source.global_position + ctx.facing_direction * max_distance

	var direction: Vector2 = (target_pos - ctx.source.global_position).normalized()

	var projectile: Node2D = ctx.ability_data.projectile_scene.instantiate()
	if not projectile:
		return

	ctx.scene_tree.current_scene.add_child(projectile)
	projectile.global_position = ctx.source.global_position
	projectile.set("damage", ctx.total_damage)
	projectile.set("speed", ctx.projectile_speed)

	# Bumerang davranışı için ek parametreler
	projectile.set("is_boomerang", true)
	projectile.set("max_distance", max_distance + max_distance_per_level * (ctx.level - 1))
	projectile.set("return_steer", return_steer)
	projectile.set("source_node", ctx.source)
	_apply_ability_visual(projectile, ctx)

	if projectile.has_method("setup"):
		projectile.setup(direction)


func _apply_ability_visual(projectile: Node2D, ctx: AttackContext) -> void:
	if not ctx.ability_data or not ctx.ability_data.icon:
		return
	var sprite: Node = projectile.get_node_or_null("Sprite2D")
	if sprite is Sprite2D:
		(sprite as Sprite2D).texture = ctx.ability_data.icon
		(sprite as Sprite2D).self_modulate = Color.WHITE
