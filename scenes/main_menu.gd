extends Control

## Ana Menü — Play, Select Song ve Quit butonları
## Şarkı seçim ekranını yönetir, seçilen şarkı ID'sini oyuna aktarır

@onready var play_button: Button = $CenterContainer/VBoxContainer/PlayButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton
@onready var density_easy: Button = $CenterContainer/VBoxContainer/DensityRow/EasyButton
@onready var density_moderate: Button = $CenterContainer/VBoxContainer/DensityRow/ModerateButton
@onready var density_virtuoso: Button = $CenterContainer/VBoxContainer/DensityRow/VirtuosoButton

## Şarkı kütüphanesi — global, tüm menü boyunca yaşar
var _song_library: SongLibrary
## Şarkı seçim ekranı
var _song_select: SongSelect
## Seçilen şarkı ID'si — oyuna aktarılır
var _selected_song_id: String = ""


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	density_easy.pressed.connect(_on_density_easy)
	density_moderate.pressed.connect(_on_density_moderate)
	density_virtuoso.pressed.connect(_on_density_virtuoso)
	# Menüde mouse imleci görünsün
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Şarkı kütüphanesini oluştur
	_song_library = SongLibrary.new()
	add_child(_song_library)

	# Yoğunluk modu görselini güncelle (GameState varsayılanı MODERATE)
	_update_density_buttons()


func _on_play_pressed() -> void:
	# Şarkı seçim ekranını göster
	_show_song_select()


func _on_quit_pressed() -> void:
	get_tree().quit()


## Şarkı seçim ekranını göster
func _show_song_select() -> void:
	if _song_select:
		_song_select.queue_free()

	_song_select = SongSelect.new()
	_song_select.setup(_song_library)
	_song_select.song_selected.connect(_on_song_selected)
	_song_select.back_pressed.connect(_on_song_select_back)
	add_child(_song_select)

	# Ana menü öğelerini gizle
	$CenterContainer.visible = false
	$ColorRect.visible = false
	$StaffBG.visible = false


## Şarkı seçildi — oyunu başlat
func _on_song_selected(song_id: String) -> void:
	_selected_song_id = song_id

	# Seçilen şarkı ID'sini global olarak sakla — game.gd okuyacak
	GameState.selected_song_id = song_id
	GameState.song_library_entries = _song_library.get_all_entries()

	# Oyun sahnesine geç
	get_tree().change_scene_to_file("res://scenes/game.tscn")


## Yoğunluk sabitleri — BeatMapData.DensityMode ile aynı sıra (0=EASY, 1=MODERATE, 2=VIRTUOSO)
const _DENSITY_EASY: int = 0
const _DENSITY_MODERATE: int = 1
const _DENSITY_VIRTUOSO: int = 2

## Yoğunluk butonlarına basıldı — GameState güncelle ve görseli güncelle
func _on_density_easy() -> void:
	GameState.density_mode = _DENSITY_EASY
	_update_density_buttons()


func _on_density_moderate() -> void:
	GameState.density_mode = _DENSITY_MODERATE
	_update_density_buttons()


func _on_density_virtuoso() -> void:
	GameState.density_mode = _DENSITY_VIRTUOSO
	_update_density_buttons()


## Seçili yoğunluk moduna göre butonların basılı görünümünü güncelle
func _update_density_buttons() -> void:
	var mode: int = GameState.density_mode
	density_easy.button_pressed = (mode == _DENSITY_EASY)
	density_moderate.button_pressed = (mode == _DENSITY_MODERATE)
	density_virtuoso.button_pressed = (mode == _DENSITY_VIRTUOSO)


## Şarkı seçim ekranından geri dön
func _on_song_select_back() -> void:
	if _song_select:
		_song_select.queue_free()
		_song_select = null

	# Ana menü öğelerini göster
	$CenterContainer.visible = true
	$ColorRect.visible = true
	$StaffBG.visible = true
