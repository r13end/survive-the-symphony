class_name EnemyData
extends Resource

## Düşman tipi tanımı — tüm statlar export ile dengeleme yapılabilir

@export_group("Identity")
@export var display_name: String = "Enemy"

@export_group("Stats")
@export var max_health: float = 30.0
@export var move_speed: float = 200.0
@export var acceleration: float = 1300.0
@export var contact_damage: float = 5.0

@export_group("Visuals")
@export var color: Color = Color(1.0, 0.3, 0.3, 1.0)
@export var sprite_scale: Vector2 = Vector2(0.25, 0.25)
@export var texture_mono: Texture2D
@export var texture_duo: Texture2D
@export var texture_tail: Texture2D

@export_group("Spawn")
## Spawn ağırlığı — yüksek değer = daha sık spawn
@export var spawn_weight: float = 1.0
## Bu düşman tipi minimum hangi zorluk seviyesinde spawn olur (0 = baştan)
@export var min_difficulty_tier: int = 0
