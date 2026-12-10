extends Node

## Global oyun durumu — sahneler arası veri aktarımı için autoload
## Ana menüden oyun sahnesine şarkı bilgisi taşır

## Seçilen şarkı ID'si — ana menüden atanır, game.gd okur
var selected_song_id: String = ""

## Global yoğunluk modu — Easy / Moderate / Virtuoso
## 0=Easy,1=Moderate,2=Virtuoso (BeatMapData.DensityMode ile uyumlu olmalı)
var density_mode: int = 1

## Kütüphane girişleri — şarkı listesi (popup için)
var song_library_entries: Array[Dictionary] = []

## Geçerli şarkı ve önceden hazırlanmış beat map (SongSelect tarafından atanır)
var current_song_id: String = ""
var current_beat_map: BeatMapData = null

## Şarkıya özel düşman havuzu boyutu ve üst sınır — BeatMapAnalyzer'dan gelir
var enemy_pool_size: int = 50
var max_enemies: int = 80

