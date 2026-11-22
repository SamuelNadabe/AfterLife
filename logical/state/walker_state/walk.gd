class_name WalkState extends WalkerState

@export var move_force: float = 50

func can_next_state() -> bool:
	return walker.move_direction.x or walker.move_direction.z

func _enable_state() -> void:
	if walker and walker.anim:
		walker.anim.set('parameters/conditions/is_walk', true)
		walker.anim.set('parameters/conditions/is_idle', false)
	
func _disable_state() -> void:
	if walker and walker.anim:
		walker.anim.set('parameters/conditions/is_walk', false)
		walker.anim.set('parameters/conditions/is_idle', true)

func _tick(_delta: float) -> void:
	walker.move(move_force, _delta)
