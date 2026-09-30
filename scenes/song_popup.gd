class_name SongPopup
extends CanvasLayer

## Oyun içi şarkı seçim popup'ı — şarkı bittiğinde sağ alt köşede belirir
## Oyun durmaz, düşmanlar hareket etmeye devam eder
## Oyuncu hızlıca bir sonraki şarkıyı seçer

signal song_chosen(song_id: String)

## Kütüphane referansı
var song_library: SongLibrary

## Popup görünür mü
var _is_visible: bool = false

## UI referansları
var _panel: PanelContainer
var _title_label: Label
var _song_buttons: VBoxContainer
var _close_button: Button
var _anim_tween: Tween


## Kök Control — CanvasLayer altında anchor'lar çalışsın diye gerekli
var _root_control: Control


func _ready() -> void:
	layer = 10  # HUD üstünde
	_build_ui()
	_panel.visible = false


func _exit_tree() -> void:
	# Sahne değiştiğinde veya node silindiğinde tween'i temizle
	if _anim_tween:
		_anim_tween.kill()
		_anim_tween = null


## Kütüphane referansını ata
func setup(library: SongLibrary) -> void:
	song_library = library


## Popup'ı göster — şarkı listesi ile
func show_popup() -> void:
	if _is_visible:
		return
	if not song_library or song_library.is_empty():
		return
	if not is_instance_valid(_panel):
		return

	_refresh_song_list()
	_is_visible = true
	_panel.visible = true

	# Giriş animasyonu — sağdan kayarak gel
	_panel.position.x = 500.0
	_panel.modulate.a = 0.0
	if _anim_tween:
		_anim_tween.kill()
		_anim_tween = null
	_anim_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_anim_tween.tween_property(_panel, "position:x", 0.0, 0.4)
	_anim_tween.parallel().tween_property(_panel, "modulate:a", 1.0, 0.3)


## Popup'ı gizle
func hide_popup() -> void:
	if not _is_visible:
		return

	_is_visible = false

	# Çıkış animasyonu — panel geçerliyse animasyonlu, değilse direkt gizle
	if _anim_tween:
		_anim_tween.kill()
		_anim_tween = null

	if not is_instance_valid(_panel):
		return

	_anim_tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	_anim_tween.tween_property(_panel, "position:x", 500.0, 0.3)
	_anim_tween.parallel().tween_property(_panel, "modulate:a", 0.0, 0.2)
	_anim_tween.tween_callback(_on_hide_animation_finished)


## Gizleme animasyonu bittiğinde — lambda yerine metod (freed object güvenliği)
func _on_hide_animation_finished() -> void:
	if is_instance_valid(_panel):
		_panel.visible = false


func is_showing() -> bool:
	return _is_visible


## ---- UI Oluşturma ----

func _build_ui() -> void:
	# Kök Control — CanvasLayer altında anchor'lar çalışsın diye gerekli
	_root_control = Control.new()
	_root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_control)

	# Ana panel — sağ taraf
	_panel = PanelContainer.new()
	_panel.anchor_left = 1.0
	_panel.anchor_top = 0.3
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 0.9
	_panel.offset_left = -420.0
	_panel.offset_right = -24.0
	_panel.offset_top = 0.0
	_panel.offset_bottom = -24.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.03, 0.08, 0.92)
	panel_style.corner_radius_top_left = 12
	panel_style.corner_radius_top_right = 12
	panel_style.corner_radius_bottom_left = 12
	panel_style.corner_radius_bottom_right = 12
	panel_style.border_color = Color(1, 0.85, 0.3, 0.4)
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.content_margin_left = 20.0
	panel_style.content_margin_right = 20.0
	panel_style.content_margin_top = 16.0
	panel_style.content_margin_bottom = 16.0
	panel_style.shadow_color = Color(0, 0, 0, 0.4)
	panel_style.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", panel_style)
	_root_control.add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(vbox)

	# Başlık satırı
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)

	_title_label = Label.new()
	_title_label.text = "♪ Next Song?"
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.add_theme_color_override("font_color", Color(1, 0.85, 0.3, 1))
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)

	_close_button = Button.new()
	_close_button.text = "✕"
	_close_button.add_theme_font_size_override("font_size", 18)
	_close_button.add_theme_color_override("font_color", Color(0.7, 0.6, 0.5, 0.8))
	_close_button.custom_minimum_size = Vector2(40, 40)
	var close_style: StyleBoxFlat = StyleBoxFlat.new()
	close_style.bg_color = Color(0, 0, 0, 0)
	_close_button.add_theme_stylebox_override("normal", close_style)
	_close_button.pressed.connect(hide_popup)
	header.add_child(_close_button)

	# Ayırıcı
	var sep: HSeparator = HSeparator.new()
	sep.add_theme_color_override("separator", Color(1, 0.85, 0.3, 0.2))
	vbox.add_child(sep)

	# Şarkı listesi (scroll)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_song_buttons = VBoxContainer.new()
	_song_buttons.add_theme_constant_override("separation", 4)
	_song_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_song_buttons)


## Şarkı listesini yenile
func _refresh_song_list() -> void:
	# Mevcut butonları temizle
	for child: Node in _song_buttons.get_children():
		child.queue_free()

	if not song_library:
		return

	var entries: Array[Dictionary] = song_library.get_all_entries()
	for entry: Dictionary in entries:
		var btn: Button = _create_popup_song_button(entry)
		_song_buttons.add_child(btn)


## Popup şarkı butonu oluştur — kompakt
func _create_popup_song_button(entry: Dictionary) -> Button:
	var btn: Button = Button.new()
	var song_name: String = str(entry.get("name", "Unknown"))
	var bpm: float = float(entry.get("bpm", 0.0))
	var genre_name: String = _get_genre_short_name(int(entry.get("genre", 0)))

	btn.text = "%s  (%d BPM, %s)" % [song_name, int(bpm), genre_name]
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", Color(0.85, 0.8, 0.95, 0.9))
	btn.add_theme_color_override("font_hover_color", Color(1, 0.85, 0.3, 1))
	btn.custom_minimum_size = Vector2(0, 44)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var normal_style: StyleBoxFlat = StyleBoxFlat.new()
	normal_style.bg_color = Color(0.08, 0.07, 0.14, 0.5)
	normal_style.corner_radius_top_left = 6
	normal_style.corner_radius_top_right = 6
	normal_style.corner_radius_bottom_left = 6
	normal_style.corner_radius_bottom_right = 6
	normal_style.content_margin_left = 10.0
	normal_style.content_margin_right = 10.0
	btn.add_theme_stylebox_override("normal", normal_style)

	var hover_style: StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.14, 0.12, 0.25, 0.8)
	hover_style.border_color = Color(1, 0.85, 0.3, 0.4)
	hover_style.border_width_left = 1
	hover_style.border_width_top = 1
	hover_style.border_width_right = 1
	hover_style.border_width_bottom = 1
	btn.add_theme_stylebox_override("hover", hover_style)

	var song_id: String = str(entry.get("id", ""))
	btn.pressed.connect(_on_song_button_pressed.bind(song_id))

	return btn


func _on_song_button_pressed(song_id: String) -> void:
	hide_popup()
	song_chosen.emit(song_id)


func _get_genre_short_name(genre_idx: int) -> String:
	match genre_idx:
		0: return "Fast"
		1: return "Power"
		2: return "Calm"
		3: return "Rhythm"
		4: return "Gentle"
		_: return "Custom"
