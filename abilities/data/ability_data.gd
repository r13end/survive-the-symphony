class_name AbilityData
extends Resource

## Yetenek veri tanımı — Inspector'dan yeni yetenek oluşturmak için.
## Saldırı davranışı attack_strategy Resource'u ile belirlenir (Strategy Pattern).
## Yeni silah tipi eklemek için: BaseAttack'ı extend eden yeni script yaz,
## Inspector'dan attack_strategy olarak ata. AbilityManager'a dokunma.

enum TargetMode {
	NEAREST,    ## En yakın düşmana ateş
	RANDOM,     ## Rastgele düşmana ateş
	FACING,     ## Oyuncunun baktığı yöne ateş
	NONE,       ## Hedef gerektirmez (aura, orbit vb.)
}

@export_group("Info")
@export var ability_name: String = "New Ability"
@export_multiline var description: String = ""
@export var icon: Texture2D

@export_group("Attack Strategy")
## Saldırı davranışını belirleyen strateji — BaseAttack extend eden Resource
@export var attack_strategy: BaseAttack

@export_group("Combat")
@export var projectile_scene: PackedScene
@export var damage: float = 10.0
@export var cooldown: float = 1.0
@export var projectile_count: int = 1
## Birden fazla mermi arasındaki açı farkı (derece)
@export var spread_angle: float = 15.0
@export var projectile_speed: float = 500.0

@export_group("Targeting")
@export var target_mode: TargetMode = TargetMode.NEAREST
@export var detection_radius: float = 300.0

@export_group("Scaling")
## Seviye başına hasar artışı (çarpan)
@export var damage_per_level: float = 2.0
## Seviye başına cooldown azalması (saniye)
@export var cooldown_reduction_per_level: float = 0.05
## Seviye başına ekstra mermi (her X seviyede +1)
@export var extra_projectile_every_n_levels: int = 3

@export_group("Limits")
@export var max_ability_level: int = 5
