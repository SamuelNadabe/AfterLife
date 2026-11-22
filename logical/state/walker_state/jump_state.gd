class_name JumpState extends WalkerState

@export var jump_froce: float = 2

func can_next_state() -> bool:
	return walker.move_direction.y > 0

func _enable_state() -> void:
	walker.apply_impulse(walker.global_basis.y * jump_froce)
