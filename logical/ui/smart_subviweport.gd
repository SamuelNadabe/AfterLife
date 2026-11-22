class_name TextureSubViewport extends TextureRect

@export var sub_viewport: SubViewport

func _ready() -> void:
	texture = sub_viewport.get_texture()

func _input(event: InputEvent) -> void:
	sub_viewport.push_input(event)
