class_name State extends Node

@export var next_states : Array[State]
@export var is_active   : bool = false:
	set(value):
		if is_active == value: return
		is_active = value
		
		if not is_node_ready(): await ready
		
		if is_active: process_mode = Node.PROCESS_MODE_INHERIT
		else: process_mode = Node.PROCESS_MODE_DISABLED
		
var is_next_state: bool = false:
	set(value):
		if is_next_state == value: return
		is_next_state = value
		
		if not is_node_ready(): await ready
		
		if is_next_state: _enable_state()
		else: _disable_state()
		
		for state: State in next_states: state.is_active = is_next_state

func _ready() -> void:
	if not is_active: process_mode = Node.PROCESS_MODE_DISABLED

func can_next_state() -> bool:
	return false

func _enable_state() -> void:
	pass
	
func _disable_state() -> void:
	pass

func _tick(_delta: float) -> void:
	pass

func _physics_process(delta: float) -> void:
	is_next_state = can_next_state()
	if is_next_state: _tick(delta)
