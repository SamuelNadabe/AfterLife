class_name DayCycle extends AnimationPlayer

@export var is_day: bool

func _process(delta: float) -> void:
	if is_playing(): return
	
	if is_day:
		play('DayToNight')
	else:
		play('NightToDay')
	is_day = not is_day
