class_name Spawn extends Node

@export var node: Node
@export var count: int = 100

func _ready() -> void:
	for i in range(0, count):
		var clone: = node.duplicate()
		
		get_parent().add_child.call_deferred(clone)
		#await clone.tree_entered
		await clone.ready
		
		clone.global_position = Vector3(randi_range(-50, 50), 10, randi_range(-50, 50))
