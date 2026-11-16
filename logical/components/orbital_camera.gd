@tool
class_name OrbitalCamera extends Camera3D

@export var pivot: Vector3
@export var offset: Vector3
@export var angle: Vector3:
	set(value):
		angle = value
		angle.y = fposmod(angle.y, 360.0)

func _physics_process(_delta: float) -> void:
	position = pivot
	global_rotation_degrees = angle
	translate(offset)
