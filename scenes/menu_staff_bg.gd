class_name MenuStaffBG
extends Control

## Ana menü arka planı — 5 müzik şerit çizgisi + yüzen nota animasyonu
## Sadece görsel, oyun mekaniği ile bağlantısı yok

@export_group("Staff Lines")
## Çizgi kalınlığı
@export var line_thickness: float = 1.5
## Çizgi rengi — yarı saydam altın
@export var line_color: Color = Color(1.0, 0.85, 0.3, 0.12)
## Şeritler arası dikey mesafe (piksel)
@export var lane_spacing: float = 130.0

@export_group("Floating Notes")
## Yüzen nota sayısı
@export var note_count: int = 12
## Nota hareket hızı (piksel/saniye)
@export var note_speed: float = 80.0
## Nota boyutu
@export var note_radius: float = 8.0

## Perde sınıfı renkleri — düşman tiplerine uygun
const PITCH_COLORS: Array[Color] = [
	Color(1.0, 0.85, 0.2, 0.5),   # Soprano — sarı
	Color(0.3, 0.9, 1.0, 0.5),    # Mezzo — cyan
	Color(0.2, 1.0, 0.4, 0.5),    # Alto — yeşil
	Color(1.0, 0.4, 0.1, 0.5),    # Tenor — turuncu
	Color(0.7, 0.1, 0.9, 0.5),    # Bass — mor
]

## Yüzen nota verileri: {x, lane, color_index, speed_mult}
var _notes: Array[Dictionary] = []


func _ready() -> void:
	# Notaları rastgele oluştur
	_spawn_floating_notes()


func _process(delta: float) -> void:
	# Notaları hareket ettir
	for note: Dictionary in _notes:
		note["x"] += note_speed * note["speed_mult"] * delta

		# Ekran dışına çıktıysa sola geri sar
		if note["x"] > size.x + 20.0:
			note["x"] = -20.0
			note["lane"] = randi_range(0, 4)
			note["color_idx"] = note["lane"]

	queue_redraw()


func _draw() -> void:
	var center_y: float = size.y * 0.5
	var total_height: float = lane_spacing * 4.0
	var start_y: float = center_y - total_height * 0.5

	# 5 yatay şerit çizgisi
	for i: int in range(5):
		var y: float = start_y + i * lane_spacing
		draw_line(
			Vector2(0.0, y),
			Vector2(size.x, y),
			line_color,
			line_thickness,
			true
		)

	# Sol ve sağ dikey kenar çizgileri — porte kapanışı
	var top_y: float = start_y
	var bottom_y: float = start_y + total_height
	var edge_color: Color = Color(line_color.r, line_color.g, line_color.b, line_color.a * 0.5)
	draw_line(Vector2(40.0, top_y), Vector2(40.0, bottom_y), edge_color, line_thickness, true)
	draw_line(Vector2(size.x - 40.0, top_y), Vector2(size.x - 40.0, bottom_y), edge_color, line_thickness, true)

	# Yüzen notalar
	for note: Dictionary in _notes:
		var lane_index: int = note["lane"] as int
		var y: float = start_y + lane_index * lane_spacing
		var x: float = note["x"] as float
		var color_idx: int = note["color_idx"] as int

		var note_color: Color = PITCH_COLORS[color_idx]

		# Nota gövdesi — dolu daire
		draw_circle(Vector2(x, y), note_radius, note_color)

		# Nota sapı — küçük dikey çizgi
		var stem_height: float = note_radius * 3.0
		var stem_dir: float = -1.0 if lane_index < 3 else 1.0
		draw_line(
			Vector2(x + note_radius, y),
			Vector2(x + note_radius, y + stem_height * stem_dir),
			Color(note_color.r, note_color.g, note_color.b, note_color.a * 0.7),
			1.0,
			true
		)


## Yüzen notaları rastgele oluştur
func _spawn_floating_notes() -> void:
	_notes.clear()
	for i: int in range(note_count):
		var lane: int = randi_range(0, 4)
		_notes.append({
			"x": randf_range(0.0, size.x if size.x > 0.0 else 1920.0),
			"lane": lane,
			"color_idx": lane,
			"speed_mult": randf_range(0.5, 1.5),
		})
