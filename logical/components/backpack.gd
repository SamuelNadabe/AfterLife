class_name Backpack extends Marker3D

signal equipped(item: Item)
signal unequipped(item: Item)

@export var walker: Walker

var _item: Item
@export var item: Item:
	get:
		return _item

@export var item_idx: int = 0:
	set(value):
		if value == item_idx: return
		var count: int = get_child_count()
		if count == 0: return
		item_idx = wrapi(value, 0, count)
		equip()

func _ready() -> void:
	equip()

func equip() -> void:
	if _item:
		_item.unequip()
		unequipped.emit(item)
	_item = get_child(item_idx)
	if _item:
		_item.equip(walker)
		equipped.emit(item)
