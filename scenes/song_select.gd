class_name SongSelect
extends Control

## Şarkı seçim ekranı — kütüphaneden şarkı seç, önizle, import et
## Ana menüden açılır, şarkı seçilince oyun başlar

signal song_selected(song_id: String)
signal back_pressed

## Kütüphane referansı — dışarıdan atanır
var song_library: SongLibrary

## Önizleme oynatıcı
var _preview_player: AudioStreamPlayer
## Seçili şarkı ID'si
var _selected_id: String = ""
## Önizleme çalıyor mu
var _is_previewing: bool = false

## UI referansları — _ready'de oluşturulur
var _song_list_container: VBoxContainer
var _import_button: Button
var _play_button: Button
var _back_button: Button
var _delete_button: Button
var _info_panel: PanelContainer
var _song_name_label: Label
var _bpm_label: Label
var _genre_label: Label
var _duration_label: Label
var _empty_label: Label
var _preview_button: Button
var _file_dialog: FileDialog


func _ready() -> void:
	# Önizleme oynatıcı
	_preview_player = AudioStreamPlayer.new()
	_preview_player.bus = "Master"
	_preview_player.volume_db = -6.0  # Biraz kısık
	add_child(_preview_player)

	# UI oluştur
	_build_ui()

	# Sinyalleri bağla
	_import_button.pressed.connect(_on_import_pressed)
	_play_button.pressed.connect(_on_play_pressed)
	_back_button.pressed.connect(_on_back_pressed)
	_delete_button.pressed.connect(_on_delete_pressed)
	_preview_button.pressed.connect(_on_preview_pressed)

	# Kütüphane sinyalleri
	if song_library:
		song_library.library_changed.connect(_refresh_song_list)
		song_library.import_failed.connect(_on_import_failed)

	# Listeyi doldur
	_refresh_song_list()


func _exit_tree() -> void:
	_stop_preview()


## Kütüphane referansını ata ve listeyi yenile
func setup(library: SongLibrary) -> void:
	song_library = library
	if is_inside_tree():
		if song_library.library_changed.is_connected(_refresh_song_list):
			return
		song_library.library_changed.connect(_refresh_song_list)
		song_library.import_failed.connect(_on_import_failed)
		_refresh_song_list()


## ---- UI Oluşturma ----

func _build_ui() -> void:
	# Ana layout — tam ekran, koyu arka plan
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Arka plan
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.03, 0.08, 1.0)
	add_child(bg)

	# Staff arka plan — menü ile aynı
	var staff_bg: MenuStaffBG = MenuStaffBG.new()
	staff_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	staff_bg.line_thickness = 1.5
	staff_bg.line_color = Color(1.0, 0.85, 0.3, 0.08)
	staff_bg.lane_spacing = 130.0
	staff_bg.note_count = 10
	staff_bg.note_speed = 60.0
	staff_bg.note_radius = 7.0
	add_child(staff_bg)

	# Ana margin container
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)

	# Ana VBox
	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 16)
	margin.add_child(main_vbox)

	# Başlık satırı
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	main_vbox.add_child(header)

	var title: Label = Label.new()
	title.text = "♪ Song Library"
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1, 0.95, 0.85, 1))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_import_button = _create_button("+ Import MP3", Color(0.2, 0.8, 0.4, 1))
	header.add_child(_import_button)

	_back_button = _create_button("← Back", Color(0.7, 0.6, 0.5, 1))
	header.add_child(_back_button)

	# İçerik — sol (liste) + sağ (detay)
	var content: HBoxContainer = HBoxContainer.new()
	content.add_theme_constant_override("separation", 20)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(content)

	# Sol panel — şarkı listesi
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.5
	var left_style: StyleBoxFlat = StyleBoxFlat.new()
	left_style.bg_color = Color(0.06, 0.05, 0.12, 0.8)
	left_style.corner_radius_top_left = 10
	left_style.corner_radius_top_right = 10
	left_style.corner_radius_bottom_left = 10
	left_style.corner_radius_bottom_right = 10
	left_style.border_color = Color(1, 0.85, 0.3, 0.15)
	left_style.border_width_left = 1
	left_style.border_width_top = 1
	left_style.border_width_right = 1
	left_style.border_width_bottom = 1
	left_style.content_margin_left = 8.0
	left_style.content_margin_right = 8.0
	left_style.content_margin_top = 8.0
	left_style.content_margin_bottom = 8.0
	left_panel.add_theme_stylebox_override("panel", left_style)
	content.add_child(left_panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_panel.add_child(scroll)

	_song_list_container = VBoxContainer.new()
	_song_list_container.add_theme_constant_override("separation", 4)
	_song_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_song_list_container)

	# Boş kütüphane mesajı
	_empty_label = Label.new()
	_empty_label.text = "No songs yet!\nClick '+ Import MP3' to add music."
	_empty_label.add_theme_font_size_override("font_size", 20)
	_empty_label.add_theme_color_override("font_color", Color(1, 0.85, 0.3, 0.5))
	_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_song_list_container.add_child(_empty_label)

	# Sağ panel — şarkı detayları
	_info_panel = PanelContainer.new()
	_info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right_style: StyleBoxFlat = left_style.duplicate() as StyleBoxFlat
	right_style.content_margin_left = 20.0
	right_style.content_margin_right = 20.0
	right_style.content_margin_top = 20.0
	right_style.content_margin_bottom = 20.0
	_info_panel.add_theme_stylebox_override("panel", right_style)
	content.add_child(_info_panel)

	var info_vbox: VBoxContainer = VBoxContainer.new()
	info_vbox.add_theme_constant_override("separation", 12)
	_info_panel.add_child(info_vbox)

	# Şarkı adı
	_song_name_label = Label.new()
	_song_name_label.text = "Select a song"
	_song_name_label.add_theme_font_size_override("font_size", 30)
	_song_name_label.add_theme_color_override("font_color", Color(1, 0.95, 0.85, 1))
	_song_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_vbox.add_child(_song_name_label)

	# Ayırıcı
	var separator: HSeparator = HSeparator.new()
	separator.add_theme_color_override("separator", Color(1, 0.85, 0.3, 0.2))
	info_vbox.add_child(separator)

	# BPM
	_bpm_label = _create_info_label("BPM: ---")
	info_vbox.add_child(_bpm_label)

	# Tür
	_genre_label = _create_info_label("Genre: ---")
	info_vbox.add_child(_genre_label)

	# Süre
	_duration_label = _create_info_label("Duration: ---")
	info_vbox.add_child(_duration_label)

	# Boşluk
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_vbox.add_child(spacer)

	# Butonlar
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	info_vbox.add_child(btn_row)

	_preview_button = _create_button("♪ Preview", Color(0.3, 0.9, 1.0, 1))
	_preview_button.disabled = true
	btn_row.add_child(_preview_button)

	_delete_button = _create_button("✕ Delete", Color(0.9, 0.3, 0.3, 1))
	_delete_button.disabled = true
	btn_row.add_child(_delete_button)

	# Play butonu — alt kısımda büyük
	_play_button = _create_button("▶ PLAY", Color(1, 0.85, 0.3, 1))
	_play_button.add_theme_font_size_override("font_size", 28)
	_play_button.custom_minimum_size = Vector2(0, 70)
	_play_button.disabled = true
	main_vbox.add_child(_play_button)

	# Dosya diyaloğu
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.title = "Import Music File"
	_file_dialog.filters = PackedStringArray(["*.mp3 ; MP3 Audio", "*.ogg ; OGG Vorbis", "*.wav ; WAV Audio"])
	_file_dialog.size = Vector2i(1100, 650)
	_file_dialog.file_selected.connect(_on_file_selected)
	add_child(_file_dialog)


## Stil buton oluştur
func _create_button(text: String, text_color: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	btn.custom_minimum_size = Vector2(160, 50)

	var normal_style: StyleBoxFlat = StyleBoxFlat.new()
	normal_style.bg_color = Color(0.12, 0.1, 0.2, 0.85)
	normal_style.corner_radius_top_left = 8
	normal_style.corner_radius_top_right = 8
	normal_style.corner_radius_bottom_left = 8
	normal_style.corner_radius_bottom_right = 8
	normal_style.border_color = Color(text_color.r, text_color.g, text_color.b, 0.3)
	normal_style.border_width_left = 1
	normal_style.border_width_top = 1
	normal_style.border_width_right = 1
	normal_style.border_width_bottom = 1
	normal_style.content_margin_left = 16.0
	normal_style.content_margin_right = 16.0
	normal_style.content_margin_top = 10.0
	normal_style.content_margin_bottom = 10.0
	btn.add_theme_stylebox_override("normal", normal_style)

	var hover_style: StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.18, 0.14, 0.3, 0.95)
	hover_style.border_color = Color(text_color.r, text_color.g, text_color.b, 0.6)
	hover_style.border_width_left = 2
	hover_style.border_width_top = 2
	hover_style.border_width_right = 2
	hover_style.border_width_bottom = 2
	btn.add_theme_stylebox_override("hover", hover_style)

	var disabled_style: StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	disabled_style.bg_color = Color(0.08, 0.07, 0.12, 0.5)
	disabled_style.border_color = Color(0.3, 0.3, 0.3, 0.2)
	btn.add_theme_stylebox_override("disabled", disabled_style)

	return btn


## Bilgi etiketi oluştur
func _create_info_label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.8, 0.75, 0.9, 0.9))
	return label


## ---- Şarkı Listesi ----

func _refresh_song_list() -> void:
	if not _song_list_container:
		return

	# Mevcut öğeleri temizle
	for child: Node in _song_list_container.get_children():
		child.queue_free()

	if not song_library or song_library.is_empty():
		# Boş mesaj
		_empty_label = Label.new()
		_empty_label.text = "No songs yet!\nClick '+ Import MP3' to add music."
		_empty_label.add_theme_font_size_override("font_size", 20)
		_empty_label.add_theme_color_override("font_color", Color(1, 0.85, 0.3, 0.5))
		_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_empty_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_song_list_container.add_child(_empty_label)
		_clear_selection()
		return

	# Şarkı girişlerini listele
	var entries: Array[Dictionary] = song_library.get_all_entries()
	for entry: Dictionary in entries:
		var item: Button = _create_song_list_item(entry)
		_song_list_container.add_child(item)

	# İlk şarkıyı seç
	if not entries.is_empty():
		_select_song(str(entries[0].get("id", "")))


## Liste öğesi oluştur
func _create_song_list_item(entry: Dictionary) -> Button:
	var btn: Button = Button.new()
	var song_name: String = str(entry.get("name", "Unknown"))
	var bpm: float = float(entry.get("bpm", 0.0))
	var duration: float = float(entry.get("duration", 0.0))
	var genre_idx: int = int(entry.get("genre", 0))
	var genre_name: String = _get_genre_display_name(genre_idx)

	btn.text = "%s  |  %d BPM  |  %s  |  %s" % [song_name, int(bpm), genre_name, _format_duration(duration)]
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", Color(0.85, 0.8, 0.95, 0.9))
	btn.add_theme_color_override("font_hover_color", Color(1, 0.85, 0.3, 1))
	btn.custom_minimum_size = Vector2(0, 48)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var normal_style: StyleBoxFlat = StyleBoxFlat.new()
	normal_style.bg_color = Color(0.08, 0.07, 0.14, 0.4)
	normal_style.corner_radius_top_left = 6
	normal_style.corner_radius_top_right = 6
	normal_style.corner_radius_bottom_left = 6
	normal_style.corner_radius_bottom_right = 6
	normal_style.content_margin_left = 12.0
	normal_style.content_margin_right = 12.0
	btn.add_theme_stylebox_override("normal", normal_style)

	var hover_style: StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.14, 0.12, 0.25, 0.7)
	hover_style.border_color = Color(1, 0.85, 0.3, 0.3)
	hover_style.border_width_left = 1
	hover_style.border_width_top = 1
	hover_style.border_width_right = 1
	hover_style.border_width_bottom = 1
	btn.add_theme_stylebox_override("hover", hover_style)

	var song_id: String = str(entry.get("id", ""))
	btn.pressed.connect(_select_song.bind(song_id))

	return btn


## ---- Seçim ve Detay ----

func _select_song(song_id: String) -> void:
	_selected_id = song_id
	_stop_preview()

	var entry: Dictionary = song_library.get_entry(song_id)
	if entry.is_empty():
		_clear_selection()
		return

	_song_name_label.text = "♪ %s" % str(entry.get("name", "Unknown"))
	_bpm_label.text = "BPM: %d" % int(entry.get("bpm", 0.0))
	_genre_label.text = "Genre: %s" % _get_genre_display_name(int(entry.get("genre", 0)))
	_duration_label.text = "Duration: %s" % _format_duration(float(entry.get("duration", 0.0)))

	_play_button.disabled = false
	_preview_button.disabled = false
	_delete_button.disabled = false


func _clear_selection() -> void:
	_selected_id = ""
	_song_name_label.text = "Select a song"
	_bpm_label.text = "BPM: ---"
	_genre_label.text = "Genre: ---"
	_duration_label.text = "Duration: ---"
	_play_button.disabled = true
	_preview_button.disabled = true
	_delete_button.disabled = true


## ---- Olaylar ----

func _on_import_pressed() -> void:
	_file_dialog.popup_centered()


func _on_file_selected(path: String) -> void:
	if song_library:
		song_library.import_song(path)


func _on_import_failed(reason: String) -> void:
	push_warning("SongSelect: Import failed — %s" % reason)
	# Basit hata gösterimi — şarkı adı etiketinde
	_song_name_label.text = "Import Error: %s" % reason
	_song_name_label.add_theme_color_override("font_color", Color(1, 0.4, 0.3, 1))
	# 3 saniye sonra normal renge dön — node silinmişse güvenli çık
	await get_tree().create_timer(3.0).timeout
	if not is_inside_tree():
		return
	_song_name_label.add_theme_color_override("font_color", Color(1, 0.95, 0.85, 1))


func _on_play_pressed() -> void:
	if _selected_id == "":
		return
	_stop_preview()

	# Beat map'i önceden hazırla ve GameState'e yaz
	if song_library:
		GameState.current_song_id = _selected_id
		var beat_map: BeatMapData = song_library.get_beat_map(_selected_id)
		if beat_map:
			GameState.current_beat_map = beat_map
			# Beat map'ten düşman havuzu ve maksimum düşman tahmini yap
			var analysis: Dictionary = BeatMapAnalyzer.analyze_beat_map(beat_map)
			GameState.enemy_pool_size = int(analysis.get("recommended_pool_size", 50))
			GameState.max_enemies = int(analysis.get("recommended_max_enemies", 80))
		else:
			GameState.current_beat_map = null

	song_selected.emit(_selected_id)


func _on_back_pressed() -> void:
	_stop_preview()
	back_pressed.emit()


func _on_delete_pressed() -> void:
	if _selected_id == "" or not song_library:
		return
	song_library.remove_song(_selected_id)
	_clear_selection()


func _on_preview_pressed() -> void:
	if _selected_id == "":
		return

	if _is_previewing:
		_stop_preview()
		return

	# Önizleme başlat
	var stream: AudioStream = song_library.get_audio_stream(_selected_id)
	if not stream:
		return

	_preview_player.stream = stream
	# Şarkının ortasından başla (intro atla)
	var length: float = stream.get_length()
	var start_pos: float = maxf(length * 0.3, 0.0)
	_preview_player.play(start_pos)
	_is_previewing = true
	_preview_button.text = "■ Stop"

	# 15 saniye sonra otomatik durdur — node silinmişse güvenli çık
	await get_tree().create_timer(15.0).timeout
	if not is_inside_tree():
		return
	if _is_previewing:
		_stop_preview()


func _stop_preview() -> void:
	if _preview_player and _preview_player.playing:
		_preview_player.stop()
	_is_previewing = false
	if _preview_button:
		_preview_button.text = "♪ Preview"


## ---- Yardımcı ----

func _get_genre_display_name(genre_idx: int) -> String:
	match genre_idx:
		0: return "Allegro (Fast)"
		1: return "Forte (Power)"
		2: return "Adagio (Calm)"
		3: return "Staccato (Rhythm)"
		4: return "Dolce (Gentle)"
		_: return "Custom"


func _format_duration(seconds: float) -> String:
	var total_secs: int = int(seconds)
	@warning_ignore("integer_division")
	var mins: int = total_secs / 60
	var secs: int = total_secs % 60
	return "%d:%02d" % [mins, secs]
