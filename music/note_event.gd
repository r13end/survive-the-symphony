class_name NoteEvent
extends Resource

## Tek bir nota olayı — beat map içindeki her nota bunu kullanır

## Notanın çalınma zamanı (saniye cinsinden, şarkı başlangıcından itibaren)
@export var time: float = 0.0

## Hangi şerit (0-4): 0=üst (en tiz), 4=alt (en pes)
@export_range(0, 4) var lane: int = 0

## Perde sınıfı (0-4): düşman tipini belirler
## 0=Soprano, 1=Mezzo, 2=Alto, 3=Tenor, 4=Bass
@export_range(0, 4) var pitch_class: int = 0
