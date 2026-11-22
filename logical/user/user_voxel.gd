class_name UserVoxelHandle extends Node

@export var backpack: Backpack
@export var walker: Walker
@export var walker_look_state: WalkerLookState

var ok: bool

func _ready() -> void:
	if backpack:
		backpack.equipped.connect(_item_equipped)
		backpack.unequipped.connect(_item_unequipped)
	
func _item_equipped(item: Item) -> void:
	if item is VoxelHandle:
		ok = true
		walker_look_state.look_mode = WalkerLookState.LookMode.FREE

func _item_unequipped(item: Item) -> void:
	ok = false
	walker_look_state.look_mode = WalkerLookState.LookMode.MOVE
