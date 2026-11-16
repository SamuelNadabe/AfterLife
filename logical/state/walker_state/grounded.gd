class_name GroundedState extends WalkerState

@export var grounded_damp: Vector3 = Vector3(10, 0, 10)

func can_next_state() -> bool:
	return walker.is_on_floor()
	
func _enable_state() -> void:
	if walker and walker.anim:
		walker.anim.set('parameters/conditions/is_grounded', true)
	
func _disable_state() -> void:
	if walker and walker.anim:
		walker.anim.set('parameters/conditions/is_grounded', false)

func _tick(_delta: float) -> void:
	walker.apply_damp(grounded_damp)
