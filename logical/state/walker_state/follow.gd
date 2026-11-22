class_name FollowState extends WalkerState

@export var flow_field: VoxelFlowField3D

func can_next_state() -> bool:
	return true

func _tick(_delta: float) -> void:
	var move_direction: Vector3 = flow_field.GetFlowDirection(walker.global_position)
	move_direction.y = round(move_direction.y)
	walker.move_direction = move_direction
