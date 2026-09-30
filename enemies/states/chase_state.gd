class_name EnemyChaseState
extends State

## Düşman hareket state'i — şerit fazı ve serbest kovalama destekler
## Şerit fazı: düşman yatay olarak oyuncuya doğru ilerler (müzik sayfası gibi)
## Serbest faz: oyuncuya doğru serbestçe hareket eder
## Ayrılma kuvveti: düşmanlar birbirine ve oyuncuya yapışmaz

var enemy: Enemy

## Oyuncuya bu mesafeden yakınsa geri itilir (yapışma önleme)
const PLAYER_SEPARATION_RADIUS: float = 40.0
## Düşmanlar arası ayrılma mesafesi
const ENEMY_SEPARATION_RADIUS: float = 30.0
## Ayrılma kuvveti çarpanı
const SEPARATION_STRENGTH: float = 200.0


func enter() -> void:
	enemy = owner as Enemy


func physics_update(delta: float) -> void:
	if not enemy.target:
		return

	if enemy.is_lane_phase:
		_lane_phase_movement(delta)
	else:
		_free_chase_movement(delta)

	# Ayrılma kuvveti — yapışmayı engelle
	var separation: Vector2 = _calculate_separation()
	if separation != Vector2.ZERO:
		enemy.velocity_component.velocity += separation * delta

	enemy.velocity_component.move(enemy)

	# Sprite yön çevirme
	if enemy.velocity_component.velocity.x != 0.0:
		enemy.sprite.flip_h = enemy.velocity_component.velocity.x < 0.0


## Şerit fazı — yatay hareket, nota gibi akıyor
func _lane_phase_movement(delta: float) -> void:
	# Oyuncuya yatay mesafe kontrol — eşik altındaysa serbest chase'e geç
	# lane_chase_threshold <= 0 ise (LANE_ONLY) lane fazında kal
	if enemy.lane_chase_threshold > 0.0:
		var x_distance: float = absf(enemy.global_position.x - enemy.target.global_position.x)
		if x_distance <= enemy.lane_chase_threshold:
			enemy.is_lane_phase = false
			return

	# Yatay yön — spawn yönünün tersi (oyuncuya doğru)
	var move_direction: Vector2 = Vector2(-enemy.spawn_direction, 0.0)

	# Hafif dikey düzeltme — şerit Y'sine yapış
	var y_diff: float = enemy.lane_y - enemy.global_position.y
	if absf(y_diff) > 5.0:
		move_direction.y = signf(y_diff) * 0.3

	enemy.velocity_component.accelerate_in_direction(move_direction, delta)


## Serbest kovalama — oyuncuya doğru hareket
func _free_chase_movement(delta: float) -> void:
	var to_player: Vector2 = enemy.target.global_position - enemy.global_position
	var distance: float = to_player.length()

	# Oyuncuya çok yakınsa hızlanma — sadece etrafında dön
	if distance < PLAYER_SEPARATION_RADIUS:
		# Oyuncunun etrafında hafif dairesel hareket
		var tangent: Vector2 = Vector2(-to_player.y, to_player.x).normalized()
		enemy.velocity_component.accelerate_in_direction(tangent, delta)
		return

	enemy.velocity_component.accelerate_toward_point(
		enemy.target.global_position,
		enemy.global_position,
		delta
	)


## Ayrılma kuvveti hesapla — yakın düşmanlardan ve oyuncudan uzaklaş
func _calculate_separation() -> Vector2:
	var separation_force: Vector2 = Vector2.ZERO

	# Oyuncudan ayrılma — çok yakınsa geri it
	if enemy.target:
		var to_player: Vector2 = enemy.global_position - enemy.target.global_position
		var player_dist: float = to_player.length()
		if player_dist < PLAYER_SEPARATION_RADIUS and player_dist > 0.01:
			# Mesafe azaldıkça kuvvet artar
			var push_strength: float = (1.0 - player_dist / PLAYER_SEPARATION_RADIUS) * SEPARATION_STRENGTH
			separation_force += to_player.normalized() * push_strength

	# Yakın düşmanlardan ayrılma — sadece en yakın birkaç düşmanı kontrol et
	# Tüm listeyi gezmek yerine PhysicsServer kullanarak yakın body'leri bul
	var my_pos: Vector2 = enemy.global_position
	var space_state: PhysicsDirectSpaceState2D = enemy.get_world_2d().direct_space_state
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = ENEMY_SEPARATION_RADIUS
	query.shape = circle
	query.transform = Transform2D(0.0, my_pos)
	query.collision_mask = 2  # Enemy layer
	query.exclude = [enemy.get_rid()]

	var results: Array[Dictionary] = space_state.intersect_shape(query, 8)
	for result: Dictionary in results:
		var other: CollisionObject2D = result["collider"] as CollisionObject2D
		if not other or not other.visible:
			continue

		var to_other: Vector2 = my_pos - other.global_position
		var dist: float = to_other.length()

		if dist > 0.01:
			var push_strength: float = (1.0 - dist / ENEMY_SEPARATION_RADIUS) * SEPARATION_STRENGTH
			separation_force += to_other.normalized() * push_strength

	return separation_force
