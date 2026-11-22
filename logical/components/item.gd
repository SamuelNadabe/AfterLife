class_name Item extends Node3D

var equipped: bool = false

var walker: Walker

func _init() -> void:
	visible  = false
	equipped = false

func _ready() -> void:
	pass

func _equip() -> void:
	pass
	
func _unequip() -> void:
	pass

func equip(walker: Walker) -> void:
	self.walker = walker
	
	visible = true
	equipped = true
	_equip()
	
func unequip() -> void:
	visible = false
	equipped = false
	_unequip()
	
	walker = null
