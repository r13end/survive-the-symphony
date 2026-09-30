class_name PassiveData
extends Resource

## Pasif buff veri tanımı — stat çarpanları

enum StatType {
	DAMAGE,
	SPEED,
	MAX_HEALTH,
	COOLDOWN_REDUCTION,
	PICKUP_RADIUS,
	PROJECTILE_SPEED,
	HEALTH_REGEN,
	ATTACK_SPEED,
}

@export_group("Info")
@export var passive_name: String = "New Passive"
@export_multiline var description: String = ""
@export var icon: Texture2D

@export_group("Effect")
@export var stat_type: StatType = StatType.DAMAGE
## Her seviyede eklenen çarpan (0.1 = %10 artış)
@export var bonus_per_level: float = 0.1

@export_group("Limits")
@export var max_passive_level: int = 5
