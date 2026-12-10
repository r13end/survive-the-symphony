class_name ProjectileAttack
extends BaseAttack

## Düz çizgide mermi ateşler — Knife & Fire Wand için temel.
## Knife: FACING yönüne ateş eder.
## Fire Wand: RANDOM düşmana ateş eder.

@export var pierce_count: int = 0  ## Kaç düşmandan geçebilir (0 = ilk temasta yok olur)


func execute(ctx: AttackContext) -> void:
	if not ctx.ability_data or not ctx.ability_data.projectile_scene:
		return

	var base_direction: Vector2 = ctx.facing_direction
	if ctx.target:
		base_direction = (ctx.target.global_position - ctx.source.global_position).normalized()

	var count: int = ctx.projectile_count
	var start_angle: float = base_direction.angle()
	var total_spread: float = deg_to_rad(ctx.spread_angle) * (count - 1)
	var first_angle: float = start_angle - total_spread / 2.0

	for i: int in range(count):
		var angle: float = first_angle + deg_to_rad(ctx.spread_angle) * i if count > 1 else start_angle
		var direction: Vector2 = Vector2(cos(angle), sin(angle))

		var projectile: Node2D = ctx.ability_data.projectile_scene.instantiate()
		if not projectile:
			continue

		ctx.scene_tree.current_scene.add_child(projectile)
		projectile.global_position = ctx.source.global_position
		projectile.set("damage", ctx.total_damage)
		projectile.set("speed", ctx.projectile_speed)
		projectile.set("pierce_count", pierce_count)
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
