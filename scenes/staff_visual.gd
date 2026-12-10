class_name StaffVisual
extends Node2D

## Müzik sayfası görselleştirmesi — 5 şerit çizgisi + nota spawn flash efekti
## Dünyada sabit durur, oyuncuyla hareket ETMEZ

@export_group("Lane Settings")
## Şeritler arası dikey mesafe (MusicSpawner ile aynı olmalı)
@export var lane_spacing: float = 160.0
## Çizgi genişliği — çok geniş olmalı, oyuncu nereye giderse gitsin görünsün
@export var line_width_px: float = 10000.0

@export_group("Visuals")
## Çizgi kalınlığı
@export var line_thickness: float = 1.5
## Çizgi rengi — yarı saydam altın
@export var line_color: Color = Color(1.0, 0.85, 0.3, 0.15)
## Flash rengi — nota spawn olduğunda
@export var flash_color: Color = Color(1.0, 0.9, 0.4, 0.6)
## Flash süresi (saniye)
@export var flash_duration: float = 0.3

## Her şerit için flash timer'ı (0.0 = flash yok)
var _lane_flash_timers: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
## Her şerit için flash perde sınıfı rengi
var _lane_flash_colors: Array[Color] = []

## Perde sınıfı renkleri — düşman tiplerine uygun
const PITCH_COLORS: Array[Color] = [
	Color(1.0, 0.85, 0.2, 0.7),   # Soprano — sarı
	Color(0.3, 0.9, 1.0, 0.7),    # Mezzo — cyan
	Color(0.2, 1.0, 0.4, 0.7),    # Alto — yeşil
	Color(1.0, 0.4, 0.1, 0.7),    # Tenor — turuncu
	Color(0.7, 0.1, 0.9, 0.7),    # Bass — mor
]


func _ready() -> void:
	# Z-index düşük — arka planda çizilsin
	z_index = -10
	_lane_flash_colors.resize(5)
	for i: int in range(5):
		_lane_flash_colors[i] = flash_color
	# İlk çizim
	queue_redraw()


func _process(delta: float) -> void:
	# Flash timer'ları güncelle — aktif flash varsa yeniden çiz
	var had_active_flash: bool = false
	var has_active_flash: bool = false
	for i: int in range(5):
		if _lane_flash_timers[i] > 0.0:
			had_active_flash = true
			_lane_flash_timers[i] = maxf(_lane_flash_timers[i] - delta, 0.0)
			if _lane_flash_timers[i] > 0.0:
				has_active_flash = true

	# Flash aktifken veya az önce bittiyse yeniden çiz (temel çizgiler de çizilsin)
	if has_active_flash or had_active_flash:
		queue_redraw()


func _draw() -> void:
	var half_width: float = line_width_px * 0.5

	for i: int in range(5):
		# Şerit Y offset'i — lane 2 = merkez (0 offset)
		var y_offset: float = (i - 2) * lane_spacing

		# Temel çizgi
		var start_pos: Vector2 = Vector2(-half_width, y_offset)
		var end_pos: Vector2 = Vector2(half_width, y_offset)
		draw_line(start_pos, end_pos, line_color, line_thickness, true)

		# Flash efekti — nota spawn olduğunda parlak çizgi
		if _lane_flash_timers[i] > 0.0:
			var flash_alpha: float = _lane_flash_timers[i] / flash_duration
			var current_flash_color: Color = _lane_flash_colors[i]
			current_flash_color.a = flash_alpha * flash_color.a

			# Kalın parlak çizgi
			draw_line(start_pos, end_pos, current_flash_color, line_thickness * 4.0, true)

			# Orta noktada küçük daire — nota işareti
			var note_pos: Vector2 = Vector2(0.0, y_offset)
			var note_radius: float = 12.0 * flash_alpha
			draw_circle(note_pos, note_radius, current_flash_color)

	# Sol ve sağ kenar çizgileri (dikey) — porte kapanışı
	var top_y: float = -2 * lane_spacing
	var bottom_y: float = 2 * lane_spacing
	# Sol kenar
	draw_line(
		Vector2(-half_width, top_y),
		Vector2(-half_width, bottom_y),
		Color(line_color.r, line_color.g, line_color.b, line_color.a * 0.5),
		line_thickness, true
	)
	# Sağ kenar
	draw_line(
		Vector2(half_width, top_y),
		Vector2(half_width, bottom_y),
		Color(line_color.r, line_color.g, line_color.b, line_color.a * 0.5),
		line_thickness, true
	)


## Belirli şeritte flash efekti tetikle — MusicSpawner.note_spawned sinyaline bağlanır
func flash_lane(lane: int, pitch_class: int) -> void:
	if lane < 0 or lane >= 5:
		return

	_lane_flash_timers[lane] = flash_duration

	# Perde sınıfına göre flash rengi
	if pitch_class >= 0 and pitch_class < PITCH_COLORS.size():
		_lane_flash_colors[lane] = PITCH_COLORS[pitch_class]
	else:
		_lane_flash_colors[lane] = flash_color

	# İlk flash frame'ini hemen çiz
	queue_redraw()
